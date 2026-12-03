"""Review new-only mail geometry and reuse the existing same-shape Gyarados fit."""
import hashlib
import json
from pathlib import Path
import re
import sys
from PIL import Image, ImageDraw

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'build/Other Files/Asset Toolkit/Blue Cross Gate Pets'
sys.path.insert(0,str(ROOT.parent/'Magic Power/tools'))
import cg_assets as cg

# Manually reviewed anatomical idle envelopes: feather/horn/ear tips and shadows
# are not contact anatomy. Ground placement is a provisional Goemon offset.
FITS={
 'puk2:68':dict(half_width=18,top=-27,bottom=4,ground_shift=-6,basis='Round chicken body excludes the tall comb; place the observed feet on the Goemon plane.'),
 'puk2:74':dict(half_width=17,top=-40,bottom=-8,ground_shift=-6,basis='Round octopus body; preserve detached-body/shadow gap and place source shadow lower edge on the Goemon plane.'),
 'puk2:80':dict(half_width=18,top=-30,bottom=5,ground_shift=-5,basis='Head, wool and anatomical feet; source mouth/gesture extrema are not a taller body.'),
 'puk2:86':dict(half_width=18,top=-29,bottom=4,ground_shift=-3,basis='Round unicorn head/body, without treating the gold horn as additional height; preserve the small original body/shadow gap.'),
 'puk2:92':dict(half_width=20,top=-30,bottom=8,ground_shift=-2,basis='Main slime mass, excluding widest hand/gesture extremes; align median resting body bottom.'),
 'puk2:98':dict(half_width=16.5,top=-20,bottom=6,ground_shift=-4,basis='Main rolling body excludes ear tips; place the stable resting body bottom on the Goemon plane.'),
}

def compare_gyarados_shape():
 keys=['ex:1738','ch1:456']
 actors=[cg.actor(key) for key in keys]
 clips=[{(row['action'],row['direction']):row for row in actor[2]} for actor in actors]
 assert clips[0].keys()==clips[1].keys()
 digests=[hashlib.sha256(),hashlib.sha256()]
 checked=0
 for action_direction,first in clips[0].items():
  second=clips[1][action_direction]
  assert first['duration']==second['duration'] and len(first['frames'])==len(second['frames'])
  for digest in digests:digest.update(repr((action_direction,first['duration'],len(first['frames']))).encode())
  for frame in range(len(first['frames'])):
   shapes=[]
   for key,clip,digest in zip(keys,[first,second],digests):
    image,x,y=cg.frame_parts(key,clip['index'],frame)
    alpha=image.getchannel('A');box=alpha.getbbox();assert box
    cropped=alpha.crop(box);shape=(cropped.size,(x+box[0],y+box[1]),cropped.tobytes())
    shapes.append(shape);digest.update(repr(shape[:2]).encode());digest.update(shape[2])
   assert shapes[0]==shapes[1],(action_direction,frame)
   checked+=1
 assert checked==800 and digests[0].digest()==digests[1].digest()
 proof=dict(keys=keys,ids=[actor[0] for actor in actors],matches=checked,clips=len(clips[0]),
  differences=[],origin_deltas=[[0,0]],complete_alpha_origin_clock_match=True,
  alpha_origin_clock_sha256=digests[0].hexdigest(),source_world_scale_verified=False,
  limit='All original alpha pixels, XY and clocks match. Visible original colors are intentionally distinct and this does not establish original world size.')
 (OUT/'Mail Pet Action Review/red-gyarados-existing-blue-alpha-proof.json').write_text(json.dumps(proof,ensure_ascii=False,indent=2)+'\n')

