"""Retain exact numbered-pet source bindings before their playable packing step."""
import json
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'build/Other Files/Asset Toolkit/Blue Cross Gate Pets'


def main():
    joined=json.loads((OUT/'numbered-reference-source-joins.json').read_text())
    facts={row['pet_number']:row for row in json.loads((OUT/'pet-number-variant-manifest.json').read_text())['records']}
    declared=json.loads((OUT/'declared-image-confirmed-physical-candidates.json').read_text())['confirmed_physical_rows']
    selected={row['key']for row in declared}|{'puk2:62','ex:350','puk2:386','update-ex:1914'}
    images={key:[]for key in selected}
    for image in joined['images']:
        for actor in image['source_keys']:
            if actor['key']in selected and actor['all_reference_frame_pixels_present']:
                images[actor['key']].append(dict(image=image['image'],image_sha256=image['image_sha256'],
                    pet_numbers=image['pet_numbers'],names=image['names'],source_actor=actor,
                    pin_status=image['reference_pin_status'],reference_manifest=image['reference_manifest']))
    rows=[]
    for key,references in sorted(images.items()):
        assert references,key
        numbers={number for image in references for number in image['pet_numbers']}
        assert len(numbers)==1,(key,numbers)
        number=numbers.pop();fact=facts[number]
        rows.append(dict(key=key,id=references[0]['source_actor']['id'],label=fact['name'],pet_number=number,
            source_key=key,motion_key=key,base_form=key,pet_profile={field:fact[field]for field in
                ('name','published_name','pet_number','reference','page_id','revision','modified','fields','archived_source')},
            identity_evidence=dict(manifest='numbered-reference-source-joins.json',reference_images=references),
            source_binding_confirmed=True,packing_status='pending final source action preflight and labeled Goemon adaptations',
            original_noncombat_pet='无法战斗'in fact['fields'].get('其他',''),
            behavior_adaptation='Published source identity and source drawings are retained. Existing Goemon stats/skills and any absent combat-pose reuse are separate labeled adaptations.'))
    correspondence=OUT/'wolf-adult-head-body-correspondence.json'
    reviewed={str(row['pet_number']):row for row in json.loads(correspondence.read_text())['forms']}
    for number,key,ident in [('12037','v3:431',117521),('12038','puk2:393',117575)]:
        assert reviewed[number]['key']==key
        fact=facts[number]
        rows.append(dict(key=key,id=ident,label=fact['name'],pet_number=number,source_key=key,motion_key=key,base_form=key,
            pet_profile={field:fact[field]for field in ('name','published_name','pet_number','reference','page_id','revision','modified','fields','archived_source')},
            source_binding_confirmed=True,packing_status='pending original-client action/audio preflight',
            identity_evidence=dict(confirmation_type='primary_named_asset_id_plus_model_correspondence',reference_images=[],
                primary_named_asset_binding=dict(source='https://www.bluecg.net/forum.php?mod=viewthread&tid=222999',
                    model_id=ident,source_key=key,relationship='GM names/evolution-links this model from independently exact-bound Mini117568.',
                    model_correspondence_proof=str(correspondence.resolve()),full_reference_frame_pool_verified=False,
                    limitation='Published current GIF tail/forepaw/pose artwork differs from the original client. Partial no-stretch head/body correspondence is not full pixel equality.')),
            reference_fidelity='partial_reference_version',source_gaps=[dict(kind='reference_version',
                reason='Original client wolf is independently confirmed by primary named model/evolution relationship. Current published GIF has different tail/forepaw/poses; no redraw/stretch or exact full-GIF claim.')],
            behavior_adaptation='Existing Goemon native pet stats/equipped skills; source client drawings and clocks are preserved. Original server innate behavior remains unverified.'))
    assert len(rows)==79
    result=dict(confirmed_forms=rows,
        source_layout_aliases=[dict(key='puk3:883',alias_of='puk3:647',proof='dragon-883-vs-current-647-full-source-proof.json',
            note='All496originalRGBAframes, source origins, ordered timings and cues are identical. External palette0/2757 is inactive because every frame has the same embedded palette. No independently different pet form.')],
        scope='79independently numbered source bodies are absent from the2412baseline:77have unique complete reference-GIF coverage, and2original wolves use primary named model/evolution binding plus partial model correspondence with an explicit published-reference version gap.72are original mail/walk pets. Historical/weapon-layout alternatives and the fully proved883→647alias are already represented and are not new selections.')
    (OUT/'numbered-physical-source-confirmations.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n')
    print('Confirmed numbered physical bindings:',len(rows))


if __name__=='__main__':main()
