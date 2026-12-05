"""Recover original Minokia arch depth and open gate leaves; keep source maps immutable."""
import argparse
import hashlib
import io
import json
from collections import deque
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw, ImageFilter
from review_east_backgrounds import Native, CATALOG, decode

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'assets/maps/falan/east_region/minokia_arch_gates'
REPORT=ROOT/'build/Other Files/Asset Toolkit/East Gate Region/Minokia Canal Props'
ARCHES={11331:[84,205],11332:[36,288]}
GATES={
    11075:dict(leaf_bottom=[[36,119],[76,153]],arch_x=[36,84],post_feet=[[3,113],[18,125],[34,114]],post_polygon=[[2,10],[18,0],[35,10],[35,113],[18,126],[2,115]],wood_sample=[49,22,57,40],stone_sample=[7,40,15,70],hinge_runs=[[[40,43],[69,64]],[[40,83],[69,104]]]),
    11076:dict(leaf_bottom=[[11,129],[53,162]],arch_x=[11,61],post_feet=[[0,117],[14,128],[30,117]],post_polygon=[[0,13],[14,3],[30,13],[30,116],[14,128],[0,118]],wood_sample=[30,26,38,43],stone_sample=[1,40,6,80],hinge_runs=[[[16,48],[53,73]],[[16,93],[53,119]]])}

def sha(b):return hashlib.sha256(b).hexdigest()
def largest(points):
    todo=set(points);best=set()
    while todo:
        seed=todo.pop();part={seed};queue=deque([seed])
        while queue:
            x,y=queue.popleft()
            for p in [(x-1,y),(x+1,y),(x,y-1),(x,y+1)]:
                if p in todo:todo.remove(p);part.add(p);queue.append(p)
        if len(part)>len(best):best=part
    return best

