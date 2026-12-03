"""Legacy cast release repairs are pinned to original source flags, not prepared metadata."""
import copy
import hashlib
import json
import sys
import unittest
from pathlib import Path

ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'tools'))
from crossgate_pet_clocks import restore_source_cast_markers,source_cast_fixes
from recover_crossgate_mantises import casting_timeline


class CastMarkerFixesTest(unittest.TestCase):
    def test_missing_silent_contact_keeps_existing_sound_and_source_clock(self):
        clip=dict(source_index=3,duration_ms=2000,frames=18,
                  sounds=[dict(id=153,flag=153,frame=2,atMs=2000*2/18)])
        sound=copy.deepcopy(clip['sounds'][0])
        variant=dict(key='example:1',id=123)
        fixes={'example:1':dict(id=123,directions=[dict(direction=0,source_index=3,
            duration_ms=2000,frames=18,silent_contact_markers=[dict(frame=14,flag=10000,atMs=2000*14/18)])])}
        restore_source_cast_markers(clip,variant,0,fixes)
        restore_source_cast_markers(clip,variant,0,fixes)
        self.assertEqual(clip['sounds'][0],sound)
        self.assertEqual(len(clip['sounds']),2)
        timeline,provenance=casting_timeline(clip,{},0,0)
        self.assertEqual(timeline[:6],[60,2,2000*2/18*.03,20153,2000*14/18*.03,10000])
        self.assertEqual(provenance,'source action 6 and source release marker')

    def test_stale_source_clip_is_rejected(self):
        variant=dict(key='example:1',id=123)
        fixes={'example:1':dict(id=123,directions=[dict(direction=0,source_index=3,
            duration_ms=2000,frames=18,silent_contact_markers=[])])}
        for field,value in (('source_index',4),('duration_ms',2500),('frames',17)):
            clip=dict(source_index=3,duration_ms=2000,frames=18,sounds=[])
            clip[field]=value
            with self.subTest(field=field),self.assertRaises(AssertionError):
                restore_source_cast_markers(clip,variant,0,fixes)
            self.assertEqual(clip['sounds'],[])

    def test_same_time_original_sound_and_two_original_contacts_remain_separate(self):
        source=dict(source_index=3,duration_ms=2500,frames=19,sounds=[
            dict(id=304,flag=10304,frame=6,atMs=2500*6/19),
            dict(id=153,flag=153,frame=14,atMs=2500*14/19)])
        original=copy.deepcopy(source['sounds'])
        variant=dict(key='example:1',id=123)
        fixes={'example:1':dict(id=123,directions=[dict(direction=0,source_index=3,
            duration_ms=2500,frames=19,silent_contact_markers=[dict(frame=14,flag=10000,atMs=2500*14/19)])])}
        restore_source_cast_markers(source,variant,0,fixes)
        self.assertTrue(all(cue in source['sounds'] for cue in original))
        row,_=casting_timeline(source,{},0,0)
        self.assertEqual(row[:8],[75,3,2500*6/19*.03,10304,2500*14/19*.03,20153,2500*14/19*.03,10000])

    def test_every_manifest_marker_matches_independent_original_source(self):
        sys.path.insert(0,str(ROOT.parent/'Magic Power/tools'))
        import cg_assets as cg
        fixes=source_cast_fixes()
        self.assertEqual(len(fixes),234)
        for key,correction in fixes.items():
            ident,_,clips=cg.actor(key)
            self.assertEqual(ident,correction['id'])
            for record in correction['directions']:
                clip=next(c for c in clips if c['action']==6 and c['direction']==record['direction'])
                self.assertEqual(record['source_index'],clip['index'])
                self.assertEqual(record['duration_ms'],clip['duration'])
                self.assertEqual(record['frames'],len(clip['frames']))
                self.assertEqual(record['source_frames_sha256'],hashlib.sha256(json.dumps(clip['frames'],separators=(',',':')).encode()).hexdigest())
                expected=[dict(frame=i,flag=10000,atMs=i*clip['duration']/len(clip['frames']))
                          for i,frame in enumerate(clip['frames']) if frame[3]==10000]
                self.assertEqual(record['silent_contact_markers'],expected)


if __name__=='__main__':unittest.main()