def main():
 compare_gyarados_shape()
 source=OUT/'declared-image-physical-source-preflight.json'
 pre=json.loads(source.read_text());forms={r['key']:r for r in pre['forms']}
 proportions=ROOT/'scripts/character_proportions.gd'
 height=float(re.search(r'const GOEMON_HEIGHT=([0-9.]+)',proportions.read_text())[1])
 reference=float(re.search(r'const KAZ_BODY_PIXELS=([0-9.]+)',proportions.read_text())[1])
 unit=1.4*height/78
 factor=78/(1.4*reference)
 rows=[];canvas=Image.new('RGB',(1190,70+len(FITS)*232),(27,32,39));draw=ImageDraw.Draw(canvas)
 draw.text((12,10),'PROVISIONAL Goemon anatomy/feet review | original source pixels at3x; NOT original BlueCG world-scale proof',(240,230,210))
 draw.text((12,30),'Cyan: source origin y0. Yellow: proposed gameplay plane. Green: anatomical envelope. All source bytes/origins retained.',(190,205,215))
 for row_index,(key,fit)in enumerate(FITS.items()):
  group=next(g for g in pre['identical_alpha_origin_motion_groups']if key in g)
  top=70+row_index*232
  draw.text((12,top),key+' '+forms[key]['label']+' |12distinct color forms, same alpha/XY/clock geometry',(235,230,215))
  draw.text((12,top+18),f"ground offset {fit['ground_shift']}px; anatomy x+/-{fit['half_width']}, y[{fit['top']},{fit['bottom']}] | {fit['basis']}",(160,185,200))
  source_plane=10+fit['ground_shift']
  for col,s in enumerate(forms[key]['idle_body_samples']):
   clip=next(c for c in cg.actor(key)[2]if c['action']==0 and c['direction']==s['direction'])
   image,x,y=cg.frame_parts(key,clip['index'],s['frame'])
   scale=3;ox=72+col*128;oy=top+194
   canvas.paste(image.resize((image.width*scale,image.height*scale),Image.Resampling.NEAREST),(round(ox+x*scale),round(oy+y*scale)),image.resize((image.width*scale,image.height*scale),Image.Resampling.NEAREST))
   draw.line((ox-55,oy,ox+55,oy),fill=(70,180,255));py=oy+source_plane*scale
   draw.line((ox-55,py,ox+55,py),fill=(255,215,40))
   draw.rectangle((ox-fit['half_width']*scale,oy+fit['top']*scale,ox+fit['half_width']*scale,oy+fit['bottom']*scale),outline=(90,255,135),width=1)
   draw.text((ox-50,top+43),f"d{s['direction']} f{s['frame']}",(170,190,210))
  body=[-fit['half_width']*unit,(10-fit['bottom']+fit['ground_shift'])*unit,-fit['half_width']*.75*unit,
    fit['half_width']*unit,(10-fit['top']+fit['ground_shift'])*unit,fit['half_width']*.75*unit]
  for member in group:
   rows.append(dict(key=member,id=forms[member]['id'],name=forms[member]['label'],geometry_family=key,
     alpha_origin_clock_sha256=forms[member]['full_alpha_origins_motion_sha256'],world_scale=factor,visual_scale=1.0,
     ground_shift=fit['ground_shift'],body=body,anatomical_source_pixels=fit,scale_status='provisional',
     scale_basis='Common existing Kaz83px player calibration; retains relative source pixels across only these72 new forms. No original-world scale evidence.',
     body_basis=fit['basis']+' Body depth is the existing provisional0.75width ratio; nine idle samples across3directions reviewed.',
     original_combat_actions_missing=[3,5,6,8,9,10],native_range_factor=1.0,original_world_scale_verified=False))
 canvas.save(OUT/'Mail Pet Action Review/provisional-anatomy-and-feet.png')
 blue=json.loads((ROOT/'assets/characters/crossgate/guard_pets/motions.json').read_text())['variants']
 blue=next(r for r in blue if r['key']=='ch1:456')
 red=dict(key='ex:1738',id=forms['ex:1738']['id'],name=forms['ex:1738']['label'],body=blue['body'],ground_shift=blue['ground_shift'],visual_scale=blue['visual_scale'],world_scale=1.0,
   scale_status='provisional',original_world_scale_verified=False,native_range_factor=1.0,
   basis='All800 original frames/64clips match existing ch1:456 alpha, original XY and clock. Reuse its existing current-game base fit for this distinct-color art, preserve detached source hover; not original-world scale proof.',
   exact_existing_shape_proof='Mail Pet Action Review/red-gyarados-existing-blue-alpha-proof.json',enemy_counterpart=None)
 report=dict(scope='New-only provisional fits; all old2412 rows unchanged. One world value per distinct art form; pet-number metadata aliases inherit. Full source alpha/XY/clock group proof allows geometric fit reuse, not collapsing the72 distinct visible-RGBA identities.',
  source_sha256=hashlib.sha256(source.read_bytes()).hexdigest(),world_pixel_unit_at_factor1=unit,common_mail_world_scale=factor,
  proportions_sha256=hashlib.sha256(proportions.read_bytes()).hexdigest(),
  existing_blue_manifest_sha256=hashlib.sha256((ROOT/'assets/characters/crossgate/guard_pets/motions.json').read_bytes()).hexdigest(),
  mail_forms=rows,red_gyarados=red,review_image='Mail Pet Action Review/provisional-anatomy-and-feet.png',production_published=False)
 (OUT/'declared-image-provisional-body-fits.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n')
 print('Prepared',len(rows),'new mail forms plus red Gyarados; source-only review, no runtime publication.')

if __name__=='__main__':main()
