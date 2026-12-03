"""Original cast clocks and explicit missing-release fallbacks."""
import sys
import json
import struct
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'tools'))
from recover_crossgate_mantises import casting_timeline

ROOT=Path(__file__).resolve().parents[2]


class PetCastingTest(unittest.TestCase):
    def test_source_release_and_sound_stay_on_original_frames(self):
        clip = dict(duration_ms=2000, frames=10, sounds=[
            dict(id=154, flag=154, atMs=200),
            dict(id=0, flag=10000, atMs=1200)])
        row, provenance = casting_timeline(clip, {}, 0, 0)
        self.assertEqual(row[:6], [60, 2, 6, 20154, 36, 10000])
        self.assertEqual(len(row), 42)
        self.assertEqual(provenance, 'source action 6 and source release marker')

    def test_absent_server_release_is_labeled_and_uses_last_source_frame(self):
        clip = dict(duration_ms=2000, frames=10, sounds=[])
        row, provenance = casting_timeline(clip, {}, 0, 0)
        self.assertEqual(row[:4], [60, 1, 54, 10000])
        self.assertIn('provisional', provenance)
        self.assertIn('server release unavailable', provenance)

    def test_final_frame_sound_is_not_duplicated(self):
        clip = dict(duration_ms=2000, frames=10, sounds=[dict(id=154, flag=154, atMs=1800)])
        row, _ = casting_timeline(clip, {}, 0, 0)
        self.assertEqual(row[:4], [60, 1, 54, 10154])

    def test_unavailable_cast_preserves_existing_attack_clock(self):
        attack = [30, 1, 9, 10131] + [0] * 24
        row, provenance = casting_timeline(None, dict(timelines=attack), 0, 0)
        self.assertEqual(row[:28], attack)
        self.assertEqual(row[28:], [0] * 14)
        self.assertIn('attack fallback', provenance)

    def test_complete_runtime_guard_cast_tables_are_playable(self):
        folder=ROOT/'assets/characters/crossgate/guard_pets'
        data=json.loads((folder/'motions.json').read_text())
        count=len(data['variants'])
        self.assertEqual(data['guard_clip_offset'],count*48)
        self.assertEqual(data['cast_clip_offset'],count*56)
        self.assertEqual(data['clip_count'],count*64)
        self.assertEqual(len(data['cast_timelines']),count*8*42)
        self.assertEqual(len(data['cast_sources']),count)
        rows=list(struct.iter_unpack('<4f',(folder/'frames.bin').read_bytes()))
        for skin in range(count):
            for direction in range(8):
                for offset in (data['guard_clip_offset'],data['cast_clip_offset']):
                    start,frames,duration,pixel_size=rows[offset+skin*8+direction]
                    self.assertGreater(frames,0)
                    if offset==data['guard_clip_offset'] and duration==0:
                        self.assertIn(data['guard_sources'][skin][direction].split(':')[0],[
                            'source static guard','held first guard frame fallback'])
                    else:self.assertGreater(duration,0)
                    self.assertGreater(pixel_size,0)
                    self.assertLessEqual(start+frames,data['frame_count'])
                start=(skin*8+direction)*42
                timeline=data['cast_timelines'][start:start+42]
                cues=int(timeline[1])
                self.assertTrue(any(10000<=timeline[3+i*2]<20000 for i in range(cues)))
                self.assertTrue(all(0<=timeline[2+i*2]<timeline[0] for i in range(cues)))
                provenance=data['cast_sources'][skin][direction]
                if provenance.startswith('Goemon combat adaptation'):
                    variant=data['variants'][skin]
                    self.assertTrue(variant['original_noncombat_pet'])
                    self.assertIn(6,variant['missing_actions'])
                    attack=next(c for c in variant['clips'] if c['action']==5 and c['direction']==direction)
                    fallback=attack['fallback_provenance']
                    self.assertEqual(fallback['kind'],'goemon_adaptation')
                    self.assertFalse(fallback['original_combat_animation'])
                    self.assertEqual(fallback['source_direction'],direction)
                    self.assertEqual(provenance,'Goemon combat adaptation from original action '+str(attack['source_action'])+'; no original cast action 6')
                    self.assertEqual(timeline,data['timelines'][start:start+42])
                else:
                    self.assertIn(provenance.split(':')[0],[
                        'source action 6 and source release marker',
                        'provisional release on final source cast frame',
                        'attack fallback'])


if __name__ == '__main__':
    unittest.main()
