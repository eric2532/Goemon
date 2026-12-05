"""Original Minokia gate and masonry-footed log screens; no source-map changes."""
import argparse
import hashlib
import io
import json
from pathlib import Path
from PIL import Image, ImageDraw
from review_east_backgrounds import Native, CATALOG, decode

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'assets/maps/falan/east_region/minokia_timber'
SPECS={
 11147:dict(feet=[[0,105],[12,116],[48,93]],columns=[1.62,2.02,2.42],
   logs=[dict(pixel=[12,17],along=1/6,across=.5,radius=.40,base=1.25),dict(pixel=[24,18],along=.5,across=.5,radius=.44,base=1.6),dict(pixel=[36,5],along=5/6,across=.5,radius=.44,base=2.)],
   stone_polygon=[[0,72],[5,70],[7,82],[16,73],[17,68],[23,61],[28,57],[32,43],[42,43],[43,54],[48,58],[48,68],[50,68],[50,93],[13,117],[0,106]]),
 11148:dict(feet=[[1,94],[13,104],[39,84]],columns=[1.55,1.9,1.72],
   logs=[dict(pixel=[9,7],along=(9-1-12*.28)/26,across=.28,radius=.36,base=1.45),dict(pixel=[17,4],along=(17-1-12*.28)/26,across=.28,radius=.39,base=1.7),dict(pixel=[26,11],along=(26-1-12*.28)/26,across=.28,radius=.40,base=1.5),dict(pixel=[17,23],along=(17-1-12*.77)/26,across=.77,radius=.40,base=1.25)],
   stone_polygon=[[0,50],[7,43],[13,45],[13,60],[17,68],[24,62],[26,56],[31,48],[35,55],[40,57],[40,87],[14,105],[1,95]])}

