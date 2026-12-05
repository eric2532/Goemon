"""Partition original11080 into native leaf/post/ground paint for the existing gate builder."""
import argparse, hashlib, io, json
from pathlib import Path
from PIL import Image, ImageDraw
from review_east_backgrounds import Native

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'assets/maps/falan/east_region/native_gate_11080'
def products():
    native=Native();g=native.table[11080][0];im=native.crop(11080)
    assert hashlib.sha256(im.tobytes()).hexdigest()==g['rgba_sha256']
    outputs={}
    def png(name,image):
        b=io.BytesIO();image.save(b,format='PNG',optimize=True);outputs[name]=b.getvalue()
    png('11080-native.png',im)
    arch=[]
    for x in range(0,51,2):
        ys=[y for y in range(80)if im.getpixel((x,y))[3]>127];assert ys
        arch.append([x,min(ys)])
    polygon=arch+[[52,151],[0,112]]
    post_polygon=[[50,34],[64,24],[84,37],[84,44],[79,50],[79,140],[66,153],[51,141]]
    leaf_mask=Image.new('1',im.size);ImageDraw.Draw(leaf_mask).polygon([tuple(p)for p in polygon],fill=1)
    post_mask=Image.new('1',im.size);ImageDraw.Draw(post_mask).polygon([tuple(p)for p in post_polygon],fill=1)
    masters=[('wood','wood.png',(12,20,22,42)),('stone','plaster.png',(56,75,64,105))]
    for name,file,box in masters:
        master=Image.open(ROOT/'assets/textures/edo'/file).convert('RGB')
        colors=[p[:3]for p in im.crop(box).getdata()if p[3]>127];assert colors
        target=[sum(p[c]for p in colors)/len(colors)for c in range(3)]
        means=[sum(p[c]for p in master.getdata())/(master.width*master.height)for c in range(3)]
        tile=Image.new('RGBA',master.size);tile.putdata([(*(min(255,max(0,round(p[c]*target[c]/means[c])))for c in range(3)),255)for p in master.getdata()]);png('11080-'+name+'.png',tile)
        if name=='wood':wood=tile
    images={name:im.copy()for name in ['leaf-front','post-front','ground','leaf-back']}
    for y in range(im.height):
        for x in range(im.width):
            p=im.getpixel((x,y));owner='post-front'if post_mask.getpixel((x,y))else'leaf-front'if leaf_mask.getpixel((x,y))else'ground'
            for name in ['leaf-front','post-front','ground']:images[name].putpixel((x,y),(*p[:3],p[3]if name==owner else 0))
            assert sum(images[name].getpixel((x,y))[3]for name in ['leaf-front','post-front','ground'])==p[3]
            images['leaf-back'].putpixel((x,y),(*wood.getpixel((x%wood.width,y%wood.height))[:3],255 if leaf_mask.getpixel((x,y))else 0))
    for name,image in images.items():
        assert name=='leaf-back'or image.convert('RGB').tobytes()==im.convert('RGB').tobytes()
        png('11080-'+name+'.png',image)
    slope=39/52;offset=112+g['origin'][1]-slope*g['origin'][0]
    spec=dict(serial=11080,size=list(im.size),origin=g['origin'],footprint=g['footprint'],source_rgba_sha256=g['rgba_sha256'],kind='arched_gate',shift=0,leaf_polygon=polygon,arch=arch,leaf_plane_slope=slope,leaf_plane_offset=offset,leaf_thickness=.22,post_feet=[[52,140],[66,151],[80,140]],post_height_pixels=103,post_body_top_pixels=96,hinge_runs=[[[4,37],[46,68]],[[4,78],[46,109]],[[4,108],[46,139]]],inference='Original native arch, floor edge and post corners determine the leaf/post. Occluded lower leaf edge, reverse wood/stone, cap/rim/metal section depths are inferred; no mirror of11079.')
    outputs['data.json']=(json.dumps(spec,indent=2)+'\n').encode();return outputs

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('--check',action='store_true');args=p.parse_args()
    for name,body in products().items():
        path=OUT/name
        if args.check:assert path.read_bytes()==body,'Stale native11080 source partition: '+name
        else:OUT.mkdir(parents=True,exist_ok=True);path.write_bytes(body)
    print('Verified'if args.check else'Prepared','original11080native RGB/alpha partitions, source outline and post feet; source maps untouched')
