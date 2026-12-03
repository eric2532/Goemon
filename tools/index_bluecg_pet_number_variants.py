"""Index independently published pet numbers against exact local artwork evidence."""
from collections import defaultdict
import hashlib
import json
from pathlib import Path
import re

ROOT=Path(__file__).resolve().parents[1]
SOURCE=ROOT.parent/'Magic Power'
OUT=ROOT/'build/Other Files/Asset Toolkit/Blue Cross Gate Pets'


def main():
    name_path=SOURCE/'research/pet-stats-remaining-20261030/chinese-names.json'
    conversions=json.loads(name_path.read_text())
    def aliases(name):
        name=re.sub(r'[（(]檔次未明[）)]','',name).strip()
        return {name,*conversions.get(name,{}).values()}
    facts={};by_name=defaultdict(set);fact_conflicts=[]
    for directory in ('pet-stats-expansion-20261030','pet-stats-remaining-20261030'):
        path=SOURCE/'research'/directory/'bwiki-rows.json'
        if not path.exists():continue
        for row in json.loads(path.read_text()):
            fields=row.get('fields',{});number=fields.get('编号','').strip()
            if not number.isdigit()or '{{宠物详情'not in row.get('wikitext',''):continue
            fact=dict(name=conversions.get(row['title'],{}).get('traditional',row['title']),
                published_name=row['title'],pet_number=number,reference='https://wiki.biligame.com/bluecg/'+row['title'],
                page_id=row.get('pageId'),revision=row.get('revision'),modified=row.get('modified'),
                fields=fields,archived_source=str(path.resolve()))
            if number in facts and facts[number]['published_name']!=row['title']:
                fact_conflicts.append(dict(pet_number=number,records=[facts[number],fact]))
            else:facts[number]=fact
            for name in aliases(row['title'])|aliases(fields.get('宠物名称','')):by_name[name].add(number)
    bank=json.loads((ROOT/'assets/characters/crossgate/guard_pets/motions.json').read_text())
    current={variant['key']:variant for variant in bank['variants']}
    config=json.loads((ROOT/'tools/crossgate_pet_families.json').read_text())
    profiles={v['key']:v for family in config['families']for v in family['variants']}
    origin_path=ROOT/'tools/crossgate_pet_origin_exclusions.json'
    origin=json.loads(origin_path.read_text())['forms']if origin_path.exists()else{}
    album_path=SOURCE/'research/pet-reference-facts.json'
    album=json.loads(album_path.read_text())
    source_images=json.loads((SOURCE/'research/pet-stat-image-evidence.json').read_text())['images']
    byte_name_links=defaultdict(list)
    for directory in ('pet-stats-expansion-20261030','pet-stats-remaining-20261030'):
        path=SOURCE/'research'/directory/'reference-images.json'
        for reference in json.loads(path.read_text()):
            if reference.get('imageSha256'):
                byte_name_links[reference['imageSha256']].append(dict(names=reference['names'],image=reference['image'],
                    image_sha256=reference['imageSha256'],manifest=str(path.resolve())))
    supplemental=json.loads((OUT/'supplementary-reference-pet-confirmations.json').read_text())
    physical={form['key']:form for form in supplemental['confirmed_forms']}
    numbered_physical=OUT/'numbered-physical-source-confirmations.json'
    if numbered_physical.exists():
        for form in json.loads(numbered_physical.read_text())['confirmed_forms']:
            assert form['source_binding_confirmed']
            physical[form['key']]=form
    physical_by_id={form['id']:form['key']for form in physical.values()}
    sequences={r['reference']:r for r in json.loads((OUT/'supplementary-shared-pose-disambiguation.json').read_text())}
    images=[]
    for image in source_images:
        links=byte_name_links.get(image.get('imageSha256'),[])
        linked_names=set(image['names'])|{name for link in links for name in link['names']}
        images.append(dict(image=image['image'],image_sha256=image.get('imageSha256'),names=sorted(linked_names),
            candidates=[dict(key=m['key'],id=m['spriteId'],match=m)for m in image['matches']if m['key']in current],
            evidence='Preserved curated exact-pixel image evidence; additional names require identical pinned original GIF SHA256',
            reference_byte_name_links=links,original_evidence=image))
    raw=json.loads((OUT/'unmapped-reference-source-search.json').read_text())
    grouped=defaultdict(list)
    for match in raw['matches']:grouped[match['reference']].append(match)
    for url,matches in grouped.items():
        candidate_keys={physical_by_id[m['id']]for m in matches if m['id']in physical_by_id}
        if url in sequences:
            candidate_keys|={r['key']for r in sequences[url]['source_keys']if r['key']in current and r['all_reference_frame_pixels_present']}
        else:candidate_keys|={m['key']for m in matches if m['key']in current}
        manifest=Path(matches[0]['reference_manifest'])
        reference=next(r for r in json.loads(manifest.read_text())if r['image']==url)
        images.append(dict(image=url,image_sha256=reference.get('imageSha256'),names=sorted({n for m in matches for n in m['names']}),
            candidates=[dict(key=key,id=current.get(key,physical.get(key))['id'])for key in sorted(candidate_keys)],
            evidence='Complete nonselected raw-source exact-pixel search; existing shared-pose cases use full GIF coverage proof',original_evidence=matches))
    retrieved_path=OUT/'retrieved-reference-signature-inventory.json'
    if retrieved_path.exists():
        for reference in json.loads(retrieved_path.read_text())['images']:
            if not reference['source_matches']:continue
            assert reference['reference_raw_sha256_verified']
            candidates=[]
            for match in reference['source_matches']:
                assert match['decoded_original_pixels_reverified']
                key=match['key']
                if key in current:candidates.append(dict(key=key,id=match['spriteId'],match=match))
            if candidates:
                images.append(dict(image=reference['url'],image_sha256=reference['retrieved_sha256'],names=reference['names'],candidates=candidates,
                    evidence='Fresh public GIF bytes match archived SHA256; exact matching original native frame was decoded and reverified.',original_evidence=reference))
    fresh_proof=OUT/'fresh-existing-body-reference-sequence-proof.json'
    archive_aliases={f'original:{n}'for n in list(range(1391,1397))+list(range(601,607))}
    if fresh_proof.exists():
        for reference in json.loads(fresh_proof.read_text())['images']:
            assert reference['reference_raw_sha256_verified']
            candidates=[dict(key=row['key'],id=row['id'],match=row)for row in reference['source_keys']
                if row['key']in current and row['key']not in archive_aliases and row['all_reference_frame_pixels_present']]
            if candidates:images.append(dict(image=reference['image'],image_sha256=reference['image_sha256'],names=reference['names'],
                candidates=candidates,evidence='Fresh pinned original GIF has complete distinct-frame coverage in this existing selectable source actor; explicit hidden legacy layouts remain separately archived.',original_evidence=reference))
    numbered_proof=OUT/'numbered-reference-source-joins.json'
    joined={}
    if numbered_proof.exists():
        joined=json.loads(numbered_proof.read_text())
        assert joined['complete']and joined['source_scan_complete']
        for reference in joined['images']:
            assert reference['reference_raw_sha256_verified']
            candidates=[dict(key=row['key'],id=row['id'],match=row)for row in reference['source_keys']
                if row['key']in current|physical and row['key']not in archive_aliases and row['all_reference_frame_pixels_present']]
            if candidates:images.append(dict(image=reference['image'],image_sha256=reference['image_sha256'],names=reference['names'],
                candidates=candidates,evidence='All-source indexed exact GIF frame-pool coverage. Every support frame was redecoded from original bytes; incomplete shared poses are not accepted.',original_evidence=reference))
    numbered=defaultdict(list);ambiguous=[];unmapped=[]
    for image in images:
        numbers={number for name in image['names']for alias in aliases(name)for number in by_name.get(alias,set())}
        image['pet_numbers']=sorted(numbers,key=int)
        keys={candidate['key']for candidate in image['candidates']}
        if len(keys)>1 and numbers:ambiguous.append(image)
        for number in numbers:numbered[number].append(image)
    resolution_path=OUT/'pet-number-reference-sequence-verification.json'
    resolution_document=json.loads(resolution_path.read_text())if resolution_path.exists()else{}
    resolutions={row['image']:row for row in resolution_document.get('images',[])}
    # Complete original-frame coverage supersedes earlier one-pose candidate
    # lists for the same pinned GIF; whole-actor alias proofs remain separate.
    resolutions.update({row['image']:row for row in joined.get('images',[])})
    parent={}
    def representative(key):
        if key not in parent:parent[key]=key
        while parent[key]!=key:key=parent[key]
        return key
    for group in resolution_document.get('full_body_motion_alias_groups',[]):
        keys=group['keys']
        for key in keys[1:]:parent[representative(key)]=representative(keys[0])
    runtime_order={variant['key']:n for n,variant in enumerate(bank['variants'])}
    records=[]
    conflict_numbers={r['pet_number']for r in fact_conflicts}
    for number,fact in sorted(facts.items(),key=lambda item:int(item[0])):
        evidence=numbered.get(number,[]);keys=set();rejected=[];sequence_blocked=[];complete_sets={}
        for image in evidence:
            choices={candidate['key']for candidate in image['candidates']}
            resolution=resolutions.get(image['image'])
            if resolution and len(choices)>1:
                accepted={r['key']for r in resolution.get('source_keys',[])if r.get('all_reference_frame_pixels_present')}
                if accepted:rejected+=sorted(choices-accepted);choices&=accepted
                else:sequence_blocked.append(image['image'])
            if resolution:
                full={r['key']for r in resolution.get('source_keys',[])if r.get('all_reference_frame_pixels_present')}
                full&=set(current)|set(physical)
                full-=archive_aliases
                if full:complete_sets[image['image']]=full
            keys|=choices
        record=dict(**fact,source_keys=sorted(keys),exact_image_evidence=evidence,rejected_shared_pose_keys=sorted(set(rejected)))
        if len(keys)>1 and len(complete_sets)>1:
            common=set.intersection(*complete_sets.values())
            if common and len({representative(key)for key in common})==1:
                record['cross_reference_frame_pool_disambiguation']=dict(
                    source_references=[dict(image=url,full_coverage_source_keys=sorted(values))for url,values in complete_sets.items()],
                    common_source_keys=sorted(common),rejected_shared_pose_keys=sorted(keys-common),
                    rule='One source actor must cover every independently associated positive complete GIF frame pool. Disjoint historical/version references are not guessed into one form.')
                keys=common;record['source_keys']=sorted(keys)
        primary=[form for form in physical.values()if form.get('pet_number')==number and form.get('identity_evidence',{}).get('confirmation_type')=='primary_named_asset_id_plus_model_correspondence']
        if primary:
            assert len(primary)==1
            keys.add(primary[0]['key']);record['source_keys']=sorted(keys)
            record['primary_named_asset_binding']=primary[0]['identity_evidence']['primary_named_asset_binding']
            record['reference_fidelity']='partial_reference_version'
        if not keys:
            fact_names=aliases(fact['name'])|aliases(fact['published_name'])
            source_album=[row for row in album['pets']if aliases(row['name'])&fact_names]
            album_ids={row['spriteId']for row in source_album}
            label_matches=[profile for key,profile in profiles.items()if key in current and profile['id']in album_ids
                           and aliases(profile['label'].removeprefix('XL · '))&fact_names]
            keys={profile['key']for profile in label_matches}
            if keys:
                record['source_keys']=sorted(keys)
                record['named_stable_id_evidence']=dict(source=album['source'],archived_source=str(album_path.resolve()),
                    album=source_album,reviewed_current_labels=[dict(key=p['key'],id=p['id'],label=p['label'])for p in label_matches],
                    scope='Published pet-album stable sprite ID and exact species name agree with the reviewed current form label. This is a named stable-ID mapping, not inferred pet identity from an ID alone.')
        if len(keys)>1 and len({representative(key)for key in keys})==1:
            proved_keys=sorted(keys)
            label_choices=[key for key in keys if aliases(profiles.get(key,{}).get('label',''))&aliases(fact['name'])]
            chosen=min(label_choices or keys,key=lambda key:runtime_order.get(key,1000000))
            record['proven_full_body_motion_alias_keys']=proved_keys
            record['alias_proof']='pet-number-reference-sequence-verification.json full_body_motion_alias_groups; differing cue hashes remain recorded there'
            keys={chosen};record['source_keys']=[chosen]
        if number in conflict_numbers:record.update(status='blocked_pet_number_conflict',gap='Archived pet-detail rows reuse this pet number for different named species; exact identity needs resolution.')
        elif not keys:record.update(status='blocked_source_art_mapping',gap='No currently selectable or newly confirmed physical source-key mapping is established by the exact image evidence.')
        elif len(keys)>1:record.update(status='blocked_multi_art_identity',gap='Multiple different current artwork keys match this published pet number; full GIF coverage plus complete body/motion alias evidence is required before selecting one.',sequence_unresolved=sequence_blocked)
        else:
            base=next(iter(keys))
            record.update(status='confirmed_unambiguous_art',base_form=base)
            excluded=base in origin or current.get(base,{}).get('user_excluded',False)
            if excluded:record.update(user_excluded=True,availability='user_excluded_companion_only',exclusion_evidence=origin.get(base,current.get(base,{}).get('exclusion_evidence',[])))
        records.append(record)
    # Preserve a real existing label's independently proved number before choosing
    # a primary identity for an unlabeled source form.
    by_art=defaultdict(list)
    for record in records:
        if record['status']=='confirmed_unambiguous_art':by_art[record['base_form']].append(record)
    append=[];updates=[];excluded_append=[]
    def compact_profile(row):
        return {field:row[field]for field in ('name','published_name','pet_number','reference','page_id','revision','modified','fields','archived_source')}
    for base,rows in sorted(by_art.items()):
        source_key=profiles.get(base,{}).get('motion_key',base)
        source_key=source_key.split('#pet-')[0]
        label=profiles.get(base,{}).get('label',current.get(base,{}).get('label',''))
        exact_label=[row for row in rows if aliases(row['name'])&aliases(label)]
        owned_number=str(profiles.get(base,{}).get('pet_number',current.get(base,{}).get('pet_number','')))
        owned=[row for row in rows if row['pet_number']==owned_number]
        chosen=owned[0]if len(owned)==1 else exact_label[0]if len(exact_label)==1 else min(rows,key=lambda row:('逆'in row['name'],int(row['pet_number'])))
        if base in current:
            updates.append(dict(key=base,pet_number=chosen['pet_number'],pet_profile=compact_profile(chosen)))
        for row in rows:
            primary=row is chosen
            key=base if primary else base+'#pet-'+row['pet_number']
            variant=dict(key=key,id=current.get(base,physical.get(base))['id'],label=row['name'],pet_number=row['pet_number'],
                base_form=base,source_key=source_key,motion_key=source_key,pet_profile=row,
                identity='Independently published pet number sharing independently matched source artwork',
                behavior_adaptation='Existing Cross Gate real-time pet stats and equipped skills; original server innate behavior is not recovered.')
            variant['pet_profile']=compact_profile(row)
            variant['identity_evidence']=dict(manifest='pet-number-variant-manifest.json',pet_number=row['pet_number'])
            if base in physical:
                binding=physical[base].get('identity_evidence',{})
                variant['identity_evidence'].update(source_confirmation_manifest='numbered-physical-source-confirmations.json',
                    confirmation_type=binding.get('confirmation_type','exact_numbered_file_and_complete_reference_frame_pool'))
                if physical[base].get('reference_fidelity'):variant['reference_fidelity']=physical[base]['reference_fidelity']
            if key not in current:
                if row.get('user_excluded'):excluded_append.append(variant)
                else:append.append(variant)
    result=dict(summary=dict(published_pet_numbers=len(facts),statuses={status:sum(r['status']==status for r in records)for status in sorted({r['status']for r in records})},
        current_forms=len(current),physical_art_forms=len(physical),append_rows=len(append),planned_forms_after_append=len(current)+len(append),metadata_updates=len(updates),ambiguous_reference_images=len(ambiguous),
        user_excluded_numbered_identities=sum(bool(row.get('user_excluded'))for row in records),new_identities_omitted_by_user_exclusion=len(excluded_append)),
        records=records,append_variants=append,existing_primary_metadata_updates=updates,pet_number_conflicts=fact_conflicts,
        user_excluded_append_identities=excluded_append,
        scope='Distinct archived pet numbers remain separate identities even when source artwork is shared. No artwork mapping is inferred from numeric sprite-ID reuse alone. Multi-art and shared-pose ambiguity is blocked explicitly; no source pixels, combat stats or attack ranges are changed.')
    (OUT/'pet-number-variant-manifest.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n')
    (OUT/'pet-number-ambiguous-reference-candidates.json').write_text(json.dumps(dict(images=ambiguous),ensure_ascii=False,indent=2)+'\n')
    print(json.dumps(result['summary'],ensure_ascii=False))


if __name__=='__main__':main()
