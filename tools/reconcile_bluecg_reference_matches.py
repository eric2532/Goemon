"""Confirm offline raw-source image matches using archived pet-detail records."""
from collections import defaultdict
import hashlib
import json
from pathlib import Path
import sys

ROOT=Path(__file__).resolve().parents[1]
SOURCE=ROOT.parent/'Magic Power'
OUT=ROOT/'build/Other Files/Asset Toolkit/Blue Cross Gate Pets'


def main():
    search=json.loads((OUT/'unmapped-reference-source-search.json').read_text())
    bank=json.loads((ROOT/'assets/characters/crossgate/guard_pets/motions.json').read_text())
    sequence_path=OUT/'supplementary-shared-pose-disambiguation.json'
    sequence_proof={row['reference']:row for row in json.loads(sequence_path.read_text())}if sequence_path.exists()else{}
    current=defaultdict(list)
    for variant in bank['variants']:current[variant['id']].append(variant['key'])
    pet_facts=defaultdict(list);inputs={}
    name_path=SOURCE/'research/pet-stats-remaining-20261030/chinese-names.json'
    name_aliases=json.loads(name_path.read_text())
    inputs[str(name_path.resolve())]=hashlib.sha256(name_path.read_bytes()).hexdigest()
    for directory in ('pet-stats-remaining-20261030','pet-stats-expansion-20261030'):
        path=SOURCE/'research'/directory/'bwiki-rows.json'
        if not path.exists():continue
        inputs[str(path.resolve())]=hashlib.sha256(path.read_bytes()).hexdigest()
        for row in json.loads(path.read_text()):
            fields=row.get('fields',{})
            if '{{宠物详情' not in row.get('wikitext','') or not fields.get('宠物名称'):continue
            pet_facts[row['title']].append(dict(name=row['title'],reference='https://wiki.biligame.com/bluecg/'+row['title'],
                page_id=row.get('pageId'),revision=row.get('revision'),modified=row.get('modified'),fields=fields,
                archived_source=str(path.resolve())))
    for name,aliases in name_aliases.items():
        for alias in set(aliases.values()):
            if alias in pet_facts and name not in pet_facts:pet_facts[name]=pet_facts[alias]
    image_facts={}
    for match in search['matches']:
        manifest=Path(match['reference_manifest'])
        if manifest not in image_facts:image_facts[manifest]={row['image']:row for row in json.loads(manifest.read_text())}
    groups=defaultdict(list)
    for match in search['matches']:groups[match['id']].append(match)
    native_order={pack:n for n,pack in enumerate(('original','ex','v3','puk2','puk3','joy','joy-ex','ch1'))}
    forms=[];existing=[];unconfirmed=[]
    for ident,matches in groups.items():
        exact_keys=sorted({match['key']for match in matches})
        # Every retained alias has its own exact pixel proof. This selection only
        # chooses the later addressable row among those proven matches; ID reuse
        # never supplies image proof for an unmatched layout.
        key=max(exact_keys,key=lambda k:(native_order.get(k.split(':')[0],-1),int(k.split(':')[1])))
        names=sorted({name for match in matches for name in match['names']})
        facts=[fact for name in names for fact in pet_facts.get(name,[])]
        record=dict(key=key,id=ident,names=names,pet_detail_confirmations=facts,
            exact_image_source_keys=exact_keys,
            existing_keys_for_id=current[ident],
            image_evidence=[dict(**match,reference_image_sha256=image_facts[Path(match['reference_manifest'])][match['reference']].get('imageSha256'))for match in matches])
        proved_current=set();shared_pose_rejected=False
        for match in matches:
            proof=sequence_proof.get(match['reference'])
            if not proof:continue
            accepted={row['key']for row in proof['source_keys']if row['all_reference_frame_pixels_present']}
            proved_current|=accepted&set(current[ident])
            own_matches=[row for row in proof['source_keys']if row['key']in exact_keys]
            if accepted and own_matches and not any(row['all_reference_frame_pixels_present']for row in own_matches):shared_pose_rejected=True
        if proved_current:
            record['exact_matched_archive_key']=key
            record['key']=next((candidate for candidate in current[ident]if candidate in proved_current))
            record['identity_resolution']=dict(proof=sequence_path.name,full_reference_frame_coverage=True,canonical_current_key=record['key'])
        if shared_pose_rejected:
            record['status']='rejected_shared_pose_reference_match'
            record['identity_gap']='Only common individual poses match this actor; a different actor contains the entire GIF, so the published pet identity is not assigned to this source ID.'
            unconfirmed.append(record);continue
        if not facts:
            record['status']='reference_identity_needs_pet_data_review';unconfirmed.append(record)
        elif current[ident]:
            record['status']='existing_pet_id_reference_alias';existing.append(record)
        else:
            record['status']='confirmed_pet_missing_current_bank';record['name']=facts[0]['name'];forms.append(record)
    result=dict(scope='Exact unscaled/unmodified RGBA matches against every action/frame of nonselected raw records. A match is promoted only with an independently archived pet-detail template. Shared artwork/reference species are aliases until a separate form parameter is established.',
        search_complete=search.get('complete',False),processed_records=len(search.get('processed_keys',[])),
        input_sha256=inputs,confirmed_forms=forms,existing_pet_reference_aliases=existing,
        reference_matches_requiring_pet_confirmation=unconfirmed)
    (OUT/'supplementary-reference-pet-confirmations.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n')
    sys.path.insert(0,str(SOURCE/'tools'))
    import cg_assets as cg
    inventory=[];data_variants=[]
    for form in forms+existing:
        if not form['pet_detail_confirmations']:continue
        ident,_,clips=cg.actor(form['key'])
        directions={action:sorted({c['direction']for c in clips if c['action']==action and c['frames']})for action in (0,1,3,5,6,8,9,10)}
        inventory.append(dict(key=form['key'],id=ident,names=form['names'],source_clips=len(clips),source_frames=sum(len(c['frames'])for c in clips),directional_actions=directions,
            missing_required=[dict(action=action,directions=sorted(set(range(8))-set(facings)))for action,facings in directions.items()if len(facings)<8],
            attack_events=[dict(direction=c['direction'],duration=c['duration'],frames=len(c['frames']),events=[[n,f[3]]for n,f in enumerate(c['frames'])if f[3]])for c in clips if c['action']==5]))
        distinct_facts={fact['fields'].get('编号'):fact for fact in form['pet_detail_confirmations']if fact['fields'].get('编号')}
        for number,fact in distinct_facts.items():
            data_variants.append(dict(pet_number=number,name=fact['name'],source_key=form['key'],sprite_id=form['id'],reference=fact['reference'],
                same_art_pet_numbers=sorted(distinct_facts),classification='confirmed_pet_data_variant'if len(distinct_facts)>1 else 'confirmed_pet',
                appearance_status='exact_cached_reference_art_mapped',original_behavior_status='unverified_original_server_behavior',existing_source_key_forms=form['existing_keys_for_id']))
    (OUT/'supplementary-pet-action-inventory.json').write_text(json.dumps(inventory,ensure_ascii=False,indent=2)+'\n')
    (OUT/'supplementary-confirmed-pet-data-variants.json').write_text(json.dumps(dict(scope='Independent archived pet numbers distinguish published species/data variants even when their reference GIF is identical. Shared local artwork does not make distinct pet numbers mere name aliases.',variants=data_variants),ensure_ascii=False,indent=2)+'\n')
    print(json.dumps(dict(confirmed_missing_forms=[dict(key=r['key'],id=r['id'],names=r['names'])for r in forms],existing_alias_keys=len(existing),unconfirmed_keys=len(unconfirmed)),ensure_ascii=False))


if __name__=='__main__':main()
