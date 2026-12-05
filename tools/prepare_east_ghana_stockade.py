"""Prepare exact Ghana11145placement and original cut-end measurements."""
import argparse,hashlib,json
from pathlib import Path
from review_east_backgrounds import Native,CATALOG,decode
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'assets/maps/falan/east_region/ghana_stockade/data.json'
def product():
 n=Native();g=n.table[11145][0];im=n.crop(11145);assert hashlib.sha256(im.tobytes()).hexdigest()==g['rgba_sha256']
 c=json.loads(CATALOG.read_text());w,h,raw,v,bits,a=decode(c['maps']['BlueCrossgate/map/0/43600.dat']);cells=w*h
 placements=[dict(serial=11145,cell=[i%w,i//w])for i,s in enumerate(v[cells:])if int(a.get(s,s))==11145];assert len(placements)==33
 row=dict(source_rgba_sha256=g['rgba_sha256'],origin=g['origin'],footprint=g['footprint'],wall_offset=1.03125,depth=1.1,radius=.40,cut_centers=[[16.5,20.],[28.5,25.],[36.5,4.]],stone_seam_pixel=[30,60],inference='Three cut-end centers from original native cap regions11..22x16..24,23..34x21..29and32..41x0..8. Original stone section retained. Hidden log depth/bark/rope and unobserved stone faces use the existing regional kit.')
 return (json.dumps(dict(source=43600,size=[w,h],source_raw_sha256=hashlib.sha256(raw).hexdigest(),source_walk_sha256=hashlib.sha256(bits).hexdigest(),placements=placements,graphics={'11145':row}),indent=2)+'\n').encode()
if __name__=='__main__':
 p=argparse.ArgumentParser(description=__doc__);p.add_argument('--check',action='store_true');args=p.parse_args();body=product()
 if args.check:assert OUT.read_bytes()==body,'Stale Ghana stockade contract'
 else:OUT.parent.mkdir(parents=True,exist_ok=True);OUT.write_bytes(body)
 print('Verified'if args.check else'Prepared','33original Ghana11145placements and three native cut-end centers')
