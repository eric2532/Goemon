"""Check every recovered Elf frame against unchanged original client pixels/origins."""
from pathlib import Path
import hashlib,json,struct,sys
from PIL import Image
ROOT=Path(__file__).resolve().parents[1];SOURCE=ROOT.parent/'Magic Power'
sys.path.insert(0,str(SOURCE/'tools'))
import cg_assets as cg
from crossgate_pet_source_streams import apply_source_stream_extensions
from crossgate_pet_action_fallbacks import effective_clips
OUT=ROOT/'build/Other Files/Asset Toolkit/Blue Cross Gate Pets/Category Review'

def main():
 apply_source_stream_extensions(cg)
 config=json.loads((ROOT/'tools/crossgate_pet_families.json').read_text())
 frames=0;clips_checked=0;adapted=0
 for family in config['families']:
  if not family['folder'].startswith('bluecg_elf_recovery_'):continue
  folder=ROOT/'assets/characters/crossgate/companions'/family['folder'];data=json.loads((folder/'motions.json').read_text())
  rows=list(struct.iter_unpack('<4f',(folder/'frames.bin').read_bytes()))
  pages=[Image.open(folder/f'atlas-{i}.png').convert('L')for i in range(data['pages'])];palette=Image.open(folder/'palette.png').convert('RGBA')
  for skin,v in enumerate(data['variants']):
   for pack,corrections in v.get('graphic_dimensions',{}).items():cg.graphic_dimensions().setdefault(pack,{}).update(corrections)
   cg.graphic_data.cache_clear()
   source_key=v.get('motion_key',v.get('source_key',v['key']));ident,_,source=cg.actor(source_key);assert ident==v['id']
   source=effective_clips(source,v.get('action_fallbacks',{}),v.get('idle_direction_fallbacks'))
   for ai,action in enumerate(data['actions']):
    for direction in range(8):
     row=rows[(skin*len(data['actions'])+ai)*8+direction];clip=source.get((action,direction))
     if not row[1]:assert clip is None or not clip['frames'];continue
     assert len(clip['frames'])==row[1]and abs(clip['duration']/1000-row[2])<1e-5,(v['key'],action,direction)
     clips_checked+=1
     for f in range(int(row[1])):
      expected,x,y=cg.frame_parts(source_key,clip['index'],f);bounds=expected.getbbox()
      if bounds:x+=bounds[0];y+=bounds[1];expected=expected.crop(bounds)
      else:expected=Image.new('RGBA',(1,1))
      rect,place=rows[data['clip_count']+(int(row[0])+f)*2:data['clip_count']+(int(row[0])+f)*2+2]
      l,t,w,h=map(int,rect);ox,oy,page,colour=map(int,place)
      indices=pages[page].crop((l,t,l+w,t+h));actual=Image.frombytes('P',indices.size,indices.tobytes());actual.putpalette(palette.crop((0,colour,256,colour+1)).tobytes(),'RGBA');actual=actual.convert('RGBA')
      normalized=Image.new('RGBA',expected.size);normalized.paste(expected,(0,0),expected.getchannel('A'))
      assert actual.size==normalized.size and actual.tobytes()==normalized.tobytes(),(v['key'],action,direction,f,'pixels')
      assert (ox,oy)==(x,y-(10 if v['xl']else 0)-v.get('ground_shift',0)),(v['key'],action,direction,f,'origin')
      frames+=1;adapted+=bool(clip.get('fallback_provenance'))
  for page in pages:page.close()
 bank=json.loads((ROOT/'assets/characters/crossgate/guard_pets/motions.json').read_text());keys=[v['key']for v in bank['variants']];assert len(keys)==len(set(keys))==2560
 missing=[p for p in bank['atlas_paths']if not (ROOT/p.removeprefix('res://')).is_file()];assert not missing
 rows=list(struct.iter_unpack('<4f',(ROOT/'assets/characters/crossgate/guard_pets/frames.bin').read_bytes()))
 assert bank['clip_count']==len(keys)*64 and all(row[1]>0 for row in rows[:bank['clip_count']])
 result=dict(forms=2560,new_physical_forms=25,all_new_frame_records=frames,all_new_nonempty_directional_clips=clips_checked,explicit_idle_facing_reuse_frames=adapted,duplicate_selection_keys=[],missing_atlas_paths=[],missing_runtime_core_action_rows=0,original_client_pixels_and_origins_preserved=True,source_world_scale_verified=False)
 (OUT/'elf-all-frame-verification.json').write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result))
if __name__=='__main__':main()
