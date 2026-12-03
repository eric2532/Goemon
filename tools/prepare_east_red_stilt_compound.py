"""CPU-only 1233283 native-kind prototype; no enrollment or background suppression."""
import argparse
import hashlib
import io
import json
import math
from pathlib import Path
from PIL import Image,ImageDraw
from review_east_backgrounds import ROOT, Native

OUT=ROOT/'assets/maps/falan/east_region/red_stilt_study'
CONTRACT=ROOT/'build/Other Files/Asset Toolkit/East Gate Region/Stilt Compounds/source-contracts.json'

def sha(value):return hashlib.sha256(value).hexdigest()
def png(image):
    stream=io.BytesIO();image.save(stream,format='PNG',optimize=True);return stream.getvalue()
def floor_point(point):
    u,v=point[0]-400,point[1]-650;return [u*3/64-v/16,u*3/64+v/16]
def native_point(point):return [400+(point[0]+point[1])*32/3,650+(point[1]-point[0])*8]

def products():
    proof=json.loads(CONTRACT.read_text());source=next(f for f in proof['forms']if f['graphic']==1233283 and f['source_cell']==[68,82]);shared={tuple(r)for r in proof['repeated_drawing_proofs']['1233283']['shared_relative_bg_tuples']};native=Native();core=Image.new('RGBA',(900,1000));records=[]
    for row in source['background_context_tuples']:
        x,z=row['cell'];key=(x-68,z-82,row['native_graphic'])
        if key not in shared:continue
        graphic=native.table[row['graphic']][0];image=native.crop(row['graphic']);assert sha(image.tobytes())==row['rgba_sha256'];records.append(row)
        core.alpha_composite(image,((x+z-150)*32+graphic['origin'][0]+400,(z-x-14)*24+graphic['origin'][1]+650))
    assert len(records)==58
    foreground=native.table[1233283][0];core.alpha_composite(native.crop(1233283),(400+foreground['origin'][0],650+foreground['origin'][1]))
    # Only the three connected water patches are removed. Small blue lantern
    # and window details belong to the cottage and retain their original alpha.
    clean=core.copy();removed=0;water=set()
    candidates={(x,y)for y in range(core.height)for x in range(core.width)if (lambda p:p[3]and p[2]>p[1]*1.05 and p[1]>p[0]*1.15)(core.getpixel((x,y)))}
    while candidates:
        seed=candidates.pop();todo=[seed];component={seed}
        while todo:
            x,y=todo.pop()
            for point in [(x-1,y),(x+1,y),(x,y-1),(x,y+1)]:
                if point in candidates:candidates.remove(point);component.add(point);todo.append(point)
        if len(component)>=1000:water.update(component)
    assert len(water)==33320
    water_mask=Image.new('L',core.size)
    for point in water:water_mask.putpixel(point,255)
    ImageDraw.floodfill(water_mask,(0,0),128)
    water.update((x,y)for y in range(core.height)for x in range(core.width)if water_mask.getpixel((x,y))==0)
    assert len(water)==35674
    for x,y in water:
        r,g,b,a=core.getpixel((x,y));clean.putpixel((x,y),(r,g,b,0));removed+=1
    box=clean.getbbox();assert box is not None;master=core.crop(box);front=clean.crop(box);assert master.convert('RGB').tobytes()==front.convert('RGB').tobytes()
    # Only these two feet are unobscured. The right stair hides the third one.
    feet=[[444,812],[354,753]];gold=json.loads((ROOT/'assets/maps/falan/east_region/stilt_compounds/data.json').read_text())['graphics']['1233284']
    old_center=gold['fitted_foot_ring_center_xz'];old_foot=floor_point([489,810]);radius=math.dist(old_center,old_foot)
    a,b=map(floor_point,feet);mid=[(a[i]+b[i])/2 for i in range(2)];distance=math.dist(a,b);assert distance<radius*2
    direction=[(b[i]-a[i])/distance for i in range(2)];height=math.sqrt(radius*radius-distance*distance/4);normal=[-direction[1],direction[0]]
    candidates=[[mid[i]+sign*normal[i]*height for i in range(2)]for sign in [-1,1]];center=min(candidates,key=lambda value:math.dist(value,old_center));pixel_center=native_point(center)
    hidden=[native_point([2*center[i]-foot[i]for i in range(2)])for foot in [a,b]]
    shifted=lambda p:[p[0]-box[0],p[1]-box[1]]
    outline=[[451,399],[462,399],[469,408],[479,417],[491,422],[503,422],[511,431],[518,444],[524,455],[511,459],[504,452],[498,455],[492,471],[482,478],[474,474],[468,466],[453,467],[441,465],[437,451],[425,448],[417,443],[419,436],[432,427],[438,422],[440,409],[445,403]]
    row={'serial':1233283,'source':43500,'source_cell':[68,82],'size':list(master.size),'origin':[box[0]-400,box[1]-650],'native_composite_crop':list(box),'source_foreground_rgba_sha256':source['foreground_rgba_sha256'],'shared_relative_bg_tuples':proof['repeated_drawing_proofs']['1233283']['shared_relative_bg_tuples'],'observed_visible_piling_bases_native':feet,'pilings':[shifted(p)for p in feet],'hidden_pilings':[shifted(p)for p in hidden],'fitted_foot_ring_center_xz':center,'ring_radius_reused_from_gold':radius,'floor_center_pixel':shifted(pixel_center),'floor_level_pixels':75,'body':{'base':shifted([pixel_center[0],pixel_center[1]-75]),'level_pixels':75,'height_pixels':71,'diameter':224,'material':'timber','window':'tree_window','profile':[[0,.98],[.08,1],[.92,1],[1,.98]]},'roof':{'base':shifted([pixel_center[0],pixel_center[1]-146]),'level_pixels':146,'height_pixels':112,'diameter':260,'material':'leaf_roof_red','profile':[[0,1],[.08,1.02],[.27,.95],[.5,.77],[.75,.49],[.9,.24],[1,.08]]},'stairs':{'near':[shifted([559,792]),shifted([597,765])],'far':[shifted([522,725]),shifted([560,700])],'height_pixels':75,'steps':5,'fit_status':'Private provisional source-aligned draft; native marker and rendered review still required'},'finial_outline':[shifted(p)for p in outline],'roof_surface_pitch':[8.5*72/128,5.76*72/128],'petal_source_crop_native':[422,548,494,620],'helmet_source_crop_native':[449,420,485,452],'front_rgba_sha256':sha(front.tobytes()),'water_alpha_removed':removed}
    houses=[{'cell':f['source_cell'],'foreground_rgba_sha256':f['foreground_rgba_sha256'],'borders_existing_town_component':f['borders_existing_town_component']}for f in proof['forms']if f['graphic']==1233283]
    surfaces=Image.open(ROOT/'assets/maps/falan/east_region/landmarks/surfaces.png').convert('RGBA');surfaces.paste(core.crop((422,548,494,620)).resize((128,128),Image.Resampling.BICUBIC),(256,896));surfaces.paste(core.crop((449,420,485,452)).resize((128,128),Image.Resampling.BICUBIC),(128,896))
    row['roof_wing']={'base':[65.5,76],'level_pixels':146,'height_pixels':76,'diameter':131,'material':'leaf_roof_red','profile':[[0,.9],[.1,1],[.32,.91],[.58,.7],[.82,.4],[1,.045]],'top':[66,0],'fit_status':'Native131x119wing at269,482..400,601 lifted to the existing roof base; hidden joining volume is inferred, not a new house.'}
    data={'status':'PRIVATE complete compound. Main volume accepted in actual43500; adjoining roof wing/rear paint update awaits actual review. No runtime enrollment.','source_contract_sha256':sha(CONTRACT.read_bytes()),'source_raw_sha256':proof['source_raw_sha256'],'source_walk_sha256':proof['source_walk_sha256'],'graphics':{'1233283':row},'houses':houses,'reuse':['Existing East round body/closed roof profiles, turned timber, open treads/rails and finial contour extrusion','The58sharedBGcore omits six pilot-local headers now identified as the adjoining source roof wing; the exact wing owner is separately prepared.','One cached candidate per1233283drawing, shared by original placements only after source context validation'],'inferred':['Only two piling bases are source-visible; the gold-family foot-ring radius selects a new source-specific centre and two unseen supports. This is reconstruction, not an exact whole-gold-body match.','75pixel loft,71pixel body,112pixel curved roof and260pixel roof diameter retain the accepted main volume. The added wing uses native bounds, with hidden roof join inferred.','The right-facing five-tread stair retains its source-aligned draft; normal43570door entry/return passed on the accepted main volume.','Hanging hooks/lantern depth, rear paint joins and helmet depth remain inferred; do not claim the whole cottage perfect.','No rectangular BGfamily removal, source map/PGchange, Native/collision/route/NPCchange or southern path is authorized.']}
    # A quiet native green patch paints the unseen helmet once, rather than tiling its face.
    helmet_back=core.crop((445,444,455,454)).resize((64,64),Image.Resampling.BICUBIC)
    assert min(pixel[3]for pixel in helmet_back.getdata())==255
    row['helmet_back_source_crop_native']=[445,444,455,454]
    row['helmet_back_inference']='One quiet native green patch across the closed helmet reverse/edge; readable front retains original paint. The unseen reverse design is inferred.'
    return {'data.json':(json.dumps(data,indent=2)+'\n').encode(),'1233283-native.png':png(master),'1233283-front.png':png(front),'1233283-surfaces.png':png(surfaces),'1233283-kind-core.png':png(core),'1233283-helmet-back.png':png(helmet_back)}

def main():
    parser=argparse.ArgumentParser(description=__doc__);parser.add_argument('--check',action='store_true');args=parser.parse_args();stale=[]
    for name,value in products().items():
        path=OUT/name
        if args.check:
            if not path.exists()or path.read_bytes()!=value:stale.append(name)
        else:OUT.mkdir(exist_ok=True);path.write_bytes(value)
    if stale:raise SystemExit('Stale red study: '+','.join(stale))
    print('Verified'if args.check else'Prepared','private383native-kind prototype; no enrollment or BGsuppression.')
if __name__=='__main__':main()
