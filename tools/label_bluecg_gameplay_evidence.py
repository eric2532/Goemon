"""Place unchanged actual screenshots beside explicit source-gap/provisional legends."""
import hashlib
import json
from pathlib import Path
import textwrap
from PIL import Image,ImageDraw,ImageFont

ROOT=Path(__file__).resolve().parents[1]
BASE=ROOT/'build/Other Files/Asset Toolkit/Blue Cross Gate Pets'
OUT=BASE/'Gameplay/Review Legends'
FONT=Path('/System/Library/Fonts/Supplemental/Arial.ttf')
BOLD=Path('/System/Library/Fonts/Supplemental/Arial Bold.ttf')


def make_sheet(filename,title,description,rows,source_pattern='Gameplay/{mode}-{stem}.png',destination_folder=OUT):
 width=2560;header=220;caption=125;shotw=1280;shoth=800
 image=Image.new('RGBA',(width,header+len(rows)*(caption+shoth)),(26,31,38,255));draw=ImageDraw.Draw(image)
 large=ImageFont.truetype(str(BOLD),36);small=ImageFont.truetype(str(FONT),26);medium=ImageFont.truetype(str(BOLD),28)
 draw.text((24,18),title,font=large,fill=(255,230,170))
 for index,line in enumerate(textwrap.wrap(description,160)):draw.text((24,70+index*31),line,font=small,fill=(225,230,235))
 draw.text((24,header-40),'EXPLORE',font=medium,fill=(125,220,245));draw.text((1304,header-40),'EAST GATE SURVIVAL',font=medium,fill=(125,220,245))
 evidence=[]
 for row_index,(stem,label)in enumerate(rows):
  top=header+row_index*(caption+shoth)
  draw.rectangle((0,top,width,top+caption),fill=(43,48,56))
  for index,line in enumerate(textwrap.wrap(label,155)):draw.text((24,top+12+index*31),line,font=small,fill=(245,237,217))
  for column,mode in enumerate(['explore','survival']):
   path=BASE/source_pattern.format(mode=mode,stem=stem);raw=Image.open(path);assert raw.size==(shotw,shoth)
   box=(column*shotw,top+caption,column*shotw+shotw,top+caption+shoth)
   image.paste(raw,(box[0],box[1]))
   assert image.crop(box).convert(raw.mode).tobytes()==raw.tobytes(),'Raw screenshot pixels changed'
   evidence.append(dict(path=str(path.relative_to(BASE)),sha256=hashlib.sha256(path.read_bytes()).hexdigest(),box=list(box),original_pixels_unchanged=True))
 destination_folder.mkdir(parents=True,exist_ok=True)
 destination=destination_folder/filename;image.save(destination)
 return dict(path=str(destination.relative_to(BASE)),sha256=hashlib.sha256(destination.read_bytes()).hexdigest(),raw_screenshots=evidence)


def main():
 OUT.mkdir(parents=True,exist_ok=True)
 rows=[
  ('labeled-defeat-picture-fallback-ex-971-dir1','PICTURE FALLBACK | ex:971 defeat, direction 1, slot 0: damaged original graphic 392107 displays original slot 1. Remaining defeat motion and authored timing are preserved.'),
  ('labeled-attack-picture-fallback-puk3-618','PICTURE FALLBACK | puk3:618 attack slots 12-13 in each of 8 directions hold intact original slot 11:16 substitutions total. Original timing/cues remain. Source sound 265 sample is unavailable.'),
  ('labeled-mail-goemon-attack-puk2-68','GOEMON ADAPTATION | Mail chicken puk2:68 attack reuses original idle artwork. There is no original battle attack/impact marker; contact timing is adapted.'),
  ('labeled-mail-goemon-cast-puk2-68','GOEMON ADAPTATION | Mail chicken cast uses the shared Goemon skill pipeline and an idle-art fallback. Original noncombat source has no battle cast action 6.'),
  ('labeled-mail-goemon-hurt-puk2-68','GOEMON ADAPTATION | Mail chicken hit reaction reuses original idle artwork with Goemon reaction/flash behavior. Source battle hurt action 8 is absent.'),
  ('labeled-mail-goemon-defeat-puk2-68','GOEMON ADAPTATION | Mail chicken defeat reuses original idle artwork and Goemon corpse cleanup (adapted 1.5 s). Source battle defeat action 10 is absent; this is not original defeat art.'),
 ]
 sheets=[make_sheet('source-gaps-and-mail-adaptations.png','Recovered source gaps and explicitly adapted noncombat pets',
  'Actual native gameplay screenshots are pasted unchanged at original resolution. The72 mail forms originally have idle/walk/emotes, not battle states 3/5/6/8/9/10. All their battle pose/clock mapping is Goemon adaptation. World sizes remain PROVISIONAL.',rows)]
 sheets.append(make_sheet('provisional-small-medium-large.png','Current gameplay size review: every pictured size is PROVISIONAL',
  'Actual normal-camera screenshots, unchanged at original resolution. These show current Cross Gate presentation and mode consistency; they do not establish original BlueCG world size. Sprite bounds, long poses and effects are not scale proof.',[
   ('idle-original-2896','SMALL | Original green slime original:2896 beside Kaz. Original pixels/idle animation recovered; original world scale remains unverified.'),
   ('idle-ex-760','MEDIUM | Original turtle ex:760 beside Kaz. Body scale is shared across gameplay modes; source effects/weapon extremities do not establish anatomical height.'),
   ('idle-ex-800','LARGE | Original Hydra ex:800 beside Kaz. This large current fit is provisional; screen clipping/overlap is visible and must not be mistaken for original-world scale proof.'),
  ]))
 (OUT/'legend-provenance.json').write_text(json.dumps(dict(scope='Labeled review canvases only. Every embedded raw screenshot region was byte-compared against its unchanged source image. No new game art, animation, stats or runtime behavior authored.',catalog_count=2532,original_world_scale_verified=False,sheets=sheets),ensure_ascii=False,indent=2)+'\n')
 print(json.dumps([dict(path=s['path'],raw_images=len(s['raw_screenshots']))for s in sheets]))

if __name__=='__main__':main()
