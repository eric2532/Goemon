"""Prepare newly identified original 精靈族 through the existing companion packer."""
import argparse
from collections import defaultdict
import hashlib
import json
import re
from pathlib import Path
import struct
import sys

from recover_bluecg_remaining_pets import provisional_profile, annotate_source_data, pack_family
from crossgate_pet_source_streams import apply_source_stream_extensions

ROOT=Path(__file__).resolve().parents[1]
SOURCE=ROOT.parent/'Magic Power'
REPORT=ROOT/'build/Other Files/Asset Toolkit/Blue Cross Gate Pets'
OUT=REPORT/'Category Review'


def write(path,value):
    path.write_text(json.dumps(value,ensure_ascii=False,indent=2)+'\n')


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--pack',action='store_true')
    args=parser.parse_args()
    sys.path.insert(0,str(SOURCE/'tools'))
    import cg_assets as cg
    import cg_sounds
    apply_source_stream_extensions(cg)
    config=json.loads((ROOT/'tools/crossgate_pet_families.json').read_text())
    for family in config['families']:
        for profile in family['variants']:
            for pack,corrections in profile.get('graphic_dimensions',{}).items():
                cg.graphic_dimensions().setdefault(pack,{}).update(corrections)
    # The original decoded RD header and complete RLE/palette independently prove this index typo.
    key='joy-ex:967';graphic=439105;pack=key.split(':')[0]
    record=cg.graphic_record(pack,graphic)
    source=cg.SOURCE/cg.GAME_PACKS[pack][1].replace('Info','').replace('info','')
    with source.open('rb') as stream:
        stream.seek(abs(record[1]));raw=stream.read(record[2])
    plain=cg.rc4(raw,cg.resource_keys()[raw[:2].hex()])
    assert plain[:2]==b'RD'
    size=struct.unpack_from('<II',plain,4)
    pixels,palette=cg.decode_graphic(raw,*size)
    assert len(pixels)==size[0]*size[1] and palette
    correction={pack:{str(graphic):dict(original=list(record[:7]),size=list(size),sha256=hashlib.sha256(raw).hexdigest())}}
    cg.graphic_dimensions().setdefault(pack,{}).update(correction[pack]);cg.graphic_data.cache_clear()
    write(OUT/'elf-original-header-dimension-proof.json',dict(key=key,graphic=graphic,correction=correction,
        proof='Unchanged original ciphertext, independently decoded RD width/height and complete RLE/palette. Original source index/bytes remain untouched.'))
    bank=json.loads((ROOT/'assets/characters/crossgate/guard_pets/motions.json').read_text())
    current={v['key']:v for v in bank['variants']}
    by_number={v['pet_number']:v for v in bank['variants'] if v.get('pet_number')}
    facts={row['pet_number']:row for row in json.loads((REPORT/'pet-number-variant-manifest.json').read_text())['records']}
    proof=json.loads((OUT/'elf-palette-correspondence.json').read_text())
    confirmed=[row for row in proof['matches'] if row['full_reference_coverage']]
    by_number_matches=defaultdict(list)
    for row in confirmed:
        for number in row['pet_numbers']:by_number_matches[number].append(row)
    selected={};metadata=[];ambiguous=[]
    for number,matches in by_number_matches.items():
        if number in by_number:continue
        keys={row['key'] for row in matches}
        if len(keys)!=1:
            ambiguous.append(dict(pet_number=number,source_keys=sorted(keys),
                note='Existing Lucario forms remain available; the numbered variant binding is ambiguous.'))
            continue
        key=next(iter(keys))
        if key in current:
            metadata.append(dict(key=key,pet_number=number,pet_profile={k:facts[number][k] for k in (
                'name','published_name','pet_number','reference','page_id','revision','modified','fields','archived_source')}))
        else:
            selected.setdefault(key,[]).extend(matches)
    exact_files=json.loads((REPORT/'numbered-all-declared-file-inventory.json').read_text())['images']
    linked_numbers=defaultdict(set)
    for row in exact_files:
        linked_numbers[row.get('image_sha256')].update(row.get('pet_numbers',[]))
    source_pet_data=json.loads((SOURCE/'godot/assets/exploration/pet-data.json').read_text())
    manual={key:row for key,row in current.items() if 'body'in row}
    ready=[];blocked=[];shared=[]
    pixel_world=1.4*float(re.search(r'const GOEMON_HEIGHT=([\d.]+)',(ROOT/'scripts/character_proportions.gd').read_text())[1])/78
    for key,references in selected.items():
        numbers={number for row in references for number in row['pet_numbers']}
        primary=min(numbers,key=int)
        all_numbers=numbers|{number for row in references for number in linked_numbers[row['image_sha256']] if number in facts and number not in by_number}
        fact=facts[primary]
        row=dict(id=cg.actor(key)[0],key=key,source_key=key,name=fact['name'],names=[fact['name']],
            group=key.split(':')[0],category='精靈族',pet_number=primary,
            pet_profile={k:fact[k] for k in ('name','published_name','pet_number','reference','page_id','revision','modified','fields','archived_source')},
            confirmation='Every reference frame has exact source silhouette and bounded palette/dither correspondence; original client colours retained, not exact GIF RGBA.',
            evidence=dict(manifest='Category Review/elf-palette-correspondence.json',references=references))
        if key=='joy-ex:967':row['graphic_dimensions']=correction
        if key=='puk3:538':row['idle_direction_fallbacks']={'3':dict(source_direction=4,
            reason='Original actor has seven idle headers; direction3 is absent. Adjacent original direction4 is reused without mirroring/redrawing; all movement/attack/cast/hurt/guard/defeat directions remain original.')}
        try:
            profile=provisional_profile(row,cg,cg_sounds,manual,pixel_world)
            annotate_source_data(profile,source_pet_data)
            ready.append(profile)
            for number in sorted(all_numbers-{primary},key=int):
                other=facts[number]
                shared.append(dict(key=key+'#pet-'+number,id=profile['id'],base_form=key,source_key=key,motion_key=key,
                    label=other['name'],pet_number=number,pet_profile={k:other[k]for k in (
                        'name','published_name','pet_number','reference','page_id','revision','modified','fields','archived_source')},
                    proof='Same independently declared source reference image; shared original source frames/body/scale.',
                    **{field:profile[field]for field in ('body','visual_scale','xl','ground_shift')}))
            print('ELF_READY',key,fact['name'],sorted(all_numbers),flush=True)
        except (ValueError,AssertionError,KeyError) as error:
            blocked.append(dict(key=key,pet_numbers=sorted(all_numbers),error=str(error)))
            print('ELF_BLOCKED',key,str(error),flush=True)
    result=dict(current_forms=len(bank['variants']),physical=ready,shared=shared,metadata=metadata,
        ambiguous=ambiguous,blocked=blocked,source_proof_sha256=hashlib.sha256((OUT/'elf-palette-correspondence.json').read_bytes()).hexdigest())
    write(OUT/'elf-prepared-batch.json',result)
    if args.pack:
        assert not blocked,blocked
        families=[]
        for start in range(0,len(ready),24):
            folder='bluecg_elf_recovery_%03d'%(start//24+1);rows=ready[start:start+24]
            pack_family(SOURCE,folder,rows,legacy_contacts=False)
            families.append(dict(name='精靈族 recovered source',folder=folder,variants=rows,legacy_contacts=False,cue_limit=20,indexed_source=True))
        result['families']=families;write(OUT/'elf-prepared-batch.json',result)
    print('ELF_BATCH_PREPARED physical',len(ready),'shared',len(shared),'existing_metadata',len(metadata),'blocked',len(blocked),flush=True)


if __name__=='__main__':main()
