"""Protect reviewed keys, native contact markers, archive limits and original sprite samples."""
import json
import re
import struct
import sys
import tempfile
import unittest
from unittest import mock
from pathlib import Path
from PIL import Image

ROOT=Path(__file__).resolve().parents[2]
ASSETS=ROOT/'assets/characters/crossgate'
SOURCE=ROOT.parent/'Magic Power'
CONFIG=json.loads((ROOT/'tools/crossgate_pet_families.json').read_text())
sys.path.insert(0,str(ROOT/'tools'))


class CompanionFamiliesTest(unittest.TestCase):
    def test_noncombat_adaptations_pack_original_drawings_and_explicit_shared_clock(self):
        import recover_crossgate_mantises as packer
        from crossgate_pet_action_fallbacks import STANDARD_COMPANION_FALLBACKS
        sys.path.insert(0,str(SOURCE/'tools'))
        import cg_assets as cg
        from crossgate_pet_source_streams import apply_source_stream_extensions
        apply_source_stream_extensions(cg)
        key='puk2:68';ident,_,source=cg.actor(key)
        original=json.dumps(source,sort_keys=True)
        profile=dict(label='Original noncombat source fixture',category='special',xl=False,
                     visual_scale=1.0,body=[-.5,0,-.4,.5,1,.4],
                     original_noncombat_pet=True,missing_actions=[3,5,6,8,9,10],
                     action_fallbacks=STANDARD_COMPANION_FALLBACKS)
        with tempfile.TemporaryDirectory() as temporary:
            root=Path(temporary);out=root/'source-fixture'
            with mock.patch.object(packer,'ROOT',root):
                packer.recover(SOURCE,[(ident,key)],out=out,xl_ids=[],profiles={key:profile},legacy_contacts=False,indexed_source=True)
            data=json.loads((out/'motions.json').read_text());variant=data['variants'][0]
            self.assertNotIn('0',data['sounds'])
            self.assertEqual(json.dumps(source,sort_keys=True),original)
            rows=list(struct.iter_unpack('<4f',(out/'frames.bin').read_bytes()))
            for direction in range(8):
                for action in (3,5,8,10):
                    clip=next(c for c in variant['clips'] if (c['action'],c['direction'])==(action,direction))
                    self.assertFalse(clip['fallback_provenance']['original_combat_animation'])
                    source_action=STANDARD_COMPANION_FALLBACKS[action]['source_action']
                    at=(data['actions'].index(action))*8+direction;native=data['actions'].index(source_action)*8+direction
                    start,count=map(int,rows[at][:2]);other=int(rows[native][0])
                    self.assertEqual(rows[data['clip_count']+start*2:data['clip_count']+(start+count)*2],
                                     rows[data['clip_count']+other*2:data['clip_count']+(other+count)*2])
                attack=variant['attack_directions'][direction]
                self.assertEqual(len(attack),1);self.assertTrue(attack[0]['synthetic'])
                self.assertAlmostEqual(attack[0]['atMs'],8000/9)
                at=direction*data['timeline_stride'];self.assertEqual(data['timelines'][at+3],10000)
                _,basis=packer.casting_timeline(None,data,0,direction)
                self.assertIn('Goemon combat adaptation',basis)

    def test_reviewed_catalog_and_contacts(self):
        data=json.loads((ASSETS/'guard_pets/motions.json').read_text())
        expected=[v for f in CONFIG['families'] for v in f['variants']]
        catalog=json.loads((ASSETS/'companions/catalog.json').read_text())
        self.assertEqual(catalog['profiles'],[{k:v[k] for k in ('body','visual_scale')} for v in expected])
        for family in CONFIG['families']:
            variants=json.loads((ASSETS/'companions'/family['folder']/'motions.json').read_text())['variants']
            self.assertEqual([(v['key'],v['body'],v['visual_scale']) for v in variants],
                             [(v['key'],v['body'],v['visual_scale']) for v in family['variants']])
        self.assertEqual([f['folder'] for f in CONFIG['families'][:24]],['catfolk','mice','bears','panthers','griffins','large_bats','skeleton_warriors','ghosts','zombies','scorpions','tree_spirits','cacti','shadows','elemental_sprites','living_blades','golems','wyverns','lizard_warriors','giants','bosses','bear_challenge','sponsor','bear_challenge_s','bear_challenge_a'])
        self.assertEqual([(v['id'],v['key']) for v in data['variants'][82:]],[(v['id'],v['key']) for v in expected])
        self.assertEqual(len({v['key'] for v in data['variants']}),len(data['variants']))
        self.assertTrue(set(v['key'] for v in expected).isdisjoint(v['key'] for v in CONFIG['unresolved']))
        stride=data['timeline_stride']
        native=(ROOT/'native/terrain_math/crowd/kits.h').read_text()
        self.assertEqual(stride,int(re.search(r'HOUND_TIMELINE_STRIDE=(\d+)',native)[1]))
        self.assertEqual(len(data['timelines']),len(data['variants'])*8*stride)
        count=len(data['variants'])
        for file,pattern in [('scripts/forest/pet_catalog.gd',r'const COUNT=(\d+)'),('scripts/forest/crowd/pet_dimensions.gd',r'const COMPANION_SKINS=(\d+)'),('native/terrain_math/crowd/kits.h',r'HOUND_SKINS=(\d+)')]:
            self.assertEqual(int(re.search(pattern,(ROOT/file).read_text())[1]),count,file)
        self.assertIn('uniform sampler2D pet_profiles',(ROOT/'assets/materials/hound_sprite.gdshaderinc').read_text())
        self.assertEqual(next(v['key'] for v in expected if v['id']==120200),'joy-ex:124')
        for i,(variant,profile) in enumerate(zip(data['variants'][82:],expected),82):
            for field in ['label','category','effect','xl','visual_scale','body']:
                self.assertEqual(variant[field],profile[field])
            self.assertGreater(variant['visual_scale'],0)
            for axis in range(3):self.assertGreater(variant['body'][axis+3],variant['body'][axis])
            with Image.open(ROOT/variant['portrait_path'].removeprefix('res://')) as image:
                cell=variant['portrait_cell'];size=variant.get('portrait_size',96);columns=variant.get('portrait_columns',5)
                x=cell%columns*size;y=cell//columns*size
                self.assertIsNotNone(image.crop((x,y,x+size,y+size)).getbbox())
            for clip in variant.get('clips',data.get('supplementary_clips',{}).get(str(i),[])):
                if clip.get('unavailable'):self.assertNotIn(clip['action'],[0,3,5,8,10,1])
            for direction,cues in enumerate(variant['attack_directions']):
                at=(i*8+direction)*stride;row=data['timelines'][at:at+stride]
                self.assertEqual(row[1],len(cues));self.assertLessEqual(row[1],(stride-2)//2)
                self.assertTrue(any(q.get('contact',10000<=q['flag']<20000) for q in cues))
                for n,cue in enumerate(cues):
                    self.assertAlmostEqual(row[2+n*2],cue['atMs']*.03)
                    expected_code=cue['id']+(10000 if cue['contact'] else 20000) if 'contact' in cue else cue['id']
                    self.assertEqual(row[3+n*2],expected_code)
                self.assertEqual(row[2+len(cues)*2:],[0]*(stride-2-len(cues)*2))
        self.assertTrue(any(int(data['timelines'][at+1])==14 for at in range(0,len(data['timelines']),stride)))
        water=next(v for v in data['variants'] if v['id']==101512)
        self.assertTrue(all([q['id'] for q in cues if q['contact']]==[265] for cues in water['attack_directions']))

    def test_judas_exact_keys_archives_and_movement(self):
        bosses=next(f['variants'] for f in CONFIG['families'] if f['folder']=='bosses')
        self.assertEqual(len(bosses),36)
        self.assertTrue(all(v['category']=='bosses' for v in bosses))
        self.assertEqual(sum('Archive ' in v['label'] for v in bosses),12)
        self.assertEqual(sum(v['run_action']==1 for v in bosses),31)
        self.assertEqual(sum('motion_key' in v for v in bosses),12)
        self.assertTrue(all(v.get('motion_key')==f"original:{2976+v['id']-101930}" for v in bosses if 'motion_key' in v))
        keys={v['key'] for v in bosses}
        self.assertTrue({'puk3:916','puk3:920','v3:951','update-ex:1980','original:1395','original:605'}.issubset(keys))
        self.assertNotIn('puk3:834',keys)
        data=json.loads((ASSETS/'guard_pets/motions.json').read_text())
        self.assertEqual([v['key']for v in data['variants'][398:434]],[v['key']for v in bosses])
        self.assertTrue({'puk3:839','puk3:920'}.issubset({v['key'] for v in data['variants'] if v['id']==109896}))

    def test_judas_archive_duplicates_match_complete_gameplay(self):
        folder=ASSETS/'companions/bosses'
        data=json.loads((folder/'motions.json').read_text())
        rows=list(struct.iter_unpack('<4f',(folder/'frames.bin').read_bytes()))
        indices={v['key']:i for i,v in enumerate(data['variants'])}
        with Image.open(folder/'palette.png') as palette:
            duplicates=0
            for i,variant in enumerate(data['variants']):
                if 'motion_key' not in variant:continue
                duplicates+=1;other=indices[variant['motion_key']];canonical=data['variants'][other]
                for field in ['body','visual_scale','attack_directions']:self.assertEqual(variant[field],canonical[field])
                for action in [0,variant['run_action'],5,8,10,1]:
                    for direction in range(8):
                        a=rows[(i*len(data['actions'])+data['actions'].index(action))*8+direction]
                        b=rows[(other*len(data['actions'])+data['actions'].index(action))*8+direction]
                        self.assertEqual(a[1:],b[1:])
                        for frame in range(int(a[1])):
                            x=rows[data['clip_count']+(int(a[0])+frame)*2:data['clip_count']+(int(a[0])+frame)*2+2]
                            y=rows[data['clip_count']+(int(b[0])+frame)*2:data['clip_count']+(int(b[0])+frame)*2+2]
                            self.assertEqual(x[0],y[0]);self.assertEqual(x[1][:3],y[1][:3])
                            self.assertEqual(palette.crop((0,int(x[1][3]),256,int(x[1][3])+1)).tobytes(),
                                             palette.crop((0,int(y[1][3]),256,int(y[1][3])+1)).tobytes())
        self.assertEqual(duplicates,12)

    def test_bear_rewards_only_a_and_s_with_original_contacts(self):
        family=next(f for f in CONFIG['families'] if f['folder']=='bear_challenge')
        self.assertEqual(len(family['variants']),73)
        self.assertTrue(all(v['category']=='灰熊厲害' for v in family['variants']))
        self.assertTrue(all(r['medals'].split()[-1] in {'A','S'} for v in family['variants'] for r in v['rewards']))
        keys={v['key'] for v in family['variants']}
        self.assertTrue({'v3:1688','ex:1670','joy-ex:821','joy:773','joy:901','puk3:8','puk3:9'}.issubset(keys))
        self.assertTrue(keys.isdisjoint({'joy:312','puk3:620','puk2:988','ch1:942','ex:1819','joy-ex:1089','ex:971'}))
        data=json.loads((ASSETS/'companions/bear_challenge/motions.json').read_text())
        for key in ['puk3:8','puk3:9']:
            variant=next(v for v in data['variants'] if v['key']==key)
            self.assertTrue(all([(c['id'],c['frame']) for c in cues if c['contact']]==[(0,6)] for cues in variant['attack_directions']))
        self.assertTrue({11,12,13,14,15,16,17,18,19,20}.issubset(data['actions']))

    def test_bear_s_rewards_append_without_duplicate_choices(self):
        family=next(f for f in CONFIG['families'] if f['folder']=='bear_challenge_s')
        self.assertEqual(len(family['variants']),24)
        self.assertTrue(all(v['category']=='灰熊厲害' and
                            all(r['medals'].endswith(' S') for r in v['rewards'])
                            for v in family['variants']))
        combined=json.loads((ASSETS/'guard_pets/motions.json').read_text())['variants']
        self.assertEqual([v['key'] for v in combined[563:587]],[v['key'] for v in family['variants']])
        self.assertEqual(next(v['label'] for v in combined if v['key']=='puk3:580'),'XL · 大可愛優奈')
        typhon=next(v for v in family['variants'] if v['key']=='joy:3')
        self.assertEqual([r['name'] for r in typhon['rewards']],['堤風R','堤風'])
        recovered=next(v for v in combined if v['key']=='ex:971')
        self.assertEqual([(f['action'],f['direction'],f['frame'],f['graphic'],f['source_frame']) for f in recovered['applied_frame_fallbacks']],[(10,1,0,392107,1)])
        for variant in combined[563:587]:
            for direction in variant['attack_directions']:
                self.assertTrue(all(c['contact']==(10000<=c['flag']<20000) for c in direction))
        shigure=next(v for v in combined if v['key']=='ex:688')
        for direction in shigure['attack_directions']:
            self.assertEqual(len(direction),20)
            self.assertEqual([c['frame'] for c in direction if c['contact']],[46])

    def test_bear_a_rewards_keep_both_bone_dragons_and_original_cues(self):
        family=next(f for f in CONFIG['families'] if f['folder']=='bear_challenge_a')
        self.assertEqual(family['folder'],'bear_challenge_a')
        self.assertEqual(len(family['variants']),30)
        combined=json.loads((ASSETS/'guard_pets/motions.json').read_text())['variants']
        rewards={v['key']:v for v in combined[587:617]}
        self.assertEqual(list(rewards),[v['key'] for v in family['variants']])
        self.assertTrue(all(v['category']=='灰熊厲害' and
                            all(r['medals'].endswith(' A') for r in v['rewards'])
                            for v in family['variants']))
        self.assertEqual([rewards[key]['label'] for key in ['puk2:39','puk2:40']],['灼熱龍骨R','冰凍龍骨R'])
        crowned=family['variants'][-1]
        self.assertEqual(combined[455]['key'],'ex:1101')
        self.assertEqual((combined[616]['key'],crowned['label']),('ex:1102','蘿蔔兔（皇冠）'))
        self.assertEqual(crowned['identity_proof']['pixelHash'],crowned['identity_proof']['referencePixelHash'])
        for variant in rewards.values():
            for direction in variant['attack_directions']:
                self.assertTrue(all(c['contact']==(10000<=c['flag']<20000) for c in direction))
        for direction in rewards['ch1:528']['attack_directions']:
            self.assertTrue(any(c['id']==152 for c in direction))
        self.assertEqual([c['frames'] for c in rewards['puk3:724']['clips'] if c['action']==8],[0]*8)
        rows=list(struct.iter_unpack('<4f',(ASSETS/'guard_pets/frames.bin').read_bytes()))
        start=next(i for i,v in enumerate(combined) if v['key']=='puk3:724')*48
        self.assertEqual(rows[start+24:start+32],rows[start:start+8])

    def test_sponsor_rewards_preserve_56_sources_and_exclude_b(self):
        family=next(f for f in CONFIG['families'] if f['folder']=='sponsor')
        self.assertEqual(len(family['variants']),56)
        self.assertTrue(all(v['category']=='贊助' for v in family['variants']))
        self.assertTrue(all(r['rarity']!='B' for v in family['variants'] for r in v['rewards']))
        data=json.loads((ASSETS/'companions/sponsor/motions.json').read_text())
        combined=json.loads((ASSETS/'guard_pets/motions.json').read_text())
        self.assertEqual([v['key'] for v in combined['variants'][507:563]],[v['key'] for v in family['variants']])
        keys={v['key'] for v in family['variants']}
        self.assertTrue({'joy-ex:963','ex:1081','puk2:500','ch1:71','puk2:783','v3:807','puk2:777'}.issubset(keys))
        self.assertTrue(keys.isdisjoint(v['key'] for v in combined['variants'][:507]))
        self.assertFalse(any(r['name']=='卡拉龜' for v in family['variants'] for r in v['rewards']))
        for key,sound,directions in [('ex:1081',332,6),('puk2:500',321,8),('puk2:485',321,8)]:
            variant=next(v for v in data['variants'] if v['key']==key)
            cues=[q for row in variant['attack_directions'] for q in row if q['id']==sound]
            self.assertEqual(len(cues),directions)
            self.assertTrue(all(q['frame']==1 and not q['contact'] and q['missing_audio'] for q in cues))
            self.assertNotIn(str(sound),data['sounds'])
        raikou=next(v for v in family['variants'] if v['key']=='joy-ex:963')
        correction=raikou['graphic_dimensions']['joy-ex']['436171']
        self.assertEqual(correction['original'][5:7],[100,153])
        self.assertEqual(correction['size'],[96,149])

    @unittest.skipUnless((SOURCE/'tools/cg_assets.py').exists(),'Original source archive is not attached')
    def test_original_pixels_anchors_and_motion_samples(self):
        sys.path.insert(0,str(SOURCE/'tools'))
        import cg_assets as cg
        from crossgate_pet_source_streams import apply_source_stream_extensions
        apply_source_stream_extensions(cg)
        for family in CONFIG['families']:
            folder=ASSETS/'companions'/family['folder']
            data=json.loads((folder/'motions.json').read_text())
            if data.get('shared_forms'):continue  # Exact shared global rows are checked below.
            rows=list(struct.iter_unpack('<4f',(folder/'frames.bin').read_bytes()))
            pages=[Image.open(folder/f'atlas-{i}.png').convert('L') for i in range(data['pages'])]
            palette=Image.open(folder/'palette.png').convert('RGBA')
            for skin,variant in enumerate(data['variants']):
                for pack,corrections in variant.get('graphic_dimensions',{}).items():
                    cg.graphic_dimensions().setdefault(pack,{}).update(corrections)
                motion_key=variant.get('motion_key',variant['key'])
                ident,_,source=cg.actor(motion_key);self.assertEqual(ident,variant['id'])
                clips={(c['action'],c['direction']):c for c in source}
                if variant.get('action_fallbacks') or variant.get('idle_direction_fallbacks'):
                    from crossgate_pet_action_fallbacks import effective_clips
                    clips=effective_clips(clips,variant.get('action_fallbacks',{}),variant.get('idle_direction_fallbacks'))
                shift=(10 if variant['xl'] else 0)+variant.get('ground_shift',0)
                for action in [0,3,5,8,10,1]:
                    for direction in range(8):
                        at=(skin*len(data['actions'])+data['actions'].index(action))*8+direction
                        start,count,duration,pixel_size=rows[at]
                        clip=clips.get((action,direction))
                        if clip is None:
                            self.assertIn(action,variant.get('missing_actions',[]))
                            self.assertEqual(count,0)
                            continue
                        self.assertEqual(count,len(clip['frames']))
                        self.assertAlmostEqual(duration,clip['duration']/1000,places=5)
                        self.assertAlmostEqual(pixel_size,.0375/(2 if variant['xl'] else 1),places=7)
                        if not count:
                            self.assertTrue((variant['key'],action)==('puk3:724',8) or action in variant.get('missing_actions',[]))
                            continue
                        samples={0,len(clip['frames'])//2,len(clip['frames'])-1}
                        if variant['key']=='joy-ex:963' and action==10 and direction==1:samples.add(9)
                        samples.update(f['frame'] for f in variant.get('frame_fallbacks',[]) if (f['action'],f['direction'])==(action,direction))
                        samples.update(next((c.get('authored_blank_frames',[]) for c in variant['clips'] if (c['action'],c['direction'])==(action,direction)),[]))
                        for frame in samples:
                            try:
                                expected,x,y=cg.frame_parts(motion_key,clip['index'],frame)
                            except ValueError as error:
                                from recover_crossgate_mantises import declared_frame_fallback,declared_source_blank
                                blank=declared_source_blank(variant,cg,motion_key,clip,frame)
                                if blank is not None:expected,x,y=blank
                                else:
                                    fallback=declared_frame_fallback(variant,clip,frame,error,clips)
                                    self.assertIsNotNone(fallback,(variant['key'],action,direction,frame))
                                    source_clip,source_frame,declaration=fallback
                                    applied=dict(declaration,source_graphic=source_clip['frames'][source_frame][0])
                                    self.assertIn(applied,variant['applied_frame_fallbacks'])
                                    self.assertIn(applied,next(c for c in variant['clips'] if (c['action'],c['direction'])==(action,direction))['frame_fallbacks'])
                                    expected,x,y=cg.frame_parts(motion_key,source_clip['index'],source_frame)
                            bounds=expected.getbbox()
                            if bounds:x+=bounds[0];y+=bounds[1];expected=expected.crop(bounds)
                            else:expected=Image.new('RGBA',(1,1))
                            rect,placement=rows[data['clip_count']+(int(start)+frame)*2:data['clip_count']+(int(start)+frame)*2+2]
                            left,top,width,height=map(int,rect);ox,oy,page,color=map(int,placement)
                            indices=pages[page].crop((left,top,left+width,top+height))
                            actual=Image.frombytes('P',indices.size,indices.tobytes())
                            actual.putpalette(palette.crop((0,color,256,color+1)).tobytes(),'RGBA')
                            actual=actual.convert('RGBA')
                            self.assertEqual((ox,oy),(x,y-shift),variant['key'])
                            self.assertEqual(actual.size,expected.size,variant['key'])
                            normalized=Image.new('RGBA',expected.size);normalized.paste(expected,(0,0),expected.getchannel('A'))
                            self.assertEqual(actual.tobytes(),normalized.tobytes(),variant['key'])
            for page in pages:page.close()

    def test_pet_number_variants_share_original_resources_and_all_directional_rows(self):
        data=json.loads((ASSETS/'guard_pets/motions.json').read_text())
        scale_forms=json.loads((ASSETS/'pet_world_scales.json').read_text())['forms']
        indices={v['key']:i for i,v in enumerate(data['variants'])}
        rows=list(struct.iter_unpack('<4f',(ASSETS/'guard_pets/frames.bin').read_bytes()))
        shared=[family for family in CONFIG['families'] if family.get('shared_forms')]
        self.assertTrue(shared)
        for family in shared:
            folder=ASSETS/'companions'/family['folder']
            local=json.loads((folder/'motions.json').read_text())
            self.assertTrue(local['shared_forms'])
            self.assertFalse((folder/'frames.bin').exists())
            self.assertFalse(list(folder.glob('atlas-*.png')))
            self.assertFalse((folder/'palette.png').exists())
            self.assertFalse((folder/'portraits.png').exists())
            for profile in local['variants']:
                skin=indices[profile['key']];base=indices[profile['base_form']]
                self.assertNotEqual(skin,base)
                self.assertEqual(data['variants'][skin]['pet_number'],profile['pet_number'])
                self.assertEqual(rows[skin*48:(skin+1)*48],rows[base*48:(base+1)*48])
                for offset in ('guard_clip_offset','cast_clip_offset'):
                    at=data[offset]
                    self.assertEqual(rows[at+skin*8:at+(skin+1)*8],rows[at+base*8:at+(base+1)*8])
                for key in ('timelines','cast_timelines'):
                    stride=data['timeline_stride']*8
                    self.assertEqual(data[key][skin*stride:(skin+1)*stride],data[key][base*stride:(base+1)*stride])
                for key in ('id','body','visual_scale','xl','ground_shift','run_action','category','effect','portrait_path','portrait_cell','clips','attack_directions','fall_duration'):
                    if key in data['variants'][base]:self.assertEqual(data['variants'][skin].get(key),data['variants'][base][key],(profile['key'],key))
                if base<82:
                    self.assertEqual(data['variants'][skin]['category'],'Hounds' if base<21 else 'Mantises' if base<41 else 'Dragon lizards' if base<61 else 'Bees')
                self.assertEqual(scale_forms[profile['key']]['base_form'],profile['base_form'])
                self.assertNotIn('world_scale',scale_forms[profile['key']])
                self.assertEqual(data['skin_pages'][skin],data['skin_pages'][base])
        sources=[json.loads((ROOT/path).read_text()) for path in data['sources'] if path.endswith('/motions.json')]
        self.assertEqual(data['frame_count'],8+sum(source.get('frame_count',0) for source in sources))
        self.assertEqual(data['pages'],1+sum(source.get('pages',0) for source in sources))

    def test_later_physical_family_keeps_previously_appended_shared_selection_slots(self):
        import recover_crossgate_mantises as packer
        with tempfile.TemporaryDirectory() as temporary:
            root=Path(temporary);assets=root/'assets/characters/crossgate'
            def source(folder,key,ident,actions=(0,3,5,8,10,1,6,9)):
                folder.mkdir(parents=True)
                clips=[];rows=[]
                for action in actions:
                    for direction in range(8):
                        cue=dict(id=131,frame=0,flag=10131,atMs=0)
                        clips.append(dict(action=action,direction=direction,frames=1,duration_ms=1000,sounds=[cue] if action in (5,6) else []))
                        rows.append((len(rows),1,1,.0375))
                count=len(rows)
                rows += [(0,0,1,1),(0,0,0,0)]*count
                (folder/'frames.bin').write_bytes(b''.join(struct.pack('<4f',*row) for row in rows))
                Image.new('L',(1,1),1).save(folder/'atlas-0.png')
                palette=Image.new('RGBA',(256,1));palette.putpixel((1,0),(255,255,255,255));palette.save(folder/'palette.png')
                variant=dict(id=ident,key=key,clips=clips,fall_duration=1,attack_directions=[[dict(id=131,frame=0,flag=10131,atMs=0,contact=True)] for _ in range(8)])
                data=dict(variants=[variant],actions=list(actions),clip_count=count,frame_count=count,pages=1,table_width=512,timelines=([30,1,0,10131]+[0]*24)*8,sounds={})
                (folder/'motions.json').write_text(json.dumps(data))
            source(assets/'hounds','original:2821',1)
            source(assets/'mantises','test:old',2)
            source(assets/'companions/new_physical','test:new',3)
            source(assets/'hounds/source_actions','original:2821',1,(6,9))
            shared=assets/'companions/shared';shared.mkdir()
            (shared/'motions.json').write_text(json.dumps(dict(shared_forms=True,variants=[dict(id=1,key='original:2821#pet-test',base_form='original:2821',label='Distinct data identity',clips=[dict(action=6,stale_profile_copy=True)])])))
            (assets/'companions/catalog.json').write_text(json.dumps(dict(families=['shared','new_physical'])))
            guard=assets/'guard_pets/snow_hound_guard';guard.mkdir(parents=True)
            (guard/'frames.bin').write_bytes(b''.join(struct.pack('<4f',*row) for row in [(0,0,1,1),(0,0,0,0)]*8))
            Image.new('L',(1,1),1).save(guard/'atlas-0.png')
            Image.new('RGBA',(256,1)).save(guard/'palette.png')
            policy=root/'tools/crossgate_pet_origin_exclusions.json';policy.parent.mkdir()
            policy.write_text(json.dumps(dict(forms={'original:2821':dict(reason='Confirmed original artwork',evidence=[dict(url='https://example.test/original')])})))
            with mock.patch.multiple(packer,ROOT=root,OUT=assets/'mantises',BANK=assets/'guard_pets',HOUNDS=assets/'hounds',SNOW_HOUND_GUARD=guard,__file__=str(policy.with_name('recover_crossgate_mantises.py'))):
                packer.compose()
            data=json.loads((assets/'guard_pets/motions.json').read_text())
            self.assertEqual([v['key'] for v in data['variants']],['original:2821','test:old','original:2821#pet-test','test:new'])
            self.assertEqual([v.get('user_excluded',False) for v in data['variants']],[True,False,True,False])
            self.assertEqual(data['variants'][2]['exclusion_evidence'],data['variants'][0]['exclusion_evidence'])
            self.assertEqual(data['variants'][2]['clips'],data['variants'][0]['clips'])
            self.assertEqual(data['variants'][2]['label'],'Distinct data identity')
            rows=list(struct.iter_unpack('<4f',(assets/'guard_pets/frames.bin').read_bytes()))
            self.assertEqual(rows[2*48:3*48],rows[:48])
            for offset in ('guard_clip_offset','cast_clip_offset'):
                at=data[offset];self.assertEqual(rows[at+2*8:at+3*8],rows[at:at+8])
            for key in ('timelines','cast_timelines'):
                width=8*42;self.assertEqual(data[key][2*width:3*width],data[key][:width])
            self.assertEqual(data['snow_guards']['2'],data['snow_guards']['0'])
            self.assertEqual(data['supplementary_clips']['2'],data['supplementary_clips']['0'])
            self.assertEqual(data['frame_count'],3*64+8+16)


if __name__=='__main__':unittest.main()
