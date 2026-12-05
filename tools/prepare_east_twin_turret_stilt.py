"""Prepare the complete67,115native cottage only; preserve the incomplete southern copy."""
import argparse
import json
import math
from PIL import Image, ImageDraw
from prepare_east_blue_stilt_compound import sha, png, CONTRACT
from review_east_backgrounds import ROOT, CATALOG, Native, decode

OUT = ROOT/'assets/maps/falan/east_region/twin_turret_stilt'
REVIEW = CONTRACT.parent/'Twin Turret'


def products():
    proof = json.loads(CONTRACT.read_text())
    assert proof['source_catalog_sha256'] == sha(CATALOG.read_bytes())
    form = next(f for f in proof['forms'] if f['graphic'] == 1233285 and f['source_cell'] == [67,115])
    assert form['borders_existing_town_component'] and len(form['background_context_tuples']) == 58
    source = json.loads(CATALOG.read_text())['maps']['BlueCrossgate/map/0/43500.dat']
    w,h,raw,values,bits,aliases = decode(source)
    native = Native()
    original = Image.open(CONTRACT.parent/form['native_composite']).convert('RGBA')
    front = original.copy()
    pixels = original.load()
    candidates = {(x,y) for y in range(original.height) for x in range(original.width)
                  if (lambda p:p[3] and p[2]>p[1]*1.05 and p[1]>p[0]*1.15)(pixels[x,y])}
    water = set()
    while candidates:
        seed = candidates.pop(); todo=[seed]; component={seed}
        while todo:
            x,y=todo.pop()
            for p in [(x-1,y),(x+1,y),(x,y-1),(x,y+1)]:
                if p in candidates:candidates.remove(p);component.add(p);todo.append(p)
        if len(component)>=1000:water.update(component)
    assert len(water)>10000
    mask=Image.new('L',original.size)
    for p in water:mask.putpixel(p,255)
    ImageDraw.floodfill(mask,(0,0),128)
    water.update((x,y)for y in range(original.height)for x in range(original.width)if mask.getpixel((x,y))==0)
    for x,y in water:front.putpixel((x,y),(*pixels[x,y][:3],0))
    fg=native.table[1233285][0];foreground=native.crop(1233285)
    opaque=0
    for y in range(foreground.height):
        for x in range(foreground.width):
            p=foreground.getpixel((x,y))
            if not p[3]:continue
            at=(400+fg['origin'][0]+x,650+fg['origin'][1]+y);current=pixels[at[0],at[1]]
            front.putpixel(at,(*current[:3],max(p[3],front.getpixel(at)[3])))
            if p[3]==255:assert front.getpixel(at)==p;opaque+=1
    box=front.getbbox();paint=front.crop(box);master=original.crop(box)
    assert paint.convert('RGB').tobytes()==master.convert('RGB').tobytes()
    structural=front.getchannel('A');atlas=Image.new('RGBA',(1024,512));underlay=atlas.copy();records=[]
    before=Image.new('RGBA',original.size);retained=before.copy();removed=before.copy()
    for item in form['background_context_tuples']:
        x,z=item['cell'];g=native.table[item['graphic']][0];image=native.crop(item['graphic'])
        assert image.size==(64,47) and sha(image.tobytes())==item['rgba_sha256']
        px=(x+z-182)*32+g['origin'][0]+400;py=(z-x-48)*24+g['origin'][1]+650
        clean=image.copy();selected=image.copy();fill=Image.new('RGBA',image.size);count=0
        nearby=[((xx-x)**2+(zz-z)**2,zz*w+xx,xx,zz,int(values[zz*w+xx]))for zz in range(max(0,z-12),min(h,z+13))for xx in range(max(0,x-12),min(w,x+13))if 5000<=values[zz*w+xx]<=5008]
        _,_,wx,wz,code=min(nearby);sample=native.crop(code)
        for yy in range(47):
            for xx in range(64):
                p=image.getpixel((xx,yy))
                if p[3] and structural.getpixel((px+xx,py+yy)):
                    clean.putpixel((xx,yy),(*p[:3],0));fill.putpixel((xx,yy),sample.getpixel((xx,yy)));count+=1
                else:selected.putpixel((xx,yy),(*p[:3],0))
        assert clean.convert('RGB').tobytes()==image.convert('RGB').tobytes()
        before.alpha_composite(image,(px,py));retained.alpha_composite(clean,(px,py));removed.alpha_composite(selected,(px,py))
        if not count:continue
        slot=len(records);rect=[2+slot%8*68,2+slot//8*51,64,47];atlas.paste(clean,rect[:2]);underlay.paste(fill,rect[:2])
        records.append({**item,'house_cell':[67,115],'placement_index':z*w+x,'rect':rect,'water_rect':rect,'removed_alpha_pixels':count,'derivative_rgba_sha256':sha(clean.tobytes()),'water_reference':{'cell':[wx,wz],'native_graphic':code,'rgba_sha256':sha(sample.tobytes())}})
    pools=json.loads((CONTRACT.parent/'Cottage Pool Contracts/source-pools.json').read_text())
    lot=next(p for p in pools['source_lots']if p['house_cell']==[67,115])
    assert lot['eligible_for_private_datum_review'] and len(lot['tuples'])==97
    assert not {tuple(r['cell'])for r in records}&{tuple(r['cell'])for r in lot['tuples']}
    other=set()
    for folder,file in [('stilt_bg_pilot','gold-family.json'),('red_stilt_study','backgrounds.json'),('blue_stilt_study','data.json'),('green_tower_stilt','data.json')]:
        old=json.loads((ROOT/'assets/maps/falan/east_region'/folder/file).read_text())
        other.update(tuple(r['cell'])for r in old.get('backgrounds',[]))
    assert not other&{tuple(r['cell'])for r in records}
    shifted=lambda p:[p[0]-box[0],p[1]-box[1]]
    modules=[]
    for name,delta,level in [('left', [0,0],75),('rear',[195,-126],75)]:
        for role,base,local_height,height,diameter,material,profile in [
            ('lower timber',[311,614],0,60,100,'timber',[[0,.94],[.08,1],[.94,1],[1,1.04]]),
            ('middle petal skirt',[311,554],60,40,125,'leaf_roof_red',[[0,1],[.15,1.02],[.5,.93],[1,.80]]),
            ('upper timber',[311,514],100,50,100,'timber',[[0,.98],[.08,1],[.94,1],[1,1.04]]),
            ('petal bud crown',[311,464],150,50,125,'leaf_roof_red',[[0,1],[.2,.95],[.5,.72],[.75,.50],[1,.38]])]:
            row=dict(role=name+' '+role,base=shifted([base[0]+delta[0],base[1]+delta[1]]),level_pixels=level+local_height,height_pixels=height,diameter=diameter,material=material,profile=profile)
            if role=='petal bud crown':row['rim_offsets']=[round(4*math.sin(i*math.tau*5/32),3)for i in range(32)]
            modules.append(row)
    surfaces=Image.open(ROOT/'assets/maps/falan/east_region/red_stilt_study/1233283-surfaces.png').convert('RGBA')
    petals=original.crop((273,451,311,485));assert petals.getextrema()[3]==(255,255)
    surfaces.paste(petals.resize((128,128),Image.Resampling.BICUBIC),(256,896))
    data=dict(status='Measured complete northern twin-turret compound; actual review required.',source=43500,graphic=1233285,source_raw_sha256=sha(raw),source_walk_sha256=sha(bits),source_contract_sha256=sha(CONTRACT.read_bytes()),source_foreground_rgba_sha256=form['foreground_rgba_sha256'],crop=list(box),size=list(paint.size),origin=[box[0]-400,box[1]-650],main_red_native_pixel_offset=[-64,-96],main_visible_piling_native=[380,716],modules=modules,houses=[dict(cell=[67,115],native_graphic=form['native_graphic'],graphic=1233285,rgba_sha256=form['foreground_rgba_sha256'])],backgrounds=records,changed_tuple_count=len(records),foreground_opaque_pixels_preserved=opaque,petal_source_crop=[273,451,311,485],side_roof_pitch=[38/(math.sqrt(2)*(32/3)),34*.045],water_alpha_removed=len(water),front_rgba_sha256=sha(paint.tobytes()),original_entrance=[68,118,43540],limits=['Main red round body/roof/stairs/supports are reused at the measured(-64,-96)native pixel shift; the side towers have their own native dark petals and stacked timber forms.','Both turret loft floors, hidden supports, back paint and crown depth are inferred from the single native drawing. No building, route or gameplay ownership is added.','Only complete67,115is enrolled; incomplete disconnected37,186remains unchanged.','Exact original RGB/PG1/raw/walk/actors/entrance retained. Structural BGalpha changes only for the explicit source tuples; sampled hidden water is inferred.'])
    pool=dict(source_raw_sha256=sha(raw),source_walk_sha256=sha(bits),lots=[lot],translation=2.112,original_y=-2.1,candidate_y=.012,pure_water_cells=97)
    outputs={'data.json':(json.dumps(data,indent=2)+'\n').encode(),'pool-water.json':(json.dumps(pool,indent=2)+'\n').encode(),'1233285-native.png':png(master),'1233285-front.png':png(paint),'side-surfaces.png':png(surfaces),'atlas-0.png':png(atlas),'inferred-water-atlas-0.png':png(underlay)}
    return outputs,{'original-bg.png':before,'retained-bg.png':retained,'raised-structure.png':removed}


if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__);parser.add_argument('--check',action='store_true');args=parser.parse_args();outputs,views=products()
    for name,value in outputs.items():
        path=OUT/name
        if args.check:assert path.read_bytes()==value,'Stale twin-turret asset: '+name
        else:OUT.mkdir(exist_ok=True);path.write_bytes(value)
    if not args.check:
        REVIEW.mkdir(parents=True,exist_ok=True)
        for name,image in views.items():image.save(REVIEW/name)
    print('Verified'if args.check else'Prepared','one original complete twin-turret cottage; southern source unchanged.')
