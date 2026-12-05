"""Source-specific Ghana stockade arrangements and original PG1contracts."""
import argparse,hashlib,json
from pathlib import Path
from review_east_backgrounds import Native,CATALOG,decode
ROOT=Path(__file__).resolve().parents[1];OUT=ROOT/'assets/maps/falan/east_region/ghana_stockade/shapes.json'
SPECS={11140:dict(cut_centers=[[8.5,12.5],[19.5,5],[31,10],[15.5,28.5],[28.5,27]],cut_depths=[.36875,1.11875,1.11875,.36875,.36875],radius=.35,depth=1.5,stone_seam_pixel=[20,64],wall_offset=-.71875,along_x=False,cluster=True),11142:dict(cut_centers=[[10,5.5],[20.5,25.5],[31.5,24.5]],radius=.4,depth=1.1,stone_seam_pixel=[24,62],wall_offset=-.765625,along_x=False),11143:dict(cut_centers=[[14,4.5],[24.5,12.5],[33.5,20],[40,26]],radii=[.4,.4,.38,.35],radius=.4,depth=1.1,stone_seam_pixel=[28,60],wall_offset=-.8125,along_x=False),11146:dict(cut_centers=[[15,13],[24.5,5.5],[36,9]],radius=.4,depth=1.1,stone_seam_pixel=[28,56],wall_offset=1.078125,along_x=True)}
def product():
 native=Native();graphics={}
 for serial,spec in SPECS.items():
  g=native.table[serial][0];assert hashlib.sha256(native.crop(serial).tobytes()).hexdigest()==g['rgba_sha256'];row=dict(spec)
  row.update(serial=serial,source_rgba_sha256=g['rgba_sha256'],origin=g['origin'],footprint=g['footprint'],inference='Original cut-end centers and distinct log arrangement. Shared original closed stone section uses0.045m/pixel. Hidden log depth/lashings use existing regional parts. The five-log11140cluster extends only the inferred stone back to1.5m; original front remains fixed.')
  graphics[str(serial)]=row
 c=json.loads(CATALOG.read_text());w,h,raw,values,bits,aliases=decode(c['maps']['BlueCrossgate/map/0/43600.dat']);cells=w*h;placements=[dict(serial=int(aliases.get(s,s)),cell=[i%w,i//w])for i,s in enumerate(values[cells:])if int(aliases.get(s,s))in SPECS];assert len(placements)==15
 return(json.dumps(dict(source=43600,size=[w,h],source_raw_sha256=hashlib.sha256(raw).hexdigest(),source_walk_sha256=hashlib.sha256(bits).hexdigest(),placements=placements,graphics=graphics),indent=2)+'\n').encode()
if __name__=='__main__':
 p=argparse.ArgumentParser(description=__doc__);p.add_argument('--check',action='store_true');args=p.parse_args();body=product()
 if args.check:assert OUT.read_bytes()==body,'Stale stockade shape/source contract'
 else:OUT.write_bytes(body)
 print('Verified'if args.check else'Prepared','four source-specific arrangements/15original Ghana placements')