def products():
    native=Native();outputs={};rows={};wood_master=Image.open(ROOT/'assets/textures/edo/wood.png').convert('RGB');plaster=Image.open(ROOT/'assets/textures/edo/plaster.png').convert('RGB')
    def png(name,im):
        b=io.BytesIO();im.save(b,format='PNG',optimize=True);outputs[name]=b.getvalue()
    for serial in [11331,11332,11075,11076]:
        g,_=native.table[serial];im=native.crop(serial);assert sha(im.tobytes())==g['rgba_sha256'];png(f'{serial}-native.png',im)
        row=dict(serial=serial,size=list(im.size),origin=g['origin'],footprint=g['footprint'],source_rgba_sha256=g['rgba_sha256'])
        if serial in ARCHES:
            # The dark occluded face is structural stone, but must never become visible face paint.
            points={(x,y)for y in range(im.height)for x in range(im.width)if im.getpixel((x,y))[3]>=128 and im.getpixel((x,y))[:3]!=(29,0,0) and im.getpixel((x,y))[:3]!=(71,71,71)}
            component=largest(points);mask=Image.new('L',im.size)
            for p in component:mask.putpixel(p,255)
            ImageDraw.floodfill(mask,(0,im.height-1),128)
            mask=mask.point(lambda p:255 if p in [0,255]else 0).filter(ImageFilter.MaxFilter(3))
            physical=Image.new('L',im.size)
            hidden={(x,y)for y in range(im.height)for x in range(im.width)if im.getpixel((x,y))[3]>=128 and im.getpixel((x,y))[:3]==(29,0,0)}
            structural=largest(points|hidden)
            for p in structural:physical.putpixel(p,255)
            ImageDraw.floodfill(physical,(0,im.height-1),128)
            physical=physical.point(lambda p:255 if p in [0,255]else 0).filter(ImageFilter.MaxFilter(3))
            face=physical.copy()
            # The observed square post has32x24pixel front-to-back depth. Invert that extrusion.
            for x in range(1,33):
                shifted=Image.new('L',physical.size);shifted.paste(physical,(x,round(x*.75)));face=ImageChops.darker(face,shifted)
            kept=largest((x,y)for y in range(face.height)for x in range(face.width)if face.getpixel((x,y)))
            assert len(kept)>1200
            face=Image.new('L',im.size)
            for p in kept:face.putpixel(p,255)
            png(f'{serial}-face-mask.png',face)
            paint=im.copy()
            for y in range(im.height):
                for x in range(im.width):
                    if not mask.getpixel((x,y)) or im.getpixel((x,y))[:3]==(29,0,0):paint.putpixel((x,y),(*im.getpixel((x,y))[:3],0))
            assert paint.convert('RGB').tobytes()==im.convert('RGB').tobytes();png(f'{serial}-front.png',paint)
            moss_box=(43,8,51,16)if serial==11331 else(80,13,88,21);moss=im.crop(moss_box)
            assert moss.getextrema()[3]==(255,255);png(f'{serial}-moss.png',moss.resize((128,128),Image.Resampling.BICUBIC))
            px,py=ARCHES[serial];u=px+g['origin'][0];v=py+g['origin'][1]
            row.update(kind='stone_arch_half',front_z=u*3/64+v/16,depth=3.,depth_projection=[-32,-24],ground_near_pixel=[px,py],front_mask_pixels=len(kept),native_stone_component_pixels=len(component),native_structural_component_pixels=len(structural),physical_includes_native_unseen_face=True,inference='Observed32x24pixel square-post depth; inverse extrusion includes native dark occluded structural stone, excluded from visible paint. Hidden rear material and subpixel bedding are inferred.')
        else:
            spec=GATES[serial];arch=[]
            for x in range(spec['arch_x'][0],spec['arch_x'][1]+1,2):
                ys=[y for y in range(80)if im.getpixel((x,y))[3]>=128]
                assert ys,(serial,x);arch.append([x,min(ys)])
            bottom=[]
            for x in range(spec['arch_x'][1],spec['arch_x'][0]-1,-2):
                ys=[y for y in range(im.height)if im.getpixel((x,y))[3]>=128 and im.getpixel((x,y))[:3]!=(71,71,71)]
                assert ys;bottom.append([x,max(ys)])
            polygon=arch+bottom;leaf_mask=Image.new('1',im.size);ImageDraw.Draw(leaf_mask).polygon([tuple(p)for p in polygon],fill=1);post_mask=Image.new('1',im.size);ImageDraw.Draw(post_mask).polygon([tuple(p)for p in spec['post_polygon']],fill=1)
            def colored(master,box):
                colors=[p[:3]for p in im.crop(tuple(box)).getdata()if p[3]>=128];assert colors
                target=[sum(p[c]for p in colors)/len(colors)for c in range(3)];means=[sum(p[c]for p in master.getdata())/(master.width*master.height)for c in range(3)]
                tile=Image.new('RGBA',master.size);tile.putdata([(*(max(0,min(255,round(p[c]*target[c]/means[c])))for c in range(3)),255)for p in master.getdata()]);return tile
            wood=colored(wood_master,spec['wood_sample']);stone=colored(plaster,spec['stone_sample']);png(f'{serial}-wood.png',wood);png(f'{serial}-stone.png',stone)
            leaf=im.copy();post=im.copy();ground=im.copy();back=im.copy()
            for y in range(im.height):
                for x in range(im.width):
                    p=im.getpixel((x,y));owner='post'if post_mask.getpixel((x,y))else'leaf'if leaf_mask.getpixel((x,y))else'ground'
                    for name,image in [('leaf',leaf),('post',post),('ground',ground)]:image.putpixel((x,y),(*p[:3],p[3]if owner==name else 0))
                    assert leaf.getpixel((x,y))[3]+post.getpixel((x,y))[3]+ground.getpixel((x,y))[3]==p[3]
                    back.putpixel((x,y),(*wood.getpixel((x%wood.width,y%wood.height))[:3],255 if leaf_mask.getpixel((x,y))else 0))
            for name,image in [('leaf-front',leaf),('post-front',post),('ground',ground),('leaf-back',back)]:png(f'{serial}-{name}.png',image)
            a,b=spec['leaf_bottom'];slope=(b[1]-a[1])/(b[0]-a[0]);offset=a[1]+g['origin'][1]-slope*(a[0]+g['origin'][0])
            row.update(spec,kind='open_gate_leaf',shift=0,leaf_polygon=polygon,arch=arch,leaf_plane_slope=slope,leaf_plane_offset=offset,leaf_thickness=.22,post_height_pixels=104,post_body_top_pixels=97)
        rows[str(serial)]=row
    c=json.loads(CATALOG.read_text());w,h,raw,values,bits,aliases=decode(c['maps']['BlueCrossgate/map/0/43500.dat']);n=w*h
    placements=[dict(serial=int(aliases.get(s,s)),cell=[i%w,i//w])for i,s in enumerate(values[n:])if int(aliases.get(s,s))in rows or str(int(aliases.get(s,s)))in rows]
    assert len(placements)==5 and sorted(p['serial']for p in placements)==[11075,11075,11076,11331,11332]
    data=dict(graphics=rows,placements=placements,source=43500,source_raw_sha256=sha(raw),source_walk_sha256=sha(bits),source_catalog_sha256=sha(CATALOG.read_bytes()),reuse=['Existing closed Shapes.extrude/native surface builders and weathered stone material','Existing Il leaf/post/rim/metal construction with source-specific Minokia inputs','Existing Edo wood/plaster grain; original source art and gameplay remain unchanged'],scope='Only five original43500placements. No collider, opening, door trigger, route, NPC or Survival change. Actual map source/reverse review is required.')
    outputs['data.json']=(json.dumps(data,indent=2)+'\n').encode();return outputs

if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__);parser.add_argument('--check',action='store_true');args=parser.parse_args()
    for name,value in products().items():
        path=OUT/name
        if args.check:assert path.read_bytes()==value,'Stale Minokia arch/gate asset: '+name
        else:OUT.mkdir(exist_ok=True);path.write_bytes(value)
    print('Verified'if args.check else'Prepared','two native arch halves and three original open gate placements; maps unchanged.')
