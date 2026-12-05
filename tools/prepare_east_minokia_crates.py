"""Source-sized Minokia shipping crates; preserve native pixels and original placements."""
import argparse
import hashlib
import io
import json
from pathlib import Path
from review_east_backgrounds import Native, CATALOG, decode

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'assets/maps/falan/east_region/minokia_crates'
SPECS={11016:dict(feet=[[0,82],[46,116],[89,85]],height_pixels=52),
       11018:dict(feet=[[0,52],[29,74],[56,55]],height_pixels=32)}

def sha(value):return hashlib.sha256(value).hexdigest()
def products():
    native=Native();outputs={};graphics={}
    for serial,spec in SPECS.items():
        g=native.table[serial][0];im=native.crop(serial)
        assert sha(im.tobytes())==g['rgba_sha256']
        # Source checkerboard is a cast shadow, not crate wood or geometry.
        clean=im.copy();removed=0
        for y in range(im.height):
            for x in range(im.width):
                p=im.getpixel((x,y))
                if p[:3]==(71,71,71) and p[3]:clean.putpixel((x,y),(*p[:3],0));removed+=1
        assert clean.convert('RGB').tobytes()==im.convert('RGB').tobytes()
        for name,image in [('native',im),('paint',clean)]:
            b=io.BytesIO();image.save(b,format='PNG',optimize=True);outputs[f'{serial}-{name}.png']=b.getvalue()
        graphics[str(serial)]=dict(spec,size=list(im.size),origin=g['origin'],footprint=g['footprint'],source_rgba_sha256=g['rgba_sha256'],shadow_pixels_removed=removed,
            inference='Three observed ground corners and vertical plank height determine the cuboid. Hidden faces reuse prepared crate wood; plank joints, rim thickness and hidden braces are inferred.')
    c=json.loads(CATALOG.read_text());w,h,raw,v,bits,aliases=decode(c['maps']['BlueCrossgate/map/0/43500.dat']);n=w*h
    placements=[dict(serial=int(aliases.get(s,s)),cell=[i%w,i//w])for i,s in enumerate(v[n:])if int(aliases.get(s,s))in SPECS]
    assert [(p['serial'],p['cell'])for p in placements]==[(11018,[18,112]),(11018,[12,113]),(11018,[13,113]),(11016,[14,113]),(11018,[18,115])]
    outputs['data.json']=(json.dumps(dict(graphics=graphics,placements=placements,source=43500,source_raw_sha256=sha(raw),source_walk_sha256=sha(bits),reuse=['Existing Source.box and Il rectangular bar primitives','Existing Tina crate plank/trim tiles','Existing original map batching; no collision, NPC, route or Survival edits']),indent=2)+'\n').encode()
    return outputs

if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__);parser.add_argument('--check',action='store_true');args=parser.parse_args()
    for name,value in products().items():
        path=OUT/name
        if args.check:assert path.read_bytes()==value,'Stale Minokia crate: '+name
        else:OUT.mkdir(parents=True,exist_ok=True);path.write_bytes(value)
    print('Verified'if args.check else'Prepared','five original Minokia shipping crates; original RGB/layout preserved.')
