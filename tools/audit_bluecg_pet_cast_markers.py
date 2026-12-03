"""Compare every prepared cast contact against original action6 flags, without decoding pictures.\n\nOptional positional arguments: bank JSON path, output report filename.\n"""
import json,sys,hashlib,time,collections
from pathlib import Path
root=Path(__file__).resolve().parents[1];b=root/'build/Other Files/Asset Toolkit/Blue Cross Gate Pets'
sys.path.insert(0,str(root.parent/'Magic Power/tools'));import cg_assets as cg
bank=Path(sys.argv[1]) if len(sys.argv)>1 else root/'assets/characters/crossgate/guard_pets/motions.json';m=json.loads(bank.read_text());rows={};missing=[];unavailable=[];without=[];checked=0;started=time.monotonic();by={v['key']:v for v in m['variants']}
for skin,v in enumerate(m['variants']):
 key=v.get('motion_key',v.get('source_key',v.get('base_form',v['key'])))
 while '#' in key and key in by:
  base=by[key];key=base.get('motion_key',base.get('source_key',base.get('base_form',key.split('#')[0])))
 if key not in rows:
  try:ident,_,clips=cg.actor(key);rows[key]={(c['action'],c['direction']):c for c in clips}
  except Exception as e:unavailable.append(dict(key=v['key'],motion_key=key,error=str(e)));continue
 for d in range(8):
  c=rows[key].get((6,d))
  if not c:without.append(dict(key=v['key'],motion_key=key,direction=d));continue
  checked+=1;frames=c['frames'];source=[dict(frame=i,flag=f[3],at_ticks=i*c['duration']/len(frames)*.03) for i,f in enumerate(frames) if 10000<=f[3]<20000]
  if not source:continue
  at=(skin*8+d)*42;t=m['cast_timelines'][at:at+42];count=int(t[1]);current=[dict(code=int(t[3+i*2]),at_ticks=t[2+i*2]) for i in range(count) if 10000<=int(t[3+i*2])<20000];expected=[r['at_ticks'] for r in source];actual=[r['at_ticks'] for r in current]
  if len(expected)!=len(actual) or any(abs(a-z)>1e-6 for a,z in zip(expected,actual)) or abs(t[0]-c['duration']*.03)>1e-6:
   missing.append(dict(skin=skin,key=v['key'],motion_key=key,direction=d,source_index=c['index'],duration_ms=c['duration'],frame_count=len(frames),source_contact_markers=source,prepared_contacts=current,prepared_duration=t[0],provenance=m['cast_sources'][skin][d],raw_source_frames_sha256=hashlib.sha256(json.dumps(frames,separators=(',',':')).encode()).hexdigest()))
result=dict(bank_path=str(bank),bank_sha256=hashlib.sha256(bank.read_bytes()).hexdigest(),forms=len(m['variants']),unique_motion_keys=len(rows),raw_source_cast_direction_rows_checked=checked,source_action6_absent=len(without),source_lookup_errors=unavailable,mismatch_direction_rows=len(missing),mismatch_selected_forms=len({r['key'] for r in missing}),mismatches=missing,elapsed_seconds=time.monotonic()-started,method='Expected contact times are read directly from original cg.actor action6 frame flags10000..19999, including silent10000, never from prepared clip metadata. Actual is current2532 native cast_timelines; aliases are audited individually via their original motion_key. No assets, clocks or source data were changed.')
(b/(sys.argv[2] if len(sys.argv)>2 else 'current-raw-original-cast-marker-audit.json')).write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n');print({k:v for k,v in result.items() if k not in ('mismatches','source_lookup_errors')});print('mismatch_keys',sorted({r['key'] for r in missing}));print('lookup_errors',unavailable)
