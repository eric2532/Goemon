"""Prepare original gateway paint and record the measured axis defect; no activation."""
import hashlib
import json
from pathlib import Path
from PIL import Image, ImageStat
from review_east_backgrounds import Native

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'assets/maps/falan/east_region/native_gateways'

def build():
    native=Native();OUT.mkdir(exist_ok=True);graphics={}
    for serial in [10047,10048]:
        g=native.table[serial][0];im=native.crop(serial)
        assert hashlib.sha256(im.tobytes()).hexdigest()==g['rgba_sha256']
        im.save(OUT/f'{serial}.png')
        graphics[str(serial)]=dict(origin=g['origin'],size=list(im.size),source_rgba_sha256=g['rgba_sha256'])
    # Reuse the room-column pipeline: native shaft grain and coping for unseen surfaces.
    im=native.crop(10048);atlas=Image.new('RGBA',(256,128))
    for x,rect in [(0,(18,174,27,185)),(128,(18,136,27,144))]:
        # Native directional shading is not a tile: retain its stone color and let real faces/shared brush shading supply depth.
        color=tuple(round(c) for c in ImageStat.Stat(im.crop(rect).convert('RGB')).mean)+(255,)
        tile=Image.new('RGBA',(128,128),color)
        atlas.paste(tile,(x,0))
    atlas.save(OUT/'surfaces.png')
    data=dict(graphics=graphics,source_axis='Z',paired_cell_delta=[0,-5],original_height_per_pixel=.045,
        reuse='forest_east_fallback_families.profile; independent native shaft/cap material; existing Shapes.extrude for carved header.',
        inferences=['Hidden post depth, bevels and sections reconstruct the visible moulded profile. The header retains its original alpha outline above the column capitals.',
                    'Do not activate from this data alone. Original anchors/navigation, actual reachable paired views and normal gateway crossings require verification.'])
    (OUT/'data.json').write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n')
    print('Prepared two exact native gateway crops and independent unseen stone paint; no activation.')

if __name__=='__main__':build()
