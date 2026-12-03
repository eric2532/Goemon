"""Match cached pet references against all nonselected raw records, without downloads."""
from collections import defaultdict
import hashlib
from io import BytesIO
import json
from pathlib import Path
import re
import sys
import time
from PIL import Image,ImageOps,ImageSequence

ROOT=Path(__file__).resolve().parents[1]
SOURCE=ROOT.parent/'Magic Power'
OUT=ROOT/'build/Other Files/Asset Toolkit/Blue Cross Gate Pets'
sys.path.insert(0,str(SOURCE/'tools'))
import cg_assets as cg
from recover_pet_stat_matches import pixel_hash


def main():
    names={row['name']for row in json.loads((OUT/'reference-species-appendix.json').read_text())['species']if row['status']=='reference_only_unmapped'}
    paths=[SOURCE/'research/pet-stats-expansion-20261030/reference-images.json',SOURCE/'research/pet-stats-remaining-20261030/reference-images.json']
    caches=[SOURCE/'research/pet-stats-expansion-20261030/reference-cache',SOURCE/'research/pet-stats-remaining-20261030/reference-cache',Path('/tmp/bluecg-profile-cache'),Path('/tmp/bluecg-pose-reference-cache'),Path('/tmp/ibluecg-cache')]
    refs=[];seen_refs=set();index=defaultdict(list);coverage=[]
    for path in paths:
        for original in json.loads(path.read_text()):
            selected=sorted(names&{re.sub(r'[（(]檔次未明[）)]','',name).strip()for name in original['names']})
            if not selected:continue
            token=(original['image'],original.get('imageSha256'),original.get('imageSha1'))
            if token in seen_refs:continue
            seen_refs.add(token);row=dict(original,unmapped_names=selected,manifest=str(path.resolve()));raw=None;located=None;errors=[]
            filename=hashlib.sha256(row['image'].encode()).hexdigest()
            for cache in caches:
                candidate=cache/filename
                if not candidate.exists():continue
                data=candidate.read_bytes()
                if row.get('imageSha256')and hashlib.sha256(data).hexdigest()!=row['imageSha256']:errors.append(str(candidate)+': SHA256 differs');continue
                if row.get('imageSha1')and hashlib.sha1(data).hexdigest()!=row['imageSha1']:errors.append(str(candidate)+': SHA1 differs');continue
                raw=data;located=str(candidate.resolve());break
            hashes={}
            if raw is not None:
                try:
                    with Image.open(BytesIO(raw))as image:
                        for frame,art in enumerate(ImageSequence.Iterator(image)):
                            value=pixel_hash(art)
                            if value:hashes.setdefault(value,frame)
                except Exception as error:errors.append(str(error))
            at=len(refs);refs.append(row)
            for value,frame in hashes.items():index[value].append((at,frame))
            coverage.append(dict(image=row['image'],names=selected,cache=located,image_sha256=hashlib.sha256(raw).hexdigest()if raw else None,frame_signatures=len(hashes),errors=errors,reference_errors=row.get('errors',[])))
    available_names={name for row in coverage if row['frame_signatures']for name in row['names']}
    (OUT/'unmapped-reference-cache-coverage.json').write_text(json.dumps(dict(reference_names=len(names),names_with_cached_signatures=len(available_names),names_without_cached_signature=sorted(names-available_names),images=coverage,method='Local cached bytes only; archived SHA256/SHA1 checked before deriving exact cropped RGBA hashes. No network request.'),ensure_ascii=False,indent=2)+'\n')
    selected={row['key']for row in json.loads((SOURCE/'godot/assets/exploration/pets.json').read_text())['pets']}
    raw_catalog=json.loads((SOURCE/'data/crossgate/catalog.json').read_text())['entries']
    entries=[row for row in raw_catalog if row['key']not in selected]
    signature=digest=(hashlib.sha256(json.dumps(dict(keys=[row['key']for row in entries],references=coverage),sort_keys=True).encode()).hexdigest())
    target=OUT/'unmapped-reference-source-search.json';previous=json.loads(target.read_text())if target.exists()else{}
    if previous.get('input_sha256')!=signature:previous={}
    processed=set(previous.get('processed_keys',[]));matches=previous.get('matches',[]);failures=previous.get('source_failures',[]);frame_cache={};scanned=previous.get('logical_frames_checked',0);decoded=0;started=time.time();cached_ident=None
    assert [row['id']for row in entries]==sorted(row['id']for row in entries),'Bounded frame cache requires ID-sorted source records'
    def publish():
        result=dict(input_sha256=signature,raw_records=len(raw_catalog),nonselected_records=len(entries),processed_keys=sorted(processed),logical_frames_checked=scanned,unique_native_frames_decoded_this_run=decoded,
                    reference_names=len(names),names_with_cached_signatures=len(available_names),matches=matches,source_failures=failures,
                    complete=len(processed)==len(entries),scope='Every available action/direction/frame of raw source records outside pets.json, including idle-only and partial records. Exact cached-reference RGBA matches only. Missing source keys/bytes are recorded; a nonmatch does not prove a species is absent.')
        temporary=target.with_suffix('.tmp');temporary.write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n');temporary.replace(target)
    print('REFERENCE_CACHE names',len(names),'available',len(available_names),'images',len(refs),'signatures',len(index),'raw records',len(entries),flush=True)
    for ordinal,entry in enumerate(entries):
        key=entry['key']
        if key in processed:continue
        try:ident,pack,clips=cg.actor(key)
        except(ValueError,OSError)as error:failures.append(dict(key=key,reason=str(error)));processed.add(key);continue
        # No earlier ID is revisited. Keep duplicate-row reuse, without retaining
        # millions of no-longer-reachable hashes for the rest of the scan.
        if ident!=cached_ident:frame_cache.clear();cached_ident=ident
        for clip in clips:
            for number,frame in enumerate(clip['frames']):
                # Matching deliberately ignores anchors; a repeated graphic with
                # a different frame offset has the same exact reference pixels.
                scanned+=1;token=(ident,pack,clip['high'],clip['palette'],clip['flags'],frame[0])
                if token not in frame_cache:
                    try:
                        art,_,_=cg.frame_parts(key,clip['index'],number);decoded+=1
                        frame_cache[token]=[(pixel_hash(art),False),(pixel_hash(ImageOps.mirror(art)),True)]
                    except(ValueError,OSError,IndexError)as error:
                        frame_cache[token]=[];failures.append(dict(key=key,id=ident,action=clip['action'],direction=clip['direction'],frame=number,graphic=frame[0],reason=str(error)))
                for value,mirrored in frame_cache[token]:
                    for ref,wiki_frame in index.get(value,[]):
                        proof=dict(key=key,id=ident,clip=clip['index'],action=clip['action'],direction=clip['direction'],frame=number,graphic=frame[0],mirrored=mirrored,pixel_hash=value,
                                   reference=refs[ref]['image'],reference_frame=wiki_frame,names=refs[ref]['unmapped_names'],reference_manifest=refs[ref]['manifest'],reference_errors=refs[ref].get('errors',[]))
                        match_token=(key,ref)
                        if not any(row['key']==key and row['reference']==proof['reference']for row in matches):matches.append(proof);print('EXACT_UNMAPPED_MATCH',json.dumps(proof,ensure_ascii=False),flush=True)
        processed.add(key)
        if len(processed)%100==0:
            publish();print('RAW_REFERENCE_PROGRESS',len(processed),'/',len(entries),'frames',scanned,'decoded',decoded,'matches',len(matches),'seconds',round(time.time()-started,1),flush=True)
    publish();print('RAW_REFERENCE_DONE',len(processed),'frames',scanned,'matches',len(matches),'source_failures',len(failures),flush=True)


if __name__=='__main__':main()
