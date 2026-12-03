"""Pin the red cottage's two matching58-tuple compounds; retain genuine water paint."""
import argparse
import io
import json
from PIL import Image
from prepare_east_red_stilt_compound import OUT, CONTRACT, png, products, sha
from prepare_east_nature import outline
from review_east_backgrounds import CATALOG, ROOT, Native, decode


def prepare():
    source=json.loads(CATALOG.read_text())['maps']['BlueCrossgate/map/0/43500.dat']
    w,h,raw,v,bits,aliases=decode(source);n=w*h;native=Native();proof=json.loads(CONTRACT.read_text())
    prepared=products();core=Image.open(io.BytesIO(prepared['1233283-kind-core.png'])).convert('RGBA')
    front=Image.open(io.BytesIO(prepared['1233283-front.png'])).convert('RGBA')
    data=json.loads(prepared['data.json']);box=data['graphics']['1233283']['native_composite_crop']
    structure=Image.new('L',core.size);structure.paste(front.getchannel('A'),box[:2])
    pilot=next(f for f in proof['forms']if f['graphic']==1233283 and f['source_cell']==[68,82])
    shared={tuple(r)for r in proof['repeated_drawing_proofs']['1233283']['shared_relative_bg_tuples']}
    refs=[r for r in pilot['background_context_tuples']if (r['cell'][0]-68,r['cell'][1]-82,r['native_graphic'])in shared]
    assert len(refs)==58
    atlas=Image.new('RGBA',(1024,512));water_atlas=Image.new('RGBA',(1024,1024));records=[];houses=[];views=[];protected=0
    for house_index,form in enumerate(f for f in proof['forms']if f['graphic']==1233283):
        hx,hz=form['source_cell'];context={(r['cell'][0]-hx,r['cell'][1]-hz):r for r in form['background_context_tuples']}
        pg=int(v[n+hz*w+hx]);assert aliases.get(pg,pg)==1233283
        houses.append({'cell':[hx,hz],'native_graphic':pg,'graphic':1233283,'rgba_sha256':form['foreground_rgba_sha256'],'borders_existing_town_component':form['borders_existing_town_component']})
        original=Image.new('RGBA',core.size);retained=original.copy();removed=original.copy()
        for slot,ref in enumerate(refs):
            dx,dz=ref['cell'][0]-68,ref['cell'][1]-82;row=context[(dx,dz)]
            assert (row['native_graphic'],row['graphic'],row['rgba_sha256'])==(ref['native_graphic'],ref['graphic'],ref['rgba_sha256'])
            x,z=row['cell'];index=z*w+x;assert int(v[index])==row['native_graphic']
            g=native.table[row['graphic']][0];image=native.crop(row['graphic']);assert image.size==(64,47)
            clean=image.copy();selected=image.copy();underlay=Image.new('RGBA',image.size)
            px=(dx+dz)*32+g['origin'][0]+400;py=(dz-dx)*24+g['origin'][1]+650
            nearby=[((xx-x)**2+(zz-z)**2,zz*w+xx,xx,zz,int(v[zz*w+xx]))for zz in range(max(0,z-12),min(h,z+13))for xx in range(max(0,x-12),min(w,x+13))if 5000<=v[zz*w+xx]<=5008]
            _,_,wx,wz,code=min(nearby);water=native.crop(code);delta=0
            for yy in range(47):
                for xx in range(64):
                    p=(px+xx,py+yy);pixel=image.getpixel((xx,yy))
                    if pixel[3]and 0<=p[0]<900 and 0<=p[1]<1000 and structure.getpixel(p):
                        clean.putpixel((xx,yy),(*pixel[:3],0));underlay.putpixel((xx,yy),water.getpixel((xx,yy)));delta+=1
                    else:
                        selected.putpixel((xx,yy),(*pixel[:3],0))
                        if pixel[3]:protected+=1
            assert clean.convert('RGB').tobytes()==image.convert('RGB').tobytes()
            tx,ty=2+slot%8*68,2+slot//8*51;atlas.paste(clean,(tx,ty));ws=house_index*58+slot;wx0,wy0=2+ws%8*68,2+ws//8*51;water_atlas.paste(underlay,(wx0,wy0))
            if delta:records.append({**row,'house_cell':[hx,hz],'placement_index':index,'rect':[tx,ty,64,47],'water_rect':[wx0,wy0,64,47],'removed_alpha_pixels':delta,'derivative_rgba_sha256':sha(clean.tobytes()),'water_reference':{'cell':[wx,wz],'native_graphic':code,'rgba_sha256':sha(water.tobytes())}})
            original.alpha_composite(image,(px,py));retained.alpha_composite(clean,(px,py));removed.alpha_composite(selected,(px,py))
        views.append((form['source_cell'],original,retained,removed))
    # These pilot-only headers form the visible left roof wing in the full native
    # compound. The repeated58-tuple intersection omitted them; they are not a second house.
    wing_cells={(68,78):25736,(69,78):25737,(70,78):25738,(68,79):25510,(69,79):25511,(70,79):25512}
    wing_native=Image.new('RGBA',core.size);wing_front=wing_native.copy();wing_retained=wing_native.copy();wing_rows=[]
    water_palette={p[:3]for serial in range(5000,5009)for p in native.crop(serial).getdata()if p[3]}
    for slot,(cell,code)in enumerate(wing_cells.items()):
        row=next(r for r in pilot['background_context_tuples']if tuple(r['cell'])==cell)
        x,z=cell;index=z*w+x;assert int(v[index])==code==row['native_graphic']and not bits[index>>3]&(1<<(index&7))
        g=native.table[row['graphic']][0];image=native.crop(row['graphic']);assert sha(image.tobytes())==row['rgba_sha256']and image.size==(64,47)
        clean=image.copy();selected=image.copy();underlay=Image.new('RGBA',image.size);delta=0
        nearby=[((xx-x)**2+(zz-z)**2,zz*w+xx,xx,zz,int(v[zz*w+xx]))for zz in range(max(0,z-12),min(h,z+13))for xx in range(max(0,x-12),min(w,x+13))if 5000<=v[zz*w+xx]<=5008]
        _,_,wx,wz,water_code=min(nearby);water_image=native.crop(water_code)
        for yy in range(47):
            for xx in range(64):
                r,green,b,alpha=image.getpixel((xx,yy));is_water=(r,green,b)in water_palette or b>green*1.05 and green>r*1.15
                if alpha and not is_water:
                    clean.putpixel((xx,yy),(r,green,b,0));underlay.putpixel((xx,yy),water_image.getpixel((xx,yy)));delta+=1
                else:
                    selected.putpixel((xx,yy),(r,green,b,0))
                    if alpha:protected+=1
        assert delta and clean.convert('RGB').tobytes()==image.convert('RGB').tobytes()
        dx,dz=x-68,z-82;px=(dx+dz)*32+g['origin'][0]+400;py=(dz-dx)*24+g['origin'][1]+650
        wing_native.alpha_composite(image,(px,py));wing_front.alpha_composite(selected,(px,py));wing_retained.alpha_composite(clean,(px,py))
        clean_slot=58+slot;tx,ty=2+clean_slot%8*68,2+clean_slot//8*51;atlas.paste(clean,(tx,ty))
        water_slot=116+slot;wx0,wy0=2+water_slot%8*68,2+water_slot//8*51;water_atlas.paste(underlay,(wx0,wy0))
        item={**row,'house_cell':[68,82],'placement_index':index,'rect':[tx,ty,64,47],'water_rect':[wx0,wy0,64,47],'removed_alpha_pixels':delta,'derivative_rgba_sha256':sha(clean.tobytes()),'water_reference':{'cell':[wx,wz],'native_graphic':water_code,'rgba_sha256':sha(water_image.tobytes())},'geometry_role':'pilot_roof_wing'}
        records.append(item);wing_rows.append(item)
    box=wing_front.getbbox();assert box is not None
    wing_crop=wing_front.crop(box)
    wing={'source':43500,'source_cell':[68,82],'graphic':1233283,'source_raw_sha256':sha(raw),'source_walk_sha256':sha(bits),'native_canvas_size':list(core.size),'native_canvas_anchor':[400,650],'native_canvas_bounds':list(box),'size':list(wing_crop.size),'origin':[box[0]-400,box[1]-650],'front_rgba_sha256':sha(wing_crop.tobytes()),'outline_edges':outline(wing_crop),'backgrounds':wing_rows,'source_role':'Visible source-local left red roof wing adjoining the main crown. These six BGheaders lie in the same closed pilot lot; other PGcottages are distant. It is not an additional house or route.','inferred':'Lift the source silhouette into an adjoining3Dleaf-roof lobe; its unseen back/join depth is inferred. The six ground-cell coordinates are2Dpaint placements, not a new building footprint.'}
    cell,original,retained,removed=views[0];assert cell==[68,82]
    full_original=wing_native.copy();full_original.alpha_composite(original);full_retained=wing_retained.copy();full_retained.alpha_composite(retained);full_removed=wing_front.copy();full_removed.alpha_composite(removed);views[0]=(cell,full_original,full_retained,full_removed)
    assert len(houses)==2 and len(records)==104 and len({tuple(r['cell'])for r in records})==len(records)
    family={'source':43500,'graphic':1233283,'source_raw_sha256':sha(raw),'source_walk_sha256':sha(bits),'source_contract_sha256':sha(CONTRACT.read_bytes()),'houses':houses,'backgrounds':records,'exact_context_tuple_count':122,'changed_tuple_count':len(records),'pilot_changed_tuple_count':55,'pilot_roof_wing_cells':6,'retained_visible_water_alpha_pixels':protected,'inference':'Only removed structural alpha gets locally sampled native water paint. Pilot six-header roof wing is owned by its adjoining3Droof extension. Original BG geometry remains horizontal; no collision, route, actor or source byte changes.'}
    pools=json.loads((ROOT/'build/Other Files/Asset Toolkit/East Gate Region/Stilt Compounds/Cottage Pool Contracts/source-pools.json').read_text())
    pool=next(r for r in pools['source_lots']if r['house_cell']==[68,82]);assert pool['eligible_for_private_datum_review']and pool['pure_water_cells']==96
    water={'source':43500,'source_size':[w,h],'source_raw_sha256':sha(raw),'source_walk_sha256':sha(bits),'source_bounds':[60,78,17,13],'tuples':pool['tuples'],'pure_water_cells':96,'original_y':-2.1,'candidate_y':.012,'translation':2.112,'scope':'Only96closed pure-water tuples of the bounded red68,82lot; source RGBA/UV/XZ and all gameplay ownership remain intact. The disconnected southern source has no datum or route change.'}
    return {'backgrounds.json':(json.dumps(family,indent=2)+'\n').encode(),'atlas-0.png':png(atlas),'water-atlas-0.png':png(water_atlas),'pool-water.json':(json.dumps(water,indent=2)+'\n').encode(),'roof-wing.json':(json.dumps(wing,indent=2)+'\n').encode(),'1233283-wing-front.png':png(wing_crop),'1233283-wing-native.png':png(wing_native.crop(box))},views


def main():
    parser=argparse.ArgumentParser(description=__doc__);parser.add_argument('--check',action='store_true');args=parser.parse_args();outputs,views=prepare();stale=[]
    for name,value in outputs.items():
        path=OUT/name
        if args.check:
            if not path.exists()or path.read_bytes()!=value:stale.append(name)
        else:path.write_bytes(value)
    if stale:raise SystemExit('Stale red backgrounds: '+','.join(stale))
    if not args.check:
        review=ROOT/'build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Red Source';review.mkdir(parents=True,exist_ok=True)
        for cell,*images in views:
            for label,image in zip(['original','retained','removed'],images):image.save(review/f'{cell[0]}-{cell[1]}-{label}.png')
    print('Verified'if args.check else'Prepared','two exact red compounds and96closed source-water tuples; no runtime enrollment.')


if __name__=='__main__':main()
