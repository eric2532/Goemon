"""Preserve source paint, source-angle registration and physical turret scale."""
import base64
import hashlib
import json
import math
from pathlib import Path
import struct
import unittest
from PIL import Image

ROOT=Path(__file__).resolve().parents[2]
ART=ROOT/'assets/maps/falan/elsa/ruins_hybrid'


class RuinsHybrid(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.data=json.loads((ART/'data.json').read_text())
        cls.props=json.loads((ROOT/'assets/maps/falan/elsa/props/data.json').read_text())

    def test_source_and_gameplay_inputs_unchanged(self):
        scope=json.loads((ROOT/'build/Other Files/Asset Toolkit/Falan Ruins/source-scope.json').read_text())
        self.assertEqual(hashlib.sha256(Path(scope['source_file']).read_bytes()).hexdigest(),scope['source_sha256'])
        group=self.props['groups']['175'];x,y,w,h=group['rect']
        im=Image.open(ROOT/f"assets/maps/falan/elsa/props/atlas-{group['page']}.png").convert('RGBA').crop((x,y,x+w,y+h))
        self.assertEqual(hashlib.sha256(im.tobytes()).hexdigest(),self.data['source_rgba_sha256'])
        fragment=Image.open(ART/'entrance-wall-fragment.png').convert('RGBA')
        removed=0
        for old,new in zip(im.getdata(),fragment.getdata()):
            if new[3]:self.assertEqual(old,new)
            elif old[3]:removed+=1
        self.assertGreater(removed,20000,'Old turret face must actually leave its card')
        self.assertNotIn('floors',self.data,'The original ground stays active')

    def test_source_camera_reprojects_the_same_pixels(self):
        row=self.data['meshes'][0];raw=base64.b64decode(row['vertices']);points=struct.unpack('<%df'%(len(raw)//4),raw)
        raw=base64.b64decode(row['uv']);uv=struct.unpack('<%df'%(len(raw)//4),raw)
        left,top,right,bottom=self.data['rect'];vertical=math.sqrt(2*((32/3)**2-8**2))
        for i in range(len(points)//3):
            x,y,z=points[i*3:i*3+3]
            self.assertTrue(all(math.isfinite(v) for v in [x,y,z]))
            self.assertAlmostEqual((x+z)*32/3,left+uv[i*2]*(right-left),delta=.001)
            self.assertAlmostEqual((z-x)*8-y*vertical,top+uv[i*2+1]*(bottom-top),delta=.001)
            self.assertGreaterEqual(y,0)
            self.assertLess(y,40,"The retained painted lamp crest reaches above the parapet")

    def test_round_foot_and_bounded_geometry(self):
        fit=self.data['footprint'];self.assertAlmostEqual(fit['radius'],64/(math.sqrt(2)*32/3))
        self.assertGreater(fit['deck_height'],20);self.assertLess(fit['deck_height'],23)
        self.assertLess(sum(len(base64.b64decode(row['vertices']))//36 for row in self.data['meshes']),12000)


if __name__=='__main__':unittest.main()
