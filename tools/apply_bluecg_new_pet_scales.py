"""Publish only new-form provisional world values, preserving the old fit checkpoint."""
import argparse
import hashlib
import json
import math
from pathlib import Path
import re

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'build/Other Files/Asset Toolkit/Blue Cross Gate Pets'
REGISTRY=ROOT/'assets/characters/crossgate/pet_world_scales.json'
MOTIONS=ROOT/'assets/characters/crossgate/guard_pets/motions.json'
CHECKPOINT=OUT/'new-form-scale-old-fit-checkpoint.json'
PLAN=OUT/'new-form-initial-world-fit-plan.json'
DIMENSIONS=ROOT/'scripts/forest/crowd/pet_dimensions.gd'


def sha(path):return hashlib.sha256(path.read_bytes()).hexdigest()
def digest(value):return hashlib.sha256(json.dumps(value,sort_keys=True,separators=(',',':')).encode()).hexdigest()
def fit_fields(row):return {key:row.get(key)for key in ['id','key','base_form','body','visual_scale','ground_shift']}
def dimensions_contract():
 return hashlib.sha256(re.sub(r'const COMPANION_SKINS=\d+','const COMPANION_SKINS=COUNT',DIMENSIONS.read_text()).encode()).hexdigest()

def main():
 parser=argparse.ArgumentParser(description=__doc__);parser.add_argument('--apply',action='store_true');args=parser.parse_args()
 current=json.loads(REGISTRY.read_text());variants=json.loads(MOTIONS.read_text())['variants'];bykey={r['key']:r for r in variants}
 if not CHECKPOINT.exists():
  assert not args.apply,'Prepare the old-fit checkpoint before composing new rows.'
  assert len(variants)==2412,'The old2412 checkpoint must be captured before final composition.'
  checkpoint=dict(catalog_count=len(variants),old_world_forms=current['forms'],old_fit_sha256={key:digest(fit_fields(row))for key,row in bykey.items()},
    registry_sha256=sha(REGISTRY),guard_metadata_sha256=sha(MOTIONS),dimensions_contract_sha256=dimensions_contract(),scope='Old current-game sizes/placements/native visual factors are preserved. Other catalog metadata may legitimately change during source identity/exclusion recovery.')
  CHECKPOINT.write_text(json.dumps(checkpoint,ensure_ascii=False,indent=2)+'\n')
 checkpoint=json.loads(CHECKPOINT.read_text())
 if 'dimensions_contract_sha256'not in checkpoint:
  assert len(variants)==2412 and sha(MOTIONS)==checkpoint['guard_metadata_sha256'],'Add the contract pin only while still at the original checkpoint.'
  checkpoint['dimensions_contract_sha256']=dimensions_contract();CHECKPOINT.write_text(json.dumps(checkpoint,ensure_ascii=False,indent=2)+'\n')
 assert dimensions_contract()==checkpoint['dimensions_contract_sha256'],'Authored body/native factor logic changed beyond the catalog count.'
 for key,expected in checkpoint['old_world_forms'].items():assert current['forms'][key]==expected,('Old world value changed',key)
 for key,expected in checkpoint['old_fit_sha256'].items():assert digest(fit_fields(bykey[key]))==expected,('Old authored fit changed',key)
 human_path=OUT/'Human Scale Review/provisional-human-fits.json';mail_path=OUT/'declared-image-provisional-body-fits.json';named_path=OUT/'numbered-new-body-fit-proposals.json'
 humans=json.loads(human_path.read_text())['forms'];mail=json.loads(mail_path.read_text());named=json.loads(named_path.read_text())
 rows={key:dict(world_scale=row['world_scale_at_authored_factor1'],basis=row['basis'])for key,row in humans.items()}
 for row in mail['mail_forms']+[mail['red_gyarados']]+named['known_enemy_forms']+[named['witch_proposal'],named['mini_wolf_proposal']]+named['adult_wolf_proposals']:
  assert row['key']not in rows
  rows[row['key']]=dict(world_scale=row['world_scale'],basis=row.get('scale_basis',row.get('basis','Initial current-game fit for user review.')))
 assert not set(rows)&set(checkpoint['old_fit_sha256']),'Initial fits are restricted to newly recovered physical forms.'
 assert all(math.isfinite(row['world_scale'])and row['world_scale']>0 for row in rows.values())
 plan=dict(source_world_scale_verified=False,old_checkpoint_sha256=sha(CHECKPOINT),source_fit_sha256={str(path.relative_to(ROOT)):sha(path)for path in [human_path,mail_path,named_path]},
  scope='Initial implementation values for user review, not user-approved sizes or original BlueCG world-size proof. One authoritative value per new art form; metadata aliases inherit. Old companion fits and native range factors remain unchanged.',forms=rows)
 PLAN.write_text(json.dumps(plan,ensure_ascii=False,indent=2)+'\n')
 if args.apply:
  before=sha(REGISTRY)
  assert set(rows)<=set(bykey),'Wait for final new-form bank composition before publishing world values.'
  for key,row in rows.items():
   form=current['forms'][key];assert'base_form'not in form,('A physical art form needs its own authoritative base',key)
   assert math.isclose(form.get('world_scale',1.0),1.0)or math.isclose(form['world_scale'],row['world_scale']),('Unexpected already-edited new form value',key)
   assert bykey[key].get('visual_scale',1.0)==1.0,'Initial fit must not change the native seventh factor.'
   form.update(world_scale=row['world_scale'],status='provisional',basis=row['basis'],review_pending=True,original_world_scale_verified=False)
  temporary=REGISTRY.with_suffix('.json.initial-fit-refresh');temporary.write_text(json.dumps(current,ensure_ascii=False,indent=2)+'\n');temporary.replace(REGISTRY)
  receipt=dict(old_catalog_fit_rows_preserved=len(checkpoint['old_fit_sha256']),initial_new_physical_forms=len(rows),catalog_count=len(variants),registry_before_sha256=before,registry_after_sha256=sha(REGISTRY),plan_sha256=sha(PLAN),source_world_scale_verified=False,old_world_values_preserved=True,native_visual_factors_preserved=True)
  (OUT/'new-form-initial-world-fit-publication.json').write_text(json.dumps(receipt,indent=2)+'\n')
 print(json.dumps(dict(planned_new_forms=len(rows),old_fits_preserved=len(checkpoint['old_fit_sha256']),catalog_count=len(variants),applied=args.apply)))

if __name__=='__main__':main()
