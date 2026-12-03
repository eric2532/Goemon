"""Show original mail-pet action poses before choosing labeled gameplay adaptations."""
import json
from pathlib import Path
import sys
from PIL import Image,ImageDraw

ROOT=Path(__file__).resolve().parents[1]
SOURCE=ROOT.parent/'Magic Power'
OUT=ROOT/'build/Other Files/Asset Toolkit/Blue Cross Gate Pets/Mail Pet Action Review'
sys.path.insert(0,str(SOURCE/'tools'))
import cg_assets as cg


def main():
    OUT.mkdir(parents=True,exist_ok=True)
    inventory=json.loads((OUT.parent/'declared-image-confirmed-physical-candidates.json').read_text())
    facts={row['key']:row for row in inventory['confirmed_physical_rows']}
    keys=['puk2:68','puk2:74','puk2:80','puk2:86','puk2:92','puk2:98']
    report=[]
    for key in keys:
        ident,_,clips=cg.actor(key)
        actions=[clip for clip in clips if clip['direction']==4 and clip['frames']]
        decoded={clip['index']:[cg.frame_parts(key,clip['index'],i)for i in range(len(clip['frames']))]for clip in actions}
        left=min(x for frames in decoded.values()for art,x,y in frames)
        top=min(y for frames in decoded.values()for art,x,y in frames)
        right=max(x+art.width for frames in decoded.values()for art,x,y in frames)
        bottom=max(y+art.height for frames in decoded.values()for art,x,y in frames)
        cellw=max(145,right-left+20);cellh=max(95,bottom-top+26)
        sheet=Image.new('RGB',(190+4*cellw,40+len(actions)*cellh),(25,30,37));draw=ImageDraw.Draw(sheet)
        draw.text((8,8),key+' / '+str(ident)+' | original pixels, direction4, source origins shared; no combat mapping',(238,236,225))
        source_rows=[]
        for row,clip in enumerate(actions):
            frames=decoded[clip['index']];positions=[0,len(frames)//3,len(frames)*2//3,len(frames)-1]
            label=cg.ACTIONS[clip['action']]if clip['action']<len(cg.ACTIONS)else 'unknown'
            draw.text((8,40+row*cellh+8),f"ID{clip['action']} inspector:{label}",(225,220,210))
            draw.text((8,40+row*cellh+25),f"{len(frames)}frames / {clip['duration']}ms",(165,185,200))
            for column,index in enumerate(positions):
                art,x,y=frames[index];px=190+column*cellw+10+x-left;py=40+row*cellh+20+y-top
                sheet.paste(art,(px,py),art);draw.text((190+column*cellw+8,42+row*cellh),f'frame{index}',(165,185,200))
            animated=[]
            for index,(art,x,y)in enumerate(frames):
                canvas=Image.new('RGBA',(cellw,cellh),(25,30,37,255));canvas.alpha_composite(art,(10+x-left,20+y-top));animated.append(canvas)
            duration=clip['duration']/len(frames)if clip['duration']>0 else 100
            name=key.replace(':','-')+'-action-'+str(clip['action'])+'.png'
            animated[0].save(OUT/name,save_all=True,append_images=animated[1:],duration=duration,loop=0,disposal=0,blend=0)
            source_rows.append(dict(action=clip['action'],source_inspector_label=label,semantic_status='Inspector label only; actual source drawings are the review evidence, not verified combat semantics.',
                clip=clip['index'],direction=4,frames=len(frames),duration_ms=clip['duration'],source_frames=clip['frames'],preview=name,
                preview_clock='Original uniform source frame clock; zero-duration clips use explicitly provisional100ms/frame for preview only.'if clip['duration']<=0 else 'Original uniform source frame clock.'))
        filename=key.replace(':','-')+'-original-action-sheet.png';sheet.save(OUT/filename)
        report.append(dict(key=key,id=ident,name=facts[key]['label'],pet_number=facts[key]['pet_number'],sheet=filename,actions=source_rows))
    (OUT/'source-action-review.json').write_text(json.dumps(dict(scope='Original source art and original shared pixel origins, without resizing. APNG previews show complete source direction4 clips; contact sheets sample four original frames. Action labels come from the source inspector and are not a verified client action enum. No Goemon combat adaptation is selected by this tool.',pets=report),ensure_ascii=False,indent=2)+'\n')
    print('Prepared',len(report),'original mail-family sheets and',sum(len(row['actions'])for row in report),'complete action APNGs')


if __name__=='__main__':main()
