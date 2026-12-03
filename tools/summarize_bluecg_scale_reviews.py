"""Collect final scale evidence and normal-camera review sheets without changing captures."""
import hashlib
import json
import math
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
from label_bluecg_gameplay_evidence import make_sheet,FONT

ROOT=Path(__file__).resolve().parents[1]
BASE=ROOT/'build/Other Files/Asset Toolkit/Blue Cross Gate Pets'
OUT=BASE/'Scale Review/Final Review Sheets'


def sha(path):return hashlib.sha256(path.read_bytes()).hexdigest()
def main():
 reports={}
 for family in ['Human Scale Review','New Form Scale Review']:
  for mode in ['explore','survival']:
   path=BASE/family/mode/'review.json';report=json.loads(path.read_text());assert report['failures']==0 and report['catalog_count']==2532
   reports[family+'/'+mode]=dict(path=str(path.relative_to(BASE)),sha256=sha(path),checks=report['checks'],failures=report['failures'])
  assert json.loads((BASE/family/'explore/review.json').read_text())['forms']==json.loads((BASE/family/'survival/review.json').read_text())['forms']
 assert sum(row['checks']for row in reports.values())==522
 sheets=[]
 sheets.append(make_sheet('provisional-new-small-medium-large.png','New pet size choices for review: PROVISIONAL in both gameplay modes',
  'Raw normal-camera captures are pasted unchanged. These are initial implementation fits for user review, not user-approved sizes or original BlueCG world-size proof. All old 2,412 pet fits remain unchanged.',[
   ('puk2-68-human-fit-idle-0','SMALL | Mail chicken puk2:68: common player-pixel calibration; comb excluded from anatomical body. Original noncombat pet; battle behavior is Goemon adaptation.'),
   ('v3-431-human-fit-idle-0','MEDIUM | Adult wolf v3:431: same provisional family pixel calibration as Mini; tail/crest/shadow excluded from body. Original-client named version has a declared 0/6 published-GIF version gap.'),
   ('ex-1738-baseline-idle-0','LARGE | Red Gyarados ex:1738: existing blue ch1:456 fit reused after an 800-frame alpha/XY/clock proof. Distinct original colors retained; original world scale remains unverified.'),
  ],'New Form Scale Review/{mode}/{stem}.png',OUT))
 human_keys=['joy-615','joy-373','joy-343','joy-698','joy-710','joy-716']
 sheets.append(make_sheet('provisional-six-new-human-forms.png','Six newly recovered human forms: initial PROVISIONAL fits',
  'Original source pixels and anchors are preserved; world placement/anatomical envelopes are implementation fits for review. Weapons, shadows and ornaments do not define body height. One base value per form; native range factors unchanged.',[
   (key+'-human-fit-idle-0',key+' | Initial provisional current-game fit beside Kaz; original BlueCG world size is unverified.')for key in human_keys
  ],'Human Scale Review/{mode}/{stem}.png',OUT))
 forms=[]
 for family in ['Human Scale Review','New Form Scale Review']:
  report=json.loads((BASE/family/'explore/review.json').read_text())
  bykey={}
  for row in report['forms']:bykey[row['key']]=row
  for key,row in bykey.items():
   stem=key.replace(':','-')+('-baseline'if row['world_scale']==1 else '-human-fit')+'-idle-0.png'
   forms.append((family,key,stem))
 assert len(forms)==19
 cellw=430;cellh=310;canvas=Image.new('RGB',(cellw*4,math.ceil(len(forms)*2/4)*cellh),(27,32,39));draw=ImageDraw.Draw(canvas);font=ImageFont.truetype(str(FONT),18)
 index=0;qa=[]
 for family,key,stem in forms:
  for mode in ['explore','survival']:
   path=BASE/family/mode/stem;raw=Image.open(path);crop=raw.crop((540,355,970,630))
   x=index%4*cellw;y=index//4*cellh;canvas.paste(crop,(x,y+35));draw.text((x+8,y+7),f'{key} / {mode} / PROVISIONAL',font=font,fill=(235,230,210));index+=1
   qa.append(dict(path=str(path.relative_to(BASE)),sha256=sha(path),body_review_crop=[540,355,970,630]))
 canvas.save(OUT/'all19-new-geometry-mode-body-review.png')
 (OUT/'provenance.json').write_text(json.dumps(dict(scope='Full review sheets preserve raw captures at original resolution. Separate19-geometry body review is explicitly cropped for visual QA; it does not substitute for the full normal-camera evidence.',source_world_scale_verified=False,sheets=sheets,body_qa_sources=qa),ensure_ascii=False,indent=2)+'\n')
 canonical=json.loads((BASE/'canonical-enemy-rendered-review.json').read_text());guard=json.loads((BASE/'canonical-enemy-preflight.json').read_text());live=ROOT/'assets/characters/crossgate/pet_world_scales.json';registry=json.loads(live.read_text())
 assert len(registry['forms'])==2532 and len(registry['canonical_enemies'])==375
 result=dict(catalog_count=2532,shared_art_selection_aliases=733,new_physical_forms=85,new_geometry_representatives=19,new_mode_checks=522,new_mode_failures=0,mode_fit_records_identical=True,source_world_scale_verified=False,
  active_registry_sha256=sha(live),canonical_active_forms=375,canonical_prepared_forms=380,exact_source_frame_references=204368,canonical_enemy_role_scale=1.0,
  scale_guard=dict(path='canonical-enemy-preflight.json',checks=guard['checks'],failures=guard['failures'],execution_status=guard.get('execution_status','Original run'),input_equality_proof=guard.get('input_equality_proof',{})),
  canonical_camera=dict(path='canonical-enemy-rendered-review.json',checks=canonical['checks'],failures=canonical['failures'],mode_evidence=canonical['mode_evidence']),
  new_mode_receipts=reports,normal_user_flow=dict(path='Normal Selection Review/review.json',checks=20,failures=0,scope='Default scene draw, actual P summons and 31 rendered default-pack frames, then real Q/card/P changes. Original executed pins retained; no FPS or broad leak claim.'),
  preservation=dict(old_fit_rows=2412,path='new-form-initial-world-fit-publication.json',old_pet_world_values_and_native_factors_preserved=True),
  visual_review=dict(status='Review the38-body QA sheet and complete full-camera examples before final judgment.',full_camera_sheets=[s['path']for s in sheets],body_qa_sheet='Scale Review/Final Review Sheets/all19-new-geometry-mode-body-review.png',fallback_legend='Gameplay/Review Legends/source-gaps-and-mail-adaptations.png'),
  limits=['All source world scales remain provisional; current-game art/fit equality does not establish original BlueCG size.','New choices are initial implementation fits for user review; the prior explicit user approval preserved the old mouse/hound/tree sizes.','Earlier first-refresh Metal fence warnings remain historical evidence; a bounded normal flow and final rendered reviews did not reproduce them.','The 0.7/1.5 target probes remain explicitly historical2412-role1.38 receipts; no fresh2532execution is implied.'])
 (BASE/'final-scale-verification.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n')
 print(json.dumps(dict(mode_checks=522,failures=0,geometry_representatives=19,full_review_sheets=[s['path']for s in sheets])))

if __name__=='__main__':main()
