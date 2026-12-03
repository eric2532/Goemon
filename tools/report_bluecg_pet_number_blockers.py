"""Give each unresolved published pet identity its exact evidence gap."""
from collections import Counter,defaultdict
import json
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]
SOURCE=ROOT.parent/'Magic Power'
OUT=ROOT/'build/Other Files/Asset Toolkit/Blue Cross Gate Pets'


def main():
    manifest=json.loads((OUT/'pet-number-variant-manifest.json').read_text())
    aliases=json.loads((SOURCE/'research/pet-stats-remaining-20261030/chinese-names.json').read_text())
    def names(name):return {name,*aliases.get(name,{}).values()}
    references=defaultdict(list)
    for directory in ('pet-stats-expansion-20261030','pet-stats-remaining-20261030'):
        path=SOURCE/'research'/directory/'reference-images.json'
        for row in json.loads(path.read_text()):
            for name in row['names']:
                for alias in names(name):references[alias].append(dict(url=row['image'],sha256=row.get('imageSha256'),errors=row.get('errors',[]),manifest=str(path.resolve())))
    coverage=json.loads((OUT/'unmapped-reference-cache-coverage.json').read_text())
    cached=defaultdict(list)
    for row in coverage['images']:
        for name in row['names']:
            for alias in names(name):cached[alias].append(row)
    sequence=json.loads((OUT/'pet-number-reference-sequence-verification.json').read_text())
    by_url={row['image']:row for row in sequence['images']}
    complete_inventory=json.loads((OUT/'numbered-reference-cache-inventory.json').read_text())
    complete_joins=json.loads((OUT/'numbered-reference-source-joins.json').read_text())
    assert complete_joins['complete']and complete_joins['source_scan_complete']
    joined_by_url={row['image']:row for row in complete_joins['images']}
    numbered_cached=defaultdict(list)
    for item in complete_inventory['images']:
        for number in item['pet_numbers']:numbered_cached[number].append(item)
    page_path=OUT/'Reference Page Recovery/signature-inventory.json'
    page_inventory=json.loads(page_path.read_text())['images']if page_path.exists()else[]
    page_proof_path=OUT/'Reference Page Recovery/source-join-proof.json'
    page_proof=json.loads(page_proof_path.read_text())if page_proof_path.exists()else{}
    page_joins={row['image']:row for row in page_proof.get('images',[])}
    for item in page_inventory:
        for name in item['candidate_names']:
            for alias in names(name):references[alias].append(dict(url=item['image'],sha256=item['image_sha256'],
                manifest=str(page_path.resolve()),association='Common species art outside all named variant sections; exact DOM proof retained.'))
    blockers=[]
    for row in manifest['records']:
        if not row['status'].startswith('blocked'):continue
        details=dict(pet_number=row['pet_number'],name=row['name'],reference=row['reference'],status=row['status'],
            source_keys=row['source_keys'],gap=row['gap'])
        fields=row['fields']
        details['confirmed_source_pet_contract']=dict(published_pet_detail=True,
            exact_declared_image_filename=fields.get('宠物图片'),skill_slots=fields.get('技能栏'),
            explicit_noncombat_pet='无法战斗'in fields.get('其他',''),original_contract_text=fields.get('其他',''),
            original_acquisition_text=fields.get('一级获得方式',''),
            note='Mail/walk-only species remain confirmed pets. If source art is bound, absent original combat actions require labeled Goemon adaptations rather than a claim of original combat behavior.')
        if row['status']=='blocked_source_art_mapping':
            choices={reference['url']:reference for name in names(row['name'])|names(row['published_name'])for reference in references.get(name,[])}
            inspected={item['image']:item for name in names(row['name'])|names(row['published_name'])for item in cached.get(name,[])}
            fresh={item['url']:item for item in numbered_cached.get(row['pet_number'],[])}
            page_matches=[item for item in page_inventory if set(item['candidate_names'])&(names(row['name'])|names(row['published_name']))]
            details['known_reference_images']=list(choices.values())
            details['offline_signature_evidence']=[dict(image=item['image'],cached_file=item['cache'],frame_signatures=item['frame_signatures'],errors=item['errors'])for item in inspected.values()]
            details['all_source_index_reference_evidence']=[dict(image=item['url'],sha256=item['image_sha256'],cache=item['cache'],
                reference_signatures=len(item['frame_signatures']),errors=item['errors'],source_coverage=joined_by_url.get(item['url'],{}).get('source_keys',[]))for item in fresh.values()]
            details['recovered_common_species_references']=[dict(image=item['image'],sha256=item['image_sha256'],cache=item['cache'],
                reference_signatures=len(item['frame_signatures']),source_coverage=page_joins.get(item['image'],{}).get('source_keys',[]),
                dom_proof='Reference Page Recovery/dom-image-assessment.json')for item in page_matches]
            source_candidates=[actor for item in fresh.values()for actor in joined_by_url.get(item['url'],{}).get('source_keys',[])]
            if any(actor['all_reference_frame_pixels_present']for actor in source_candidates):
                details['specific_missing_data']='An exact complete reference-frame pool matches local original source art; selectable identity/action preflight or historical-layout disambiguation remains pending. Source art is not missing.'
            elif source_candidates or any(page_joins.get(item['image'],{}).get('source_keys')for item in page_matches):
                details['specific_missing_data']='Only a subset of the pinned reference GIF frames matches local source actors. Complete appearance identity is not established; exact matching counts and original keys are listed.'
            elif fresh or page_matches:
                details['specific_missing_data']='Verified pinned reference GIFs have no exact complete appearance match in the finished all12936-record source-frame index. Source decoder failures and source/reference edition differences remain possible; absent client bytes are not asserted.'
            elif not choices:
                details['specific_missing_data']='No archived reference name-to-image URL or independently proved name-to-local-source-key mapping.'
            else:
                details['specific_missing_data']='Known exact reference URLs are listed, but no current complete-source signature join is established for this name. No missing-asset claim is made.'
        elif row['status']=='blocked_multi_art_identity':
            details['specific_missing_data']='A unique source-form identity is missing: different full actor streams share reference poses, or the verified GIF provides only partial coverage. Exact per-reference comparisons are listed; no label-based choice is made.'
            details['sequence_comparisons']=[by_url[image['image']]for image in row['exact_image_evidence']if image['image']in by_url]
        else:
            details['specific_missing_data']='Canonical original pet-number identity is conflicting in the archived pet detail rows.'
            details['conflicting_rows']=[conflict for conflict in manifest['pet_number_conflicts']if conflict['pet_number']==row['pet_number']]
        blockers.append(details)
    repair_path=OUT/'source-frame-index-repair-delta.json'
    repair=json.loads(repair_path.read_text())if repair_path.exists()else{}
    result=dict(summary=dict(blockers=len(blockers),statuses=dict(Counter(row['status']for row in blockers)),
        missing_data=dict(Counter(row['specific_missing_data']for row in blockers))),
        completed_source_index=dict(raw_records=12936,decoded_frame_hash_rows=complete_joins['source_rows_checked'],
            original_scan_failure_references=110446,subsequently_repaired_failure_references=repair.get('successfully_repaired_failure_references',0),
            remaining_failure_references=110446-repair.get('successfully_repaired_failure_references',0),
            source_failure_details='Original failure details remain in retrieved-reference-source-search.json; source-frame-index-repair-delta.json separately pins independently proved decoder repairs. Genuine authored blanks and still-undecodable resources remain explicit.'),
        scope='These are identity/reference-data blockers, not a declaration that original client bytes are absent. Every known URL in the final numbered-reference retrieval manifest was retrieved and byte-verified before the full-source index join. Exact source drawing/key/clock gaps for already playable forms are separately recorded in the main roster.',pets=blockers)
    (OUT/'pet-number-blockers.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n')
    print(json.dumps(result['summary'],ensure_ascii=False))


if __name__=='__main__':main()
