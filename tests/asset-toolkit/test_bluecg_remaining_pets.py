"""Keep provisional body fitting from changing original flying/ground anchors."""
import sys
import time
import unittest
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import patch

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'tools'))
from recover_bluecg_remaining_pets import annotate_source_data, body_sample, fit_original_anchor, provisional_profile
from recover_crossgate_hounds import index_frame, index_source_frame
from recover_crossgate_mantises import declared_frame_fallback


class RemainingPetFitTest(unittest.TestCase):
    def test_body_sample_excludes_padding_and_dark_shadow(self):
        image = Image.new('RGBA', (64, 64))
        draw = ImageDraw.Draw(image)
        draw.rectangle((12, 8, 30, 34), fill=(60, 130, 80, 255))
        draw.rectangle((0, 50, 63, 55), fill=(15, 15, 15, 255))
        self.assertEqual(body_sample(image, -20, -40), [-8, -32, 11, -5])

    def test_flying_pet_keeps_original_hover(self):
        profile = dict(visual_scale=1, scale_review_flags=[], idle_body_samples=[dict(bounds=[-20, -70, 20, -20])])
        fit_original_anchor(profile, None, .05)
        self.assertEqual(profile['ground_shift'], 0)
        self.assertEqual(profile['body'], [-.8, 1.5, -.6, .8, 4, .6])

    def test_existing_manual_ground_fit_is_reused(self):
        profile = dict(visual_scale=.5, scale_review_flags=[], idle_body_samples=[dict(bounds=[-20, -50, 20, 20])])
        fit_original_anchor(profile, dict(ground_shift=10), .05)
        self.assertEqual(profile['ground_shift'], 10)
        self.assertEqual(profile['body'][1], 0)
        self.assertEqual(profile['body'][4], 1.75)

    def test_new_below_floor_body_is_raised_without_lowering_a_hover(self):
        profile = dict(visual_scale=1, scale_review_flags=[], idle_body_samples=[dict(bounds=[-20, -50, 20, 28])])
        fit_original_anchor(profile, None, .05)
        self.assertEqual(profile['ground_shift'], 18)
        self.assertEqual(profile['source_ground_shift'], 0)
        self.assertEqual(profile['body'][1], 0)
        self.assertTrue(profile['scale_review_flags'])

    def test_source_race_filter_requires_agreement(self):
        data = dict(actors={'1': dict(candidates=['a', 'b'])},
                    profiles={'a': dict(race='野獸系'), 'b': dict(race='野獸系')})
        profile = dict(id=1, category='BlueCG · ex')
        annotate_source_data(profile, data)
        self.assertEqual(profile['category'], '野獸系')
        self.assertEqual(profile['source_group'], 'ex')
        data['profiles']['b']['race'] = '不死系'
        profile = dict(id=1, category='BlueCG · ex')
        annotate_source_data(profile, data)
        self.assertEqual(profile['category'], 'Recovered pets')

    def test_source_race_filter_preserves_existing_family(self):
        profile = dict(id=1, category='Bears')
        annotate_source_data(profile, dict(actors={}, profiles={}))
        self.assertEqual(profile['category'], 'Bears')

    def test_declared_fallback_requires_exact_missing_graphic_and_error(self):
        clip=dict(action=10,direction=1,index=29,frames=[(392107,0,0,0),(392108,0,0,0)])
        declaration=dict(action=10,direction=1,frame=0,graphic=392107,error='Truncated literal pixels',
                         source_action=10,source_direction=1,source_frame=1)
        profile=dict(frame_fallbacks=[declaration])
        result=declared_frame_fallback(profile,clip,0,ValueError('Truncated literal pixels'),{(10,1):clip})
        self.assertEqual(result,(clip,1,declaration))
        with self.assertRaises(AssertionError):
            declared_frame_fallback(profile,clip,0,ValueError('Another missing resource'),{(10,1):clip})
        declaration['graphic']=123
        with self.assertRaises(AssertionError):
            declared_frame_fallback(profile,clip,0,ValueError('Truncated literal pixels'),{(10,1):clip})

    def test_undeclared_source_errors_cannot_be_substituted(self):
        clip=dict(action=10,direction=1,index=29,frames=[(392107,0,0,0)])
        self.assertIsNone(declared_frame_fallback({},clip,0,ValueError('Truncated literal pixels'),{(10,1):clip}))

    def test_confirmed_data_variant_keeps_identity_and_uses_original_source_key(self):
        calls=[]
        clips=[dict(action=action,direction=direction,index=action*8+direction,frames=[(1,0,0,10000)])
               for action in (0,1,3,5,6,8,9,10) for direction in range(8)]
        def actor(key):
            calls.append(key)
            self.assertEqual(key,'ex:146')
            return 105152,None,clips
        def frame_parts(key,clip,frame):
            self.assertEqual(key,'ex:146')
            return Image.new('RGBA',(20,30),(100,140,70,255)),-10,-20
        cg=SimpleNamespace(actor=actor,clip_metadata=lambda key:dict(clips=[dict(available=True)]),frame_parts=frame_parts)
        row=dict(id=105152,key='ex:146#pet-11889',source_key='ex:146',pet_number='11889',
                 pet_profile=dict(name='Ⅷ力量(逆)',fields=dict(编号='11889')),name='Ⅷ力量(逆)',names=['Ⅷ力量(逆)'],
                 group='ex',confirmation='Archived pet number plus exact original pixels',evidence=[])
        with patch('recover_bluecg_remaining_pets.apply_source_stream_extensions') as prepare_streams:
            result=provisional_profile(row,cg,SimpleNamespace(clip_cues=lambda clip,missing:[]),{},.05)
            prepare_streams.assert_called_once_with(cg)
        self.assertEqual(calls,['ex:146'])
        self.assertEqual(result['key'],row['key'])
        self.assertEqual(result['motion_key'],'ex:146')
        self.assertEqual(result['source_records'],['ex:146'])
        self.assertEqual(result['pet_number'],'11889')
        self.assertEqual(result['pet_profile'],row['pet_profile'])
        manual=dict(key='ex:146',category='Humanoid',xl=False,visual_scale=.5,ground_shift=3,body=[-1,0,-.7,1,3,.7])
        with patch('recover_bluecg_remaining_pets.apply_source_stream_extensions') as prepare_streams:
            fitted=provisional_profile(row,cg,SimpleNamespace(clip_cues=lambda clip,missing:[]),{'ex:146':manual},.05)
            prepare_streams.assert_called_once_with(cg)
        for field in ('body','visual_scale','xl','ground_shift'):
            self.assertEqual(fitted[field],manual[field])
        self.assertIsNot(fitted['body'],manual['body'])

    def test_indexed_source_matches_rgba_pixels_anchors_and_palette_rollovers(self):
        source = Path(__file__).resolve().parents[3] / 'Magic Power/tools'
        if not (source / 'cg_assets.py').exists():
            self.skipTest('Original source archive is not attached')
        sys.path.insert(0, str(source))
        import cg_assets as cg
        old_palette = {(0, 0, 0, 0): 0}; new_palette = old_palette.copy()
        old_rows, new_rows, old_images, new_images = [], [], {}, {}
        count, old_seconds, new_seconds = 0, 0.0, 0.0
        for key in ('ex:818', 'original:2836', 'puk2:13', 'joy-ex:963', 'ch1:528', 'puk3:8', 'ex:688'):
            for clip in cg.actor(key)[2]:
                if clip['direction'] not in (0, 3, 4, 7) or clip['action'] not in (0, 1, 3, 5, 6, 8, 9, 10):
                    continue
                for frame in sorted({0, len(clip['frames']) // 2, len(clip['frames']) - 1}):
                    if frame < 0:
                        continue
                    try:
                        image, x, y = cg.frame_parts(key, clip['index'], frame)
                    except ValueError:
                        continue
                    start = time.perf_counter()
                    old, old_palette = index_frame(image, x, y - 7, old_palette, old_rows, old_images)
                    old_seconds += time.perf_counter() - start
                    start = time.perf_counter()
                    new, new_palette = index_source_frame(cg, key, clip, frame, new_palette, new_rows, new_images, 7)
                    new_seconds += time.perf_counter() - start
                    self.assertEqual(old, new, (key, clip['index'], frame))
                    self.assertEqual(old_palette, new_palette)
                    self.assertEqual(old_rows, new_rows)
                    count += 1
        self.assertGreaterEqual(count, 500)
        self.assertGreater(len(old_rows), 10)
        print(f'Indexed source comparison: {count} exact frames, {len(old_rows)} palette rollovers; RGBA {old_seconds:.4f}s, indexed {new_seconds:.4f}s')


if __name__ == '__main__':
    unittest.main()
