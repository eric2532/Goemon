"""Read-only native closed-lot water contracts; no runtime enrollment or source edits."""
from collections import Counter,deque
import hashlib
import json
from PIL import Image
from review_east_backgrounds import ROOT,CATALOG,Native,decode
OUT=ROOT/'build/Other Files/Asset Toolkit/East Gate Region/Stilt Compounds/Cottage Pool Contracts'
PROOF=OUT.parent/'source-contracts.json'
REVIEWED_PG={10403:"flower urn",10404:"flower urn variant",10405:"wood chair",10406:"wood chair variant",10407:"wood bench",10452:"brick planter",10453:"brick planter variant",10465:"trimmed upright hedge",10467:"trimmed hedge corner",10468:"trimmed hedge side",10480:"iron fence upright",10481:"iron fence upright variant",11075:"wood gate door",11076:"wood gate door variant",11103:"signboard",11331:"stone gateway arch",11332:"stone gateway arch side",38504:"native static waterwheel"}
SAFE_PG={0,2,10417,10426,10427,10535,10536,10537,10538,10541,*range(10620,10629),*range(33283,33288),*REVIEWED_PG}
def main():
    source=json.loads(CATALOG.read_text())['maps']['BlueCrossgate/map/0/43500.dat'];w,h,raw,v,bits,aliases=decode(source);n=w*h;native=Native();proof=json.loads(PROOF.read_text());OUT.mkdir(exist_ok=True)
    closed={i for i in range(n)if not bits[i>>3]&(1<<(i&7))};by_cell={};components=[]
    while closed:
        start=closed.pop();todo=deque([start]);found={start}
        while todo:
            i=todo.popleft();x,z=i%w,i//w
            for j in ([i-1]if x else[])+([i+1]if x+1<w else[])+([i-w]if z else[])+([i+w]if z+1<h else[]):
                if j in closed:closed.remove(j);found.add(j);todo.append(j)
        index=len(components);components.append(found);by_cell.update((i,index)for i in found)
    rows=[];selected={}
    for form in proof['forms']:
        hx,hz=form['source_cell'];cell=hz*w+hx;component=components[by_cell[cell]];water=sorted(i for i in component if 5000<=v[i]<=5008);pg=Counter(int(v[n+i])for i in component);unknown=sorted(set(pg)-SAFE_PG);eligible=form['borders_existing_town_component']and len(component)<=500 and not unknown
        xs=[i%w for i in component];zs=[i//w for i in component];bounds=[min(xs),min(zs),max(xs)+1,max(zs)+1]
        records=[{'cell':[i%w,i//w],'native_graphic':int(v[i]),'graphic':aliases.get(int(v[i]),int(v[i])),'original_pg1':int(v[n+i]),'rgba_sha256':native.table[aliases.get(int(v[i]),int(v[i]))][0]['rgba_sha256']}for i in water]
        reasons=[]
        if not form['borders_existing_town_component']:reasons.append('Disconnected southern placement; no route inferred')
        if len(component)>500:reasons.append('Joins the large outer closed region; not a bounded cottage pool')
        if unknown:reasons.append('Unreviewed PGcontext: '+','.join(map(str,unknown)))
        bridge_band=[{'cell':[x,z],'native_pg1':int(v[n+z*w+x])}for z in range(max(0,bounds[1]-4),min(h,bounds[3]+4))for x in range(max(0,bounds[0]-4),min(w,bounds[2]+4))if 12500<=v[n+z*w+x]<12600]
        if bridge_band:eligible=False;reasons.append('Native125xxbridge/deck inside the four-cell guard band')
        row={'graphic':form['graphic'],'house_cell':[hx,hz],'original_closed_component_cells':len(component),'closed_component_bounds_exclusive':bounds,'entire_component_pg1_inventory':{str(k):value for k,value in sorted(pg.items())},'pure_water_cells':len(water),'open_water_cells':0,'bridge_deck_guard_band':bridge_band,'eligible_for_private_datum_review':eligible,'excluded_reasons':reasons,'tuples':records if len(component)<=500 else[]}
        if eligible:
            for item in records:selected[tuple(item['cell'])]=item
        rows.append(row)
        if len(component)>500:continue
        cells=[(x,z)for z in range(max(0,bounds[1]-1),min(h,bounds[3]+1))for x in range(max(0,bounds[0]-1),min(w,bounds[2]+1))];background=[];foreground=[];rects=[]
        for x,z in cells:
            for layer in [0,1]:
                code=int(v[layer*n+z*w+x]);serial=aliases.get(code,code)
                if serial<1000 or serial not in native.table:continue
                g=native.table[serial][0];px=(x+z-hx-hz)*32+g['origin'][0];py=(z-x-hz+hx)*24+g['origin'][1];entry=(px,py,serial,x,z);(background if layer==0 else foreground).append(entry);rects.append((px,py,px+g['rect'][2],py+g['rect'][3]))
        left=min(r[0]for r in rects)-16;top=min(r[1]for r in rects)-16;right=max(r[2]for r in rects)+16;bottom=max(r[3]for r in rects)+16;image=Image.new('RGBA',(right-left,bottom-top))
        for px,py,serial,x,z in background:image.alpha_composite(native.crop(serial),(px-left,py-top))
        bg=Image.new('RGBA',image.size,'#253038');bg.alpha_composite(image);bg.convert('RGB').save(OUT/f'{hx}-{hz}-bg.jpg',quality=95)
        for px,py,serial,x,z in sorted(foreground,key=lambda row:(row[4]*11-row[3]*9,row[3]+row[4])):image.alpha_composite(native.crop(serial),(px-left,py-top))
        bg=Image.new('RGBA',image.size,'#253038');bg.alpha_composite(image);bg.convert('RGB').save(OUT/f'{hx}-{hz}-all.jpg',quality=95)
        row['native_bg_picture']=f'{hx}-{hz}-bg.jpg';row['native_layered_picture']=f'{hx}-{hz}-all.jpg'
    base=json.loads((ROOT/'assets/maps/falan/east_region/stilt_bg_pilot/pilot-water-datum.json').read_text());union={tuple(r['cell']):r for r in base['tuples']};union.update(selected)
    record={'status':'PRIVATE source-cell preparation only; inspect native pictures and actual comparison before any analogous-pool enrollment.','source':43500,'source_raw_sha256':hashlib.sha256(raw).hexdigest(),'source_walk_sha256':hashlib.sha256(bits).hexdigest(),'source_contract_sha256':hashlib.sha256(PROOF.read_bytes()).hexdigest(),'source_lots':rows,'eligible_lot_count':sum(r['eligible_for_private_datum_review']for r in rows),'eligible_unique_water_cells':len(selected),'accepted161_retained':True,'union_with_accepted161_count':len(union),'union_tuples':list(union.values()),'source_context_rule':'Only small original closed-walk components around known source cottages, pure5000..5008BGtuples, and individually identified source PGfences/planters/markers/market props/cottage roofs. Open water and large outside regions are excluded. No125xxor other unreviewed high bridge/deck context is admitted.','other_individually_reviewed_native_pg_props':REVIEWED_PG,'identified_market_props':{'10535':'produce stall','10536':'fruit stand','10537':'small produce stand','10538':'fish/meat stall','10541':'utensil stand'},'limits':['A closed component is used only to bound these already-confirmed native cottage-water lots; blocked cells alone are not treated as water or buildings.','Only native pure-water BGtuples are selected; original sourceRGBA/UV/XZ/collision/Native ownership must remain unchanged.','This dataset is not a runtime hook, visual approval or map-level completion.']}
    (OUT/'source-pools.json').write_text(json.dumps(record,indent=2)+'\n');print('Prepared',record['eligible_lot_count'],'bounded source cottage lots;',len(selected),'native water tuples;',len(union),'with accepted161retained.')
if __name__=='__main__':main()
