"""Review only named Mini/adult wolf original idle anatomy before gameplay fitting."""
import json
import hashlib
from pathlib import Path
import sys
from PIL import Image,ImageChops,ImageDraw

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'build/Other Files/Asset Toolkit/Blue Cross Gate Pets/Human Scale Review'
sys.path.insert(0,str(ROOT.parent/'Magic Power/tools'))
import cg_assets as cg
FITS={'puk2:386':(30,-26,15,5),'v3:431':(45,-55,12,2),'puk2:393':(45,-55,12,2)}


def main():
 keys=['puk2:386','v3:431','puk2:393'];scale=2
 canvas=Image.new('RGB',(1200,90+len(keys)*630),(180,180,180));draw=ImageDraw.Draw(canvas)
 draw.text((15,10),'Original named wolf source family: common2x pixel zoom, original XY; provisional anatomy/feet evidence only.',fill=(0,0,0))
 draw.text((15,30),'Cyan source y0 / yellow proposed world plane / green provisional anatomy. No redraw, stretch or source-world size claim.',fill=(0,0,0))
 results=[]
 for row,key in enumerate(keys):
  ident,_,clips=cg.actor(key);samples=[];top=90+row*630
  draw.text((15,top-30),key+' / '+str(ident),fill=(0,0,0))
  for dr,direction in enumerate([3,4,5]):
   clip=next(c for c in clips if c['action']==0 and c['direction']==direction)
   for column,index in enumerate([0,len(clip['frames'])//2,len(clip['frames'])-1]):
    art,x,y=cg.frame_parts(key,clip['index'],index);box=art.getbbox()
    rr,gg,bb,alpha=art.split();bright=ImageChops.lighter(ImageChops.lighter(rr,gg),bb).point(lambda value:255 if value>=48 else 0)
    bright=ImageChops.multiply(bright,alpha);body=bright.getbbox();assert body and box
    samples.append(dict(direction=direction,frame=index,source_origin=[x,y],alpha_bounds=[box[0]+x,box[1]+y,box[2]+x,box[3]+y],bright_bounds=[body[0]+x,body[1]+y,body[2]+x,body[3]+y]))
    ox=200+column*400;oy=top+140+dr*200;im=art.resize((art.width*scale,art.height*scale),Image.Resampling.NEAREST)
    canvas.paste(im,(ox+x*scale,oy+y*scale),im)
    half,bodytop,feet,shift=FITS[key]
    draw.line((ox-180,oy,ox+180,oy),fill=(20,160,240));draw.line((ox-180,oy+(10+shift)*scale,ox+180,oy+(10+shift)*scale),fill=(255,205,10))
    draw.rectangle((ox-half*scale,oy+bodytop*scale,ox+half*scale,oy+feet*scale),outline=(15,155,65))
    draw.text((ox-175,oy-125),f'dir{direction} frame{index} XY{x},{y}',fill=(0,0,0))
  results.append(dict(key=key,id=ident,idle_samples=samples,provisional_source_core=FITS[key],original_world_scale_verified=False))
 canvas.save(OUT/'mini-and-adult-wolf-source-idles.png')
 (OUT/'mini-and-adult-wolf-idle-evidence.json').write_text(json.dumps(dict(scope='Original source idle samples, common2x pixel zoom. All raw directional origins retained. Named adults have a separate0/6published-GIF version gap; no replacement or redraw.',tool_sha256=hashlib.sha256(Path(__file__).read_bytes()).hexdigest(),forms=results),ensure_ascii=False,indent=2)+'\n')
 print(json.dumps(results,ensure_ascii=False))

if __name__=='__main__':main()
