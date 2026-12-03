"""Account for every published Elf number, including unresolved source bindings."""
from collections import Counter,defaultdict
from pathlib import Path
import hashlib,json,re
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'build/Other Files/Asset Toolkit/Blue Cross Gate Pets/Category Review'
SOURCE=ROOT.parent/'Magic Power'
def read(p):return json.loads(p.read_text())
def main():
 facts={r['pet_number']:r for r in read(OUT.parent/'pet-number-variant-manifest.json')['records']if '精'in r['fields'].get('种族','')}
 bank=read(ROOT/'assets/characters/crossgate/guard_pets/motions.json');by_number=defaultdict(list);by_key={v['key']:v for v in bank['variants']}
 category_receipt=(OUT/'race-categories-final-retry.log').read_text();counts=json.loads(re.search(r'PET_RACE_CATEGORY_COUNTS (.+)',category_receipt)[1]);assert 'failures=0 forms='+str(len(bank['variants']))in category_receipt
 for v in bank['variants']:
  if v.get('pet_number'):by_number[v['pet_number']].append(v['key'])
 proof=read(OUT/'elf-palette-correspondence.json');matches=defaultdict(list)
 for m in proof['matches']:
  if m['full_reference_coverage']:
   for n in m['pet_numbers']:matches[n].append(m)
 cache=read(OUT.parent/'numbered-reference-cache-inventory.json')['images'];references=defaultdict(list)
 for image in cache:
  for n in image.get('pet_numbers',[]):
   if n in facts:references[n].append({k:image.get(k)for k in ('url','image_sha256','cache')})
 rows=[]
 for n,f in sorted(facts.items(),key=lambda item:int(item[0])):
  candidate_keys=sorted({m['key']for m in matches[n]});keys=by_number[n]
  if keys:state='partial';binding='confirmed';gap='Original server acquisition/innate skill contracts and original world size are unverified; recovered source actions and explicit runtime fallbacks are retained per form.'
  elif candidate_keys:state='partial';binding='ambiguous_numbered_variant';keys=[k for k in candidate_keys if k in by_key];gap='Both original Lucario forms are playable. The published numbered GIF matches both, so card11692 cannot yet be assigned uniquely to joy-ex:374 versus joy-ex:966.'
  else:state='blocked';binding='unresolved';gap='Missing proved reference-to-client model binding for pet '+n+' ('+f['name']+'). No complete reference-frame match in 12,936 actor records using exact alpha and bounded palette loss, or in the all-idle shadow-masked rescan. The local archive includes unreadable actor artwork; this does not establish that the species bytes are absent. Need its original model/actor mapping plus readable full directional action data; no unrelated substitute is imported.'
  rows.append(dict(pet_number=n,name=f['name'],reference=f['reference'],status=state,source_binding=binding,runtime_keys=keys,candidate_original_keys=candidate_keys,reference_images=references[n],gap=gap,original_world_size_verified=False))
 errors=read(OUT/'elf-body-correspondence.json')['source_idle_decode_errors'];unreadable=defaultdict(list)
 for row in errors:
  if row['error']not in unreadable[row['key']]:unreadable[row['key']].append(row['error'])
 result=dict(published_elf_numbers=len(rows),uniquely_number_bound=sum(r['source_binding']=='confirmed'for r in rows),ambiguous_numbered_variants=sum(r['source_binding']=='ambiguous_numbered_variant'for r in rows),blocked_reference_bindings=sum(r['status']=='blocked'for r in rows),listed_elf_forms=counts['精靈族'],total_stored_selection_keys=len(bank['variants']),source_actor_records_scanned=proof['source_actor_records'],readability_blockers=[dict(key=k,errors=e)for k,e in sorted(unreadable.items())],records=rows,source_world_scale_verified=False,proof_sha256=hashlib.sha256((OUT/'elf-palette-correspondence.json').read_bytes()).hexdigest(),note='Numbered cards and selectable source forms are different counts. Partial source fidelity does not imply unplayable; runtime receipts are separate. The 55 binding blockers are explicit, not claims that source bytes are absent. GA99 additionally reviewed: two crystal forms, two fountains, one portal; no Elf creature form.')
 (OUT/'elf-complete-compilation.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n')
 lines=['# 精靈族 compilation — 2026-12-03','','All148 published Elf numbers are accounted for:92 uniquely numbered bindings,1 ambiguous Lucario card represented by2 playable original forms,55 unresolved reference-to-client bindings. The unified menu contains94 Elf forms. This is not a claim that all148 cards are playable.','','Recovered this batch:25 physical original source forms and3 shared numbered identities (one modified Espeon belongs to 野獸系 by its own data). 尾立 and the sponsor Lucario retain their original mechanics while joining the source race filter. The old 灰熊厲害 and 贊助 filters remain.','','All prior2,532 selection slots, art, normal/cast clocks and world scales are preserved. Original family passives and growth remain separate from display races. Unclassified pets remain 待確認種族; original-family race defaults are fallback taxonomy, not independently verified per-variant race evidence.','','Sizes remain **provisional**. No original in-game world-size proof was found; no roster-wide resize was performed. The black Gyarados reuses the existing blue body/scale after all800 source frames matched alpha/origins/clocks. Haunter alone lacks original idle direction3 and explicitly reuses original direction4; this is labeled fallback motion.','','- [x] Reconcile all148 Elf card references, preserving names/IDs and unresolved variants.','- [x] Search12,936 original actors; rescan unresolved references against every readable idle frame with dark-shadow masking.','- [x] Independently inspect unindexed GA99: scenery/effects, no additional Elf creature.','- [x] Recover25 source forms /3 numbered shared forms through the existing pipeline.','- [x] Verify all11,145 new prepared frame records against unchanged original pixels and origins; no duplicate keys, missing atlases or empty runtime core rows.','- [x] Merge original families into unified source race filters while preserving gameplay families.','- [ ] Resolve55 reference-to-client model bindings and Lucario card11692 ambiguity.','- [ ] Verify original server skill/acquisition contracts and original world sizes.','','| Card | Name | Source binding | Playable source keys / specific missing data |','| --- | --- | --- | --- |']
 for r in rows:
  description=', '.join(r['runtime_keys'])if r['runtime_keys']else r['gap']
  lines.append('| '+r['pet_number']+' | ['+r['name']+']('+r['reference']+') | '+r['source_binding']+' | '+description+' |')
 (OUT/'ELF-ROSTER.md').write_text('\n'.join(lines)+'\n');print({k:result[k]for k in ('published_elf_numbers','uniquely_number_bound','ambiguous_numbered_variants','blocked_reference_bindings','listed_elf_forms','total_stored_selection_keys')})
if __name__=='__main__':main()
