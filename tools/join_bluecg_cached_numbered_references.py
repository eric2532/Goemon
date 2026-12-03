"""Join unresolved numbered pet references to the complete original-frame index."""
import argparse
from collections import defaultdict
import hashlib
from io import BytesIO
import json
from pathlib import Path
import re
import sqlite3
import sys
from PIL import Image, ImageSequence

ROOT=Path(__file__).resolve().parents[1]
SOURCE=ROOT.parent/'Magic Power'
OUT=ROOT/'build/Other Files/Asset Toolkit/Blue Cross Gate Pets'
sys.path.insert(0,str(SOURCE/'tools'))
import cg_assets as cg
from recover_pet_stat_matches import pixel_hash
from crossgate_pet_source_streams import apply_source_stream_extensions


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--prepare-only',action='store_true')
    args=parser.parse_args()
    manifest=json.loads((OUT/'pet-number-variant-manifest.json').read_text())
    conversions=json.loads((SOURCE/'research/pet-stats-remaining-20261030/chinese-names.json').read_text())
    def names(name):
        return {re.sub(r'[（(]檔次未明[）)]','',n).strip()for n in {name,*conversions.get(name,{}).values()}}
    inventory_path=OUT/'numbered-reference-cache-inventory.json'
    # Keep the evidence input stable after successful joins resolve a number.
    # Otherwise rebuilding this report would discard the proof that resolved it.
    prior_numbers={number for image in json.loads(inventory_path.read_text())['images']for number in image['pet_numbers']}if inventory_path.exists()else set()
    by_name=defaultdict(set)
    for row in manifest['records']:
        if row['status']!='blocked_source_art_mapping'and row['pet_number']not in prior_numbers:continue
        for name in names(row['name'])|names(row['published_name']):by_name[name].add(row['pet_number'])
    roots=[SOURCE/'research/pet-stats-expansion-20261030/reference-cache',SOURCE/'research/pet-stats-remaining-20261030/reference-cache',
        Path('/tmp/bluecg-profile-cache'),Path('/tmp/bluecg-pose-reference-cache'),Path('/tmp/ibluecg-cache')]
    caches={}
    for root in roots:
        if not root.exists():continue
        for path in root.iterdir():
            if path.is_file():caches.setdefault(hashlib.sha256(path.read_bytes()).hexdigest(),str(path.resolve()))
    references=[]
    for directory in ('pet-stats-expansion-20261030','pet-stats-remaining-20261030'):
        source=SOURCE/'research'/directory/'reference-images.json'
        for row in json.loads(source.read_text()):
            numbers=sorted({number for name in row['names']for alias in names(name)for number in by_name.get(alias,set())},key=int)
            if not numbers:continue
            reference=dict(url=row['image'],names=row['names'],pet_numbers=numbers,image_sha256=row['imageSha256'],manifest=str(source.resolve()),
                cache=caches.get(row['imageSha256']),reference_pin_status='archived_raw_sha256_verified',frame_signatures={},errors=[])
            if reference['cache']:
                raw=Path(reference['cache']).read_bytes()
                assert hashlib.sha256(raw).hexdigest()==reference['image_sha256']
                try:
                    with Image.open(BytesIO(raw))as image:
                        for frame,art in enumerate(ImageSequence.Iterator(image)):
                            value=pixel_hash(art)
                            if value:reference['frame_signatures'].setdefault(value,[]).append(frame)
                except Exception as error:reference['errors'].append(str(error))
            references.append(reference)
    resolved_path=OUT/'Declared File Resolution/resolution.json'
    if resolved_path.exists():
        for row in json.loads(resolved_path.read_text())['images']:
            assert row['fresh_api_sha1_match']and row['status']=='retrieved_newly_pinned'
            raw=Path(row['cache']).read_bytes()
            assert hashlib.sha256(raw).hexdigest()==row['image_sha256']
            assert hashlib.sha1(raw).hexdigest()==row['api_imageinfo']['sha1']
            reference=dict(url=row['url'],names=row['names'],pet_numbers=row['pet_numbers'],image_sha256=row['image_sha256'],
                manifest=str(resolved_path.resolve()),cache=row['cache'],reference_pin_status='fresh_exact_declared_filename_API_resolution',
                exact_declared_image_filename=row['exact_declared_image_filename'],frame_signatures={},errors=[])
            with Image.open(BytesIO(raw))as image:
                for frame,art in enumerate(ImageSequence.Iterator(image)):
                    value=pixel_hash(art)
                    if value:reference['frame_signatures'].setdefault(value,[]).append(frame)
            references.append(reference)
    rejected_path=OUT/'numbered-rejected-template-image-urls.json'
    if rejected_path.exists():
        for row in json.loads(rejected_path.read_text())['images']:
            assert row['cache']
            raw=Path(row['cache']).read_bytes()
            assert hashlib.sha1(raw).hexdigest()==row['image_sha1']
            assert hashlib.sha256(raw).hexdigest()==row['image_sha256']
            reference=dict(url=row['url'],names=sorted({pet['name']for pet in row['images']}),
                pet_numbers=sorted({pet['pet_number']for pet in row['images']},key=int),image_sha256=row['image_sha256'],
                manifest=str(rejected_path.resolve()),cache=row['cache'],reference_pin_status='archived_declared_filename_SHA1_verified',frame_signatures={},errors=[])
            with Image.open(BytesIO(raw))as image:
                for frame,art in enumerate(ImageSequence.Iterator(image)):
                    value=pixel_hash(art)
                    if value:reference['frame_signatures'].setdefault(value,[]).append(frame)
            references.append(reference)
    all_files_path=OUT/'numbered-all-declared-file-inventory.json'
    if all_files_path.exists():
        for row in json.loads(all_files_path.read_text())['images']:
            assert row['cache']
            raw=Path(row['cache']).read_bytes()
            assert hashlib.sha1(raw).hexdigest()==row['image_sha1']
            assert hashlib.sha256(raw).hexdigest()==row['image_sha256']
            reference=dict(url=row['url'],names=row['names'],pet_numbers=row['pet_numbers'],image_sha256=row['image_sha256'],
                manifest=str(all_files_path.resolve()),cache=row['cache'],reference_pin_status='archived_exact_declared_filename_SHA1_verified',
                exact_declared_filenames=row['exact_declared_filenames'],frame_signatures={},errors=[])
            with Image.open(BytesIO(raw))as image:
                for frame,art in enumerate(ImageSequence.Iterator(image)):
                    value=pixel_hash(art)
                    if value:reference['frame_signatures'].setdefault(value,[]).append(frame)
            references.append(reference)
    unique={r['url']:r for r in references};references=list(unique.values())
    inventory=dict(reference_urls=len(references),verified_cached_urls=sum(bool(r['frame_signatures'])for r in references),
        scope='Every archived image associated by exact names/explicit Chinese conversion with still-unmapped numbered pet records. Cached original bytes are located by pinned SHA256 across all five known cache roots, including byte-identical URLs.',images=references)
    inventory_path.write_text(json.dumps(inventory,ensure_ascii=False,indent=2)+'\n')
    print('NUMBERED_REFERENCE_INVENTORY',len(references),'cached',inventory['verified_cached_urls'],flush=True)
    if args.prepare_only:return
    scan=json.loads((OUT/'retrieved-reference-source-search.json').read_text())
    assert scan['complete'] and len(scan['processed_keys'])==12936
    source_overlays=apply_source_stream_extensions(cg)
    index=defaultdict(list)
    for reference in references:
        for value in reference['frame_signatures']:index[value].append(reference)
    db=sqlite3.connect(f"file:{OUT/'source-frame-pixel-hashes.sqlite'}?mode=ro",uri=True)
    source_signature=hashlib.sha256(json.dumps(scan['source_inputs'],sort_keys=True).encode()).hexdigest()
    assert db.execute('SELECT value FROM metadata WHERE name=?',('source_signature',)).fetchone()[0]==source_signature
    for filename,expected in scan['source_inputs'].items():
        path=Path(filename)
        actual=[path.stat().st_size,path.stat().st_mtime_ns]if isinstance(expected,list)else hashlib.sha256(path.read_bytes()).hexdigest()
        assert actual==expected,f'Original source changed after indexed decode: {filename}'
    overlay_manifest=ROOT/'tools/crossgate_pet_source_streams.json'
    overlay_sha256=hashlib.sha256(overlay_manifest.read_bytes()).hexdigest()
    overlay_record=db.execute('SELECT value FROM metadata WHERE name=?',('source_stream_overlay_sha256',)).fetchone()
    if overlay_record:assert overlay_record[0]==overlay_sha256
    candidates=defaultdict(list);rows_checked=0
    for token,ident,width,height,normal,mirror in db.execute('SELECT token,actor_id,width,height,normal,mirror FROM frames WHERE normal IS NOT NULL'):
        rows_checked+=1
        for digest,mirrored in ((normal,False),(mirror,True)):
            if digest is None:continue
            value=f'{width}x{height}:{digest.hex()}'
            if value in index:candidates[ident].append((token,value,mirrored))
    for packs in json.loads((OUT/'source-dimension-corrections.json').read_text())['forms'].values():
        for pack,records in packs.items():cg.graphic_dimensions().setdefault(pack,{}).update(records)
    entries=json.loads((SOURCE/'data/crossgate/catalog.json').read_text())['entries']
    matches=[];seen=set();coverage=defaultdict(list);reference_by_url={row['url']:row for row in references}
    for entry in entries:
        ident,key=entry['id'],entry['key']
        if ident not in candidates:continue
        tokens=defaultdict(list)
        for token,value,mirrored in candidates[ident]:tokens[token].append((value,mirrored))
        _,pack,clips=cg.actor(key)
        source_hashes={};source_errors=[]
        cached={row[0]:row[1:]for row in db.execute('SELECT token,width,height,normal,mirror,error FROM frames WHERE actor_id=?',(ident,))}
        for clip in clips:
            for number,frame in enumerate(clip['frames']):
                token=hashlib.sha256(repr((ident,pack,clip['high'],clip['palette'],clip['flags'],frame[0])).encode()).digest()
                assert token in cached,'Complete source index lacks an original frame token'
                width,height,normal_digest,mirror_digest,error=cached[token]
                if error:source_errors.append(dict(action=clip['action'],direction=clip['direction'],frame=number,graphic=frame[0],reason=error))
                for digest in (normal_digest,mirror_digest):
                    if digest:source_hashes[f'{width}x{height}:{digest.hex()}']=True
                if token not in tokens:continue
                pending=[(value,mirrored,[reference for reference in index[value]if (key,reference['url'])not in seen])
                    for value,mirrored in tokens[token]]
                pending=[item for item in pending if item[2]]
                if not pending:continue
                art,_,_=cg.frame_parts(key,clip['index'],number)
                normal=pixel_hash(art)
                for value,mirrored,pending_references in pending:
                    if not mirrored:assert normal==value
                    else:
                        from PIL import ImageOps
                        assert pixel_hash(ImageOps.mirror(art))==value
                    for reference in pending_references:
                        pair=(key,reference['url'])
                        if pair in seen:continue
                        seen.add(pair)
                        matches.append(dict(key=key,id=ident,clip=clip['index'],action=clip['action'],direction=clip['direction'],frame=number,
                            graphic=frame[0],mirrored=mirrored,pixel_hash=value,reference=reference['url'],reference_cache=reference['cache'],
                            reference_sha256=reference['image_sha256'],pet_numbers=reference['pet_numbers'],names=reference['names'],
                            original_source_pixels_redecoded=True))
        matched_urls={url for source_key,url in seen if source_key==key}
        for url in matched_urls:
            signatures=reference_by_url[url]['frame_signatures']
            matched=sum(value in source_hashes for value in signatures)
            coverage[url].append(dict(key=key,id=ident,all_reference_frame_pixels_present=matched==len(signatures),
                matched_reference_signatures=matched,reference_signatures=len(signatures),source_decode_gaps=source_errors,
                proof='Complete actor frame pool assembled from source-fingerprint-pinned original decoded SQLite rows; exact matching support frame redecoded from original bytes.'))
        print('NUMBERED_REFERENCE_MATCHED_ACTOR',key,'proofs',len(matches),flush=True)
    result=dict(complete=True,source_scan_complete=True,source_signature=source_signature,
        source_stream_overlay_sha256=overlay_sha256 if overlay_record else None,source_stream_overlays=source_overlays,
        inventory_sha256=hashlib.sha256(inventory_path.read_bytes()).hexdigest(),source_rows_checked=rows_checked,reference_urls=len(references),
        verified_cached_urls=inventory['verified_cached_urls'],matched_urls=len({r['reference']for r in matches}),matches=matches,
        images=[dict(image=url,image_sha256=reference_by_url[url]['image_sha256'],names=reference_by_url[url]['names'],
            pet_numbers=reference_by_url[url]['pet_numbers'],reference_cache=reference_by_url[url]['cache'],reference_raw_sha256_verified=True,
            reference_pin_status=reference_by_url[url]['reference_pin_status'],reference_manifest=reference_by_url[url]['manifest'],
            source_keys=rows)for url,rows in coverage.items()],
        scope='Exact cached GIF/source-frame RGBA or horizontal-mirror equality only. A match requires independent published pet identity and full-sequence/shared-pose disambiguation before selectable promotion; a nonmatch does not prove missing client bytes.')
    (OUT/'numbered-reference-source-joins.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n')
    print('NUMBERED_REFERENCE_JOIN_DONE',len(matches),'proofs',result['matched_urls'],'URLs',flush=True)


if __name__=='__main__':main()