def sha(value):return hashlib.sha256(value).hexdigest()
def products():
    native=Native();rows={};outputs={}
    def png(name,im):
        b=io.BytesIO();im.save(b,format='PNG',optimize=True);outputs[name]=b.getvalue()
    for serial in [11079,11147,11148]:
        g=native.table[serial][0];im=native.crop(serial);assert sha(im.tobytes())==g['rgba_sha256'];png(f'{serial}-native.png',im)
        row=dict(size=list(im.size),origin=g['origin'],footprint=g['footprint'],source_rgba_sha256=g['rgba_sha256'])
        if serial==11079:
            arch=[]
            for x in range(0,57,2):
                ys=[y for y in range(80)if im.getpixel((x,y))[3]>127];assert ys;arch.append([x,min(ys)])
            simplified=[]
            for p in arch:
                while len(simplified)>1 and (simplified[-1][0]-simplified[-2][0])*(p[1]-simplified[-1][1])==(simplified[-1][1]-simplified[-2][1])*(p[0]-simplified[-1][0]):simplified.pop()
                simplified.append(p)
            arch=simplified
            polygon=arch+[[56,161],[0,119]];post_polygon=[[24,53],[43,42],[63,55],[67,63],[61,71],[61,158],[40,173],[24,158]]
            leaf_mask=Image.new('1',im.size);ImageDraw.Draw(leaf_mask).polygon([tuple(p)for p in polygon],fill=1)
            post_mask=Image.new('1',im.size);ImageDraw.Draw(post_mask).polygon([tuple(p)for p in post_polygon],fill=1)
            wood=Image.open(ROOT/'assets/textures/edo/wood.png').convert('RGB');stone=Image.open(ROOT/'assets/textures/edo/plaster.png').convert('RGB')
            for master,box,name in [(wood,(10,12,21,36),'wood'),(stone,(29,85,37,120),'stone')]:
                colors=[p[:3]for p in im.crop(box).getdata()if p[3]>127];target=[sum(p[c]for p in colors)/len(colors)for c in range(3)];means=[sum(p[c]for p in master.getdata())/(master.width*master.height)for c in range(3)]
                tile=Image.new('RGBA',master.size);tile.putdata([(*(min(255,max(0,round(p[c]*target[c]/means[c])))for c in range(3)),255)for p in master.getdata()]);png(f'{serial}-{name}.png',tile)
                if name=='wood':wood_tile=tile
            images={name:im.copy()for name in ['leaf-front','post-front','ground','leaf-back']}
            for y in range(im.height):
                for x in range(im.width):
                    p=im.getpixel((x,y));owner='post-front'if post_mask.getpixel((x,y))else'leaf-front'if leaf_mask.getpixel((x,y))else'ground'
                    for name in ['leaf-front','post-front','ground']:images[name].putpixel((x,y),(*p[:3],p[3]if name==owner else 0))
                    assert sum(images[name].getpixel((x,y))[3]for name in ['leaf-front','post-front','ground'])==p[3]
                    images['leaf-back'].putpixel((x,y),(*wood_tile.getpixel((x%wood_tile.width,y%wood_tile.height))[:3],255 if leaf_mask.getpixel((x,y))else 0))
            for name,image in images.items():assert name=='leaf-back'or image.convert('RGB').tobytes()==im.convert('RGB').tobytes();png(f'{serial}-{name}.png',image)
            slope=42/56;offset=119+g['origin'][1]-slope*g['origin'][0]
            row.update(kind='arched_gate',shift=0,leaf_polygon=polygon,arch=arch,leaf_plane_slope=slope,leaf_plane_offset=offset,leaf_thickness=.22,post_feet=[[24,157],[40,170],[59,157]],post_height_pixels=105,post_body_top_pixels=98,hinge_runs=[[[7,41],[31,61]],[[7,82],[31,102]],[[7,119],[31,139]]],inference='Reuse the existing arched leaf/post construction. Hidden leaf bottom continues the observed0,119to29,141floor edge behind its original post; original top contour is sampled directly. Hidden reverse/rim depth is inferred.')
        else:
            row.update(SPECS[serial],kind='masonry_log_screen',inference='Three visible plinth ground corners determine the base. Round log centers/height align to observed native cut-end centers; course seams, hidden masonry/rope and unseen log backs are inferred.')
            mask=Image.new('1',im.size);ImageDraw.Draw(mask).polygon([tuple(p)for p in row['stone_polygon']],fill=1)
            for name in ['stone-front','bark-front']:
                paint=im.copy()
                for y in range(im.height):
                    for x in range(im.width):
                        p=im.getpixel((x,y));keep=p[:3]!=(71,71,71)and bool(mask.getpixel((x,y)))==(name=='stone-front')
                        paint.putpixel((x,y),(*p[:3],p[3]if keep else 0))
                assert paint.convert('RGB').tobytes()==im.convert('RGB').tobytes();png(f'{serial}-{name}.png',paint)
                if name=='stone-front':stone_paint=paint
            master=Image.open(ROOT/'assets/maps/original_crossgate/building-surfaces.png').convert('RGBA').crop((128,2048,256,2176))
            colors=[p[:3]for p in stone_paint.getdata()if p[3]>127 and max(p[:3])>45]
            target=[sum(p[c]for p in colors)/len(colors)for c in range(3)];means=[sum(p[c]for p in master.getdata())/(master.width*master.height)for c in range(3)];row['stone_tint']=[target[c]/means[c]for c in range(3)]
            filled=stone_paint.copy()
            for y in range(im.height):
                for x in range(im.width):
                    p=stone_paint.getpixel((x,y))
                    if not p[3]:
                        color=master.getpixel((x*2%128,y*2%128));filled.putpixel((x,y),(*(max(0,min(255,round(color[c]*row['stone_tint'][c])))for c in range(3)),255))
            assert all(a[:3]==b[:3]for a,b in zip(stone_paint.getdata(),filled.getdata())if a[3]);png(f'{serial}-stone-fill.png',filled)
        rows[str(serial)]=row
    c=json.loads(CATALOG.read_text());w,h,raw,v,bits,a=decode(c['maps']['BlueCrossgate/map/0/43500.dat']);n=w*h
    placements=[dict(serial=int(a.get(s,s)),cell=[i%w,i//w])for i,s in enumerate(v[n:])if int(a.get(s,s))in [11079,11147,11148]]
    assert placements==[dict(serial=11079,cell=[17,115]),dict(serial=11147,cell=[16,116]),dict(serial=11148,cell=[17,116])]
    outputs['data.json']=(json.dumps(dict(graphics=rows,placements=placements,source=43500,source_raw_sha256=sha(raw),source_walk_sha256=sha(bits),reuse=['Existing Il arched leaf/post/metal construction','Existing Tina closed log/end-grain primitive','Existing beveled profile/course and source paint builders']),indent=2)+'\n').encode()
    return outputs

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('--check',action='store_true');args=p.parse_args()
    for name,value in products().items():
        path=OUT/name
        if args.check:assert path.read_bytes()==value,'Stale Minokia timber: '+name
        else:OUT.mkdir(parents=True,exist_ok=True);path.write_bytes(value)
    print('Verified'if args.check else'Prepared','original gate and two distinct masonry/log screens; source/layout preserved.')
