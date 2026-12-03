"""Private blue cottage study; reuse the measured gold footprint, preserve native RGB."""
import argparse
import hashlib
import io
import json
from pathlib import Path
from PIL import Image, ImageDraw
from prepare_east_stilt_bg_pilot import products as gold_products
from review_east_backgrounds import ROOT, CATALOG, Native, decode

OUT=ROOT/'assets/maps/falan/east_region/blue_stilt_study'
REVIEW=ROOT/'build/Other Files/Asset Toolkit/East Gate Region/Stilt Compounds/Blue Study'
CONTRACT=REVIEW.parent/'source-contracts.json'

def sha(value):return hashlib.sha256(value).hexdigest()
def png(image):
    stream=io.BytesIO();image.save(stream,format='PNG',optimize=True);return stream.getvalue()

def products():
    proof=json.loads(CONTRACT.read_text());assert proof['source_catalog_sha256']==sha(CATALOG.read_bytes())
    _,gold_views=gold_products();stencil=gold_views['removed-structure.png'].getchannel('A')
    source=json.loads(CATALOG.read_text())['maps']['BlueCrossgate/map/0/43500.dat'];w,h,raw,values,bits,aliases=decode(source)
    forms=[f for f in proof['forms']if f['graphic']==1233286];pilot=next(f for f in forms if f['source_cell']==[125,101]);native=Native()
    original=Image.new('RGBA',(900,1000));retained=original.copy();removed=original.copy();atlas=Image.new('RGBA',(1024,512));records=[]
    for slot,row in enumerate(pilot['background_context_tuples']):
        x,z=row['cell'];dx,dz=x-125,z-101;g=native.table[row['graphic']][0];image=native.crop(row['graphic']);assert sha(image.tobytes())==row['rgba_sha256']
        px=(dx+dz)*32+g['origin'][0]+400;py=(dz-dx)*24+g['origin'][1]+650
        clean=image.copy();selected=image.copy();delta=0
        for yy in range(image.height):
            for xx in range(image.width):
                red,green,blue,alpha=image.getpixel((xx,yy));point=(px+xx,py+yy)
                if alpha and 0<=point[0]<900 and 0<=point[1]<1000 and stencil.getpixel(point):clean.putpixel((xx,yy),(red,green,blue,0));delta+=1
                else:selected.putpixel((xx,yy),(red,green,blue,0))
        assert clean.convert('RGB').tobytes()==image.convert('RGB').tobytes()
        rect=[2+(slot%8)*68,2+(slot//8)*51,64,47];atlas.paste(clean,rect[:2]);original.alpha_composite(image,(px,py));retained.alpha_composite(clean,(px,py));removed.alpha_composite(selected,(px,py))
        records.append({**row,'relative_cell':[dx,dz],'rect':rect,'removed_alpha_pixels':delta,'derivative_rgba_sha256':sha(clean.tobytes())})
    # Native PG1alpha is preserved whole: the blue roof must never use the gold colour classifier.
    foreground=native.crop(1233286);fg=native.table[1233286][0];painted=removed.copy();painted.alpha_composite(foreground,(400+fg['origin'][0],650+fg['origin'][1]))
    composite=Image.open(REVIEW.parent/pilot['native_composite']).convert('RGBA');box=(314,397,594,834);master=composite.crop(box);front=master.copy();front.putalpha(painted.crop(box).getchannel('A'))
    assert front.convert('RGB').tobytes()==master.convert('RGB').tobytes()
    surfaces=Image.open(ROOT/'assets/maps/falan/east_region/stilt_compounds/1233284-surfaces.png').convert('RGBA')
    petals=master.crop((85,138,213,266));assert petals.getextrema()[3]==(255,255);surfaces.paste(petals,(384,896))
    surfaces.paste(master.crop((145,38,174,74)).resize((128,128),Image.Resampling.BICUBIC),(128,896))
    selected_records=[row for row in records if row['removed_alpha_pixels']];houses=[];family=[];blocked=[];water_exceptions=[];water_images=[];water_slots={}
    for form in forms:
        hx,hz=form['source_cell'];context={(r['cell'][0]-hx,r['cell'][1]-hz):r for r in form['background_context_tuples']}
        houses.append({'cell':[hx,hz],'graphic':1233286,'native_graphic':form['native_graphic'],'rgba_sha256':form['foreground_rgba_sha256'],'borders_existing_town_component':form['borders_existing_town_component']})
        for ref in selected_records:
            key=tuple(ref['relative_cell']);row=context.get(key)
            if row is None or (row['graphic'],row['rgba_sha256'])!=(ref['graphic'],ref['rgba_sha256']):
                x,z=hx+key[0],hz+key[1];index=z*w+x;code=int(values[index]);pg=int(values[w*h+index])
                if 5000<=code<=5008 and pg==0:water_exceptions.append({'house':[hx,hz],'cell':[x,z],'relative_cell':list(key),'native_graphic':code,'original_pg1':pg,'action':'Retain the genuine existing water tuple; no BGsuppression or infill here.'})
                else:blocked.append({'house':[hx,hz],'relative_cell':list(key),'reason':'Selected source subtuple differs'})
                continue
            x,z=row['cell'];image=native.crop(row['graphic']);rect=ref['rect'];clean=atlas.crop((rect[0],rect[1],rect[0]+64,rect[1]+47));near=[]
            for zz in range(max(0,z-12),min(h,z+13)):
                for xx in range(max(0,x-12),min(w,x+13)):
                    code=int(values[zz*w+xx])
                    if 5000<=code<=5008:near.append(((xx-x)**2+(zz-z)**2,zz*w+xx,xx,zz,code))
            assert near;_,_,wx,wz,code=min(near);water=native.crop(code);underlay=Image.new('RGBA',image.size)
            for yy in range(47):
                for xx in range(64):
                    if image.getpixel((xx,yy))[3]and not clean.getpixel((xx,yy))[3]:underlay.putpixel((xx,yy),water.getpixel((xx,yy)))
            token=sha(underlay.tobytes())
            if token not in water_slots:water_slots[token]=len(water_images);water_images.append(underlay)
            slot=water_slots[token];family.append({**row,'house_cell':[hx,hz],'placement_index':z*w+x,'rect':rect,'water_rect':[2+(slot%8)*68,2+(slot//8)*51,64,47],'removed_alpha_pixels':ref['removed_alpha_pixels'],'inferred_water_pixels':sum(pixel[3]>0 for pixel in underlay.getdata()),'water_reference':{'cell':[wx,wz],'native_graphic':code,'rgba_sha256':sha(water.tobytes())}})
    height=1<<max(0,(((len(water_images)+7)//8)*51+1).bit_length());water_atlas=Image.new('RGBA',(1024,height))
    for slot,image in enumerate(water_images):water_atlas.paste(image,(2+(slot%8)*68,2+(slot//8)*51))
    mask=json.loads((ROOT/'assets/maps/falan/east_region/stilt_bg_pilot/mask-source.json').read_text());protected=[]
    for rect in mask['protected_water_rects']:
        same=original.crop(tuple(rect)).tobytes()==retained.crop(tuple(rect)).tobytes();protected.append({'rect':rect,'rgba_unchanged':same})
    report={'status':'PRIVATE blue study; no runtime registration. Exact alpha and actual-map review pending.','source':43500,'graphic':1233286,'source_cell':[125,101],'source_raw_sha256':sha(raw),'source_walk_sha256':sha(bits),'source_contract_sha256':sha(CONTRACT.read_bytes()),'source_foreground_rgba_sha256':pilot['foreground_rgba_sha256'],'crop':list(box),'size':[280,437],'origin':[-86,-253],'gold_geometry_uv_pixel_offset':[0,1],'native_foot_samples_crop':[[175,413],[259,338],[39,326]],'gold_body_geometry_reused':True,'pilot_bg_context_tuples':len(records),'pilot_changed_tuples':len(selected_records),'houses':houses,'backgrounds':family,'tuples':[row for row in family if row['house_cell']==[125,101]],'changed_tuple_count':len(selected_records),'inferred_hidden_water_pixels':sum(row['inferred_water_pixels']for row in family if row['house_cell']==[125,101]),'blocked_subtuples':blocked,'retained_native_water_exceptions':water_exceptions,'protected_water_probes':protected,'limits':['Gold structural ownership stencil is transferred only as a private proposal after visual matching of blue body, stair and three piling feet. All BGalpha pixels require native retained/removed review before enrollment.','Blue PG1roof alpha and every source RGB byte remain authoritative. The gold blue-water classifier is never applied to the blue roof.','Blue roof rear petals and unseen geometry reuse the measured gold model; helmet rear/UV joins and hidden water remain inference.','Three blue houses border the original town component; the fourth is disconnected. No route is added.']}
    outputs={'data.json':(json.dumps(report,indent=2)+'\n').encode(),'1233286-front.png':png(front),'1233286-native.png':png(master),'1233286-surfaces.png':png(surfaces),'atlas-0.png':png(atlas),'inferred-water-atlas-0.png':png(water_atlas)}
    views={'original-bg.png':original,'retained-bg.png':retained,'removed-structure.png':removed}
    return outputs,views

def main():
    parser=argparse.ArgumentParser(description=__doc__);parser.add_argument('--check',action='store_true');args=parser.parse_args();outputs,views=products();stale=[]
    for name,value in outputs.items():
        target=OUT/name
        if args.check:
            if not target.exists()or target.read_bytes()!=value:stale.append(name)
        else:OUT.mkdir(exist_ok=True);target.write_bytes(value)
    if stale:raise SystemExit('Stale blue study: '+','.join(stale))
    if not args.check:
        REVIEW.mkdir(parents=True,exist_ok=True)
        sheet=Image.new('RGB',(1170,340),'#253038');draw=ImageDraw.Draw(sheet)
        for slot,(name,image)in enumerate(views.items()):
            image.save(REVIEW/name);crop=image.crop((270,540,660,845));bg=Image.new('RGBA',crop.size,'#253038');bg.alpha_composite(crop);sheet.paste(bg.convert('RGB'),(slot*390,30));draw.text((slot*390+8,8),name,fill='white')
        sheet.save(REVIEW/'exact-alpha-proposal.jpg',quality=95)
    print('Verified'if args.check else'Prepared','private blue compound geometry/alpha proposal; no runtime registration.')
if __name__=='__main__':main()
