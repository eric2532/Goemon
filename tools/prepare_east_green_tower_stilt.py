"""Measured three northern green-tower compounds; preserve original source RGB and map tuples."""
import argparse
import json
from PIL import Image, ImageDraw
from prepare_east_blue_stilt_compound import sha, png, CONTRACT
from review_east_backgrounds import ROOT, CATALOG, Native, decode

OUT = ROOT/'assets/maps/falan/east_region/green_tower_stilt'
REVIEW = ROOT/'build/Other Files/Asset Toolkit/East Gate Region/Stilt Compounds/Green Tower'

def products():
    proof=json.loads(CONTRACT.read_text());assert proof['source_catalog_sha256']==sha(CATALOG.read_bytes())
    row=json.loads(CATALOG.read_text())['maps']['BlueCrossgate/map/0/43500.dat'];w,h,raw,values,bits,aliases=decode(row);n=w*h;native=Native()
    forms=[f for f in proof['forms']if f['graphic']==1233287 and f['borders_existing_town_component']]
    assert [f['source_cell']for f in forms]==[[44,82],[90,82],[90,143]]
    signatures=[{(r['cell'][0]-f['source_cell'][0],r['cell'][1]-f['source_cell'][1],r['native_graphic'])for r in f['background_context_tuples']}for f in forms]
    assert len(set.intersection(*signatures))==62
    pilot=forms[0];original=Image.open(CONTRACT.parent/pilot['native_composite']).convert('RGBA');front=original.copy();pixels=original.load()
    candidates={(x,y)for y in range(original.height)for x in range(original.width)if (lambda p:p[3]and p[2]>p[1]*1.05 and p[1]>p[0]*1.15)(pixels[x,y])};water=set()
    while candidates:
        seed=candidates.pop();todo=[seed];component={seed}
        while todo:
            x,y=todo.pop()
            for p in [(x-1,y),(x+1,y),(x,y-1),(x,y+1)]:
                if p in candidates:candidates.remove(p);component.add(p);todo.append(p)
        if len(component)>=1000:water.update(component)
    assert len(water)>10000
    water_mask=Image.new('L',original.size)
    for p in water:water_mask.putpixel(p,255)
    ImageDraw.floodfill(water_mask,(0,0),128)
    water.update((x,y)for y in range(original.height)for x in range(original.width)if water_mask.getpixel((x,y))==0)
    for x,y in water:front.putpixel((x,y),(*pixels[x,y][:3],0))
    # The observed piling sole ends at native y763. Detached water glints below
    # this margin stay in the flat BG rather than becoming cottage paint.
    assert 650+native.table[1233287][0]['origin'][1]+native.crop(1233287).getbbox()[3]<768
    for y in range(768,front.height):
        for x in range(front.width):front.putpixel((x,y),(*pixels[x,y][:3],0))
    foreground=native.crop(1233287);fg=native.table[1233287][0]
    for y in range(foreground.height):
        for x in range(foreground.width):
            p=foreground.getpixel((x,y))
            if p[3]:
                point=(400+fg['origin'][0]+x,650+fg['origin'][1]+y);original_pixel=pixels[point[0],point[1]]
                front.putpixel(point,(*original_pixel[:3],max(p[3],front.getpixel(point)[3])))
                if p[3]==255:assert front.getpixel(point)==p
    box=front.getbbox();assert box is not None;master=original.crop(box);paint=front.crop(box)
    assert master.convert('RGB').tobytes()==paint.convert('RGB').tobytes()
    mask=front.getchannel('A');atlas=Image.new('RGBA',(1024,2048));underlay=atlas.copy();records=[];houses=[];views={}
    slot=0
    for form in forms:
        hx,hz=form['source_cell'];houses.append({'cell':[hx,hz],'native_graphic':form['native_graphic'],'graphic':1233287,'rgba_sha256':form['foreground_rgba_sha256']})
        before=Image.new('RGBA',original.size);retained=before.copy();removed=before.copy()
        for item in form['background_context_tuples']:
            x,z=item['cell'];dx,dz=x-hx,z-hz
            if (dx,dz,item['native_graphic'])not in signatures[0]:continue
            g=native.table[item['graphic']][0];im=native.crop(item['graphic']);assert im.size==(64,47)and sha(im.tobytes())==item['rgba_sha256']
            px=(dx+dz)*32+g['origin'][0]+400;py=(dz-dx)*24+g['origin'][1]+650;clean=im.copy();selected=im.copy();fill=Image.new('RGBA',im.size);count=0
            near=[((xx-x)**2+(zz-z)**2,zz*w+xx,xx,zz,int(values[zz*w+xx]))for zz in range(max(0,z-12),min(h,z+13))for xx in range(max(0,x-12),min(w,x+13))if 5000<=values[zz*w+xx]<=5008]
            _,_,wx,wz,code=min(near);water_tile=native.crop(code)
            for yy in range(47):
                for xx in range(64):
                    p=im.getpixel((xx,yy))
                    if p[3]and mask.getpixel((px+xx,py+yy)):
                        clean.putpixel((xx,yy),(*p[:3],0));fill.putpixel((xx,yy),water_tile.getpixel((xx,yy)));count+=1
                    else:selected.putpixel((xx,yy),(*p[:3],0))
            assert clean.convert('RGB').tobytes()==im.convert('RGB').tobytes()
            before.alpha_composite(im,(px,py));retained.alpha_composite(clean,(px,py));removed.alpha_composite(selected,(px,py))
            if not count:continue
            rect=[2+slot%8*68,2+slot//8*51,64,47];atlas.paste(clean,rect[:2]);underlay.paste(fill,rect[:2]);slot+=1
            records.append({**item,'house_cell':[hx,hz],'placement_index':z*w+x,'rect':rect,'water_rect':rect,'removed_alpha_pixels':count,'derivative_rgba_sha256':sha(clean.tobytes()),'water_reference':{'cell':[wx,wz],'native_graphic':code,'rgba_sha256':sha(water_tile.tobytes())}})
        views[str(hx)+'-'+str(hz)+'-original-bg.png']=before;views[str(hx)+'-'+str(hz)+'-retained-bg.png']=retained;views[str(hx)+'-'+str(hz)+'-raised-structure.png']=removed
    assert len({tuple(r['cell'])for r in records})==len(records)
    pools=json.loads((CONTRACT.parent/'Cottage Pool Contracts/source-pools.json').read_text());lots=[p for p in pools['source_lots']if p['house_cell']in[h['cell']for h in houses]]
    assert len(lots)==3 and all(p['eligible_for_private_datum_review']for p in lots)
    pool_records=[r for lot in lots for r in lot['tuples']];assert len(pool_records)==313 and not({tuple(r['cell'])for r in pool_records}&{tuple(r['cell'])for r in records})
    shifted=lambda p:[p[0]-box[0],p[1]-box[1]]
    modules=[]
    for base in [[348,534],[391,585]]:
        modules.append({'role':'observed left roof lobe','base':shifted(base),'level_pixels':146,'height_pixels':76,'diameter':131,'material':'leaf_roof_red','profile':[[0,.9],[.1,1],[.32,.91],[.58,.7],[.82,.4],[1,.045]]})
    modules += [
        {'role':'observed rear turret timber wall','base':shifted([572,545]),'level_pixels':75,'height_pixels':110,'diameter':80,'material':'timber','profile':[[0,1],[.06,1.03],[.92,1],[1,1.06]]},
        {'role':'observed green rear turret roof','base':shifted([572,435]),'level_pixels':185,'height_pixels':110,'diameter':110,'material':'leaf_roof_green','profile':[[0,1],[.1,1.04],[.36,.90],[.62,.64],[.87,.32],[1,.06]]},
        {'role':'inferred hidden turret support','base':shifted([572,620]),'level_pixels':0,'height_pixels':75,'diameter':22,'material':'timber','tiled_front':True,'profile':[[0,.8],[.12,1],[.3,.65],[.9,.65],[1,.9]]}]
    surfaces=Image.open(ROOT/'assets/maps/falan/east_region/red_stilt_study/1233283-surfaces.png').convert('RGBA')
    library=Image.open(ROOT/'assets/maps/falan/east_region/landmarks/surfaces.png').convert('RGBA')
    surfaces.paste(library.crop((128,896,256,1024)),(128,896))
    existing_wood=Image.open(ROOT/'assets/maps/original_crossgate/building-surfaces.png').convert('RGBA').crop((256,1664,384,1792))
    surfaces.paste(existing_wood,(384,128))
    window=original.crop((420,628,480,698));assert window.getextrema()[3]==(255,255)
    surfaces.paste(window.resize((128,128),Image.Resampling.BICUBIC),(128,512))
    masks={name:paint.copy()for name in ['wall-paint','red-roof-paint','green-roof-paint']}
    for y in range(paint.height):
        for x in range(paint.width):
            red,green_,blue,alpha=paint.getpixel((x,y));native_x=x+box[0];native_y=y+box[1]
            petal=red>green_*1.35 and red>blue*1.4
            green_roof_region=520<=native_x<619 and 319<=native_y<445
            selected={'wall-paint':not petal and not green_roof_region,'red-roof-paint':red>green_*1.45 and red>blue*1.55,
                      'green-roof-paint':520<=native_x<619 and 319<=native_y<445 and (green_>red*1.02 and green_>blue*1.05 or min(red,green_,blue)>110 and max(red,green_,blue)-min(red,green_,blue)<50)}
            for name,keep in selected.items():
                if not keep:masks[name].putpixel((x,y),(red,green_,blue,0))
    data={'status':'Prepared measured northern green-tower family; no runtime enrollment yet.','source':43500,'graphic':1233287,'source_raw_sha256':sha(raw),'source_walk_sha256':sha(bits),'source_contract_sha256':sha(CONTRACT.read_bytes()),'source_foreground_rgba_sha256':pilot['foreground_rgba_sha256'],'crop':list(box),'size':list(paint.size),'origin':[box[0]-400,box[1]-650],'main_red_native_pixel_offset':[-2,-49],'measured_main_piling_bases_native':[[352,704],[442,763]],'modules':modules,'houses':houses,'backgrounds':records,'changed_tuple_count':len(records),'water_alpha_removed':len(water),'front_rgba_sha256':sha(paint.tobytes()),'limits':['Reuse the red main body, roof, stairs, four supports and helmet; source feet align within two native pixels after a measured(-2,-49)pixel projection offset. Main hidden round depth stays inferred.','The northern three compounds share62exact relative BG tuples. Southern58,191has a different one-lobe layout and is deliberately not enrolled. Preserve its original source.','Two original left roof lobes and one green rear tower use existing closed curved roof/wall modules, not new buildings. Hidden joining depth/support remain reconstruction.','Original PG1, source RGB, raw/walk/collision/entrances/NPCs and roads remain unchanged. Only exact structural BGalpha is replaced; locally sampled hidden water is inferred.','Native blue hanging lamps/window pixels outside the large connected water components retain their alpha. Rear paint joins, roof-leaf and hanging-detail depth need actual views.']}
    pool={'source_raw_sha256':sha(raw),'source_walk_sha256':sha(bits),'lots':lots,'translation':2.112,'original_y':-2.1,'candidate_y':.012,'pure_water_cells':313}
    outputs={'data.json':(json.dumps(data,indent=2)+'\n').encode(),'pool-water.json':(json.dumps(pool,indent=2)+'\n').encode(),'1233287-native.png':png(master),'1233287-front.png':png(paint),'1233287-surfaces.png':png(surfaces),'atlas-0.png':png(atlas),'inferred-water-atlas-0.png':png(underlay)}
    for name,im in masks.items():
        assert im.convert('RGB').tobytes()==paint.convert('RGB').tobytes()
        outputs[name+'.png']=png(im)
    return outputs,views

def main():
    parser=argparse.ArgumentParser(description=__doc__);parser.add_argument('--check',action='store_true');args=parser.parse_args();outputs,views=products();stale=[]
    for name,value in outputs.items():
        p=OUT/name
        if args.check:
            if not p.exists()or p.read_bytes()!=value:stale.append(name)
        else:OUT.mkdir(exist_ok=True);p.write_bytes(value)
    if stale:raise SystemExit('Stale green-tower assets: '+','.join(stale))
    if not args.check:
        REVIEW.mkdir(exist_ok=True)
        for name,im in views.items():im.save(REVIEW/name)
    print('Verified'if args.check else'Prepared','three original northern green-tower compounds; no map or runtime changes.')

if __name__=='__main__':main()
