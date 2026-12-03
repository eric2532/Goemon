"""Prove scale/idle-render inputs unchanged across a separate cast-marker repair."""
import argparse
import hashlib
import json
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'build/Other Files/Asset Toolkit/Blue Cross Gate Pets'
BEFORE=OUT/'scale-inputs-before-cast-release-fix.json'
META=ROOT/'assets/characters/crossgate/guard_pets/motions.json'


def sha(path):return hashlib.sha256(path.read_bytes()).hexdigest()
def digest(value):return hashlib.sha256(json.dumps(value,sort_keys=True,separators=(',',':')).encode()).hexdigest()
def shape(row):return {key:row.get(key)for key in ['id','key','base_form','motion_key','body','visual_scale','ground_shift','xl','run_action','effect','attack_directions']}
def snapshot():
 data=json.loads(META.read_text());catalog=json.loads((ROOT/'assets/characters/crossgate/companions/catalog.json').read_text())
 files=['scripts/forest/crowd/pet_dimensions.gd','scripts/forest/crowd/hound_sprites.gd','assets/materials/hound_sprite.gdshaderinc','scripts/forest/crowd/army_renderer.gd','scripts/forest/forest_enemy_roles.gd','scripts/forest/pet_catalog.gd','scripts/forest/pet_skill_model.gd','assets/characters/crossgate/guard_pets/frames.bin','assets/characters/crossgate/guard_pets/palette.png','assets/characters/crossgate/pet_world_scales.json']
 proof=json.loads((OUT/'canonical-enemy-source-proof.json').read_text())
 banks=sorted({name.split(':')[0]for name in proof['forms']})
 for bank in banks:files.extend('assets/characters/crossgate/'+bank+'/'+name for name in ['motions.json','frames.bin','palette.png'])
 candidate=json.loads((OUT/'canonical-enemy-candidate.json').read_text());candidate.pop('canonical_source_proof_sha256',None)
 properties={}
 for key in ['actions','atlas_paths','pages','table_width','clip_count','frame_count','skin_pages','palette_rows','guard_clip_offset','cast_clip_offset','snow_guards','timelines','timeline_stride','sounds']:
  properties[key]=digest(data.get(key))
 properties['variant_scale_normal_combat_fields']=digest([shape(row)for row in data['variants']])
 properties['variant_noncast_source_clip_metadata']=digest([[clip for clip in row.get('clips',[])if int(clip['action'])!=6]for row in data['variants']])
 properties['supplementary_noncast_source_clip_metadata']=digest({key:[clip for clip in rows if int(clip['action'])!=6]for key,rows in data.get('supplementary_clips',{}).items()})
 properties['companion_catalog_body_visual_fields']=digest([shape(row)for row in catalog['profiles']])
 properties['canonical_candidate_scale_properties']=digest(candidate)
 return dict(catalog_count=len(data['variants']),motions_sha256=sha(META),files_sha256={name:sha(ROOT/name)for name in files},property_sha256=properties,
  scope='Consumed scale/native-body/normal-combat/idle-render source properties. Cast release event clocks/provenance and source-gap prose are intentionally outside this equality proof and require their own original-source revalidation. No preservation baseline is rewritten.')

def main():
 parser=argparse.ArgumentParser(description=__doc__);parser.add_argument('--verify',action='store_true');parser.add_argument('--source-change-proof');args=parser.parse_args()
 current=snapshot()
 if args.verify:
  before=json.loads(BEFORE.read_text());failures=[]
  for category in ['catalog_count','files_sha256','property_sha256']:
   if before[category]!=current[category]:failures.append(category)
  source_proof=Path(args.source_change_proof)if args.source_change_proof else None
  assert source_proof is not None and source_proof.is_file(),'Name the independently revalidated original cast-change receipt.'
  report=dict(failures=failures,before_snapshot_sha256=sha(BEFORE),source_change_proof=str(source_proof.relative_to(ROOT)if source_proof.is_absolute()else source_proof),source_change_proof_sha256=sha(source_proof),original_motions_sha256=before['motions_sha256'],current_motions_sha256=current['motions_sha256'],scale_and_idle_render_inputs_identical=not failures,original_run_receipts_retained=True,current=current)
  (OUT/'scale-input-equality-after-cast-release-fix.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n')
  assert not failures,failures
 else:
  assert not BEFORE.exists(),'Keep the original pre-correction snapshot; do not silently rebase it.'
  BEFORE.write_text(json.dumps(current,ensure_ascii=False,indent=2)+'\n')
 print(json.dumps(dict(catalog_count=current['catalog_count'],verify=args.verify,motions_sha256=current['motions_sha256'])))

if __name__=='__main__':main()
