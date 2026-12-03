"""Search every original actor frame for newly retrieved, byte-pinned references."""
import argparse
from collections import defaultdict,deque
from concurrent.futures import ProcessPoolExecutor
import hashlib
from itertools import groupby
import json
from multiprocessing import get_context
from pathlib import Path
import sqlite3
import sys
import time
from PIL import ImageOps

ROOT=Path(__file__).resolve().parents[1]
SOURCE=ROOT.parent/'Magic Power'
OUT=ROOT/'build/Other Files/Asset Toolkit/Blue Cross Gate Pets'
sys.path.insert(0,str(SOURCE/'tools'))
import cg_assets as cg
from recover_pet_stat_matches import pixel_hash


def init_decoder(corrections,references):
    global reference_index
    reference_index=references
    for pack,records in corrections.items():cg.graphic_dimensions().setdefault(pack,{}).update(records)
    cg.graphic_data.cache_clear()


def decode_group(entries,cached):
    """Read-only workers return one actor-ID group; only the parent owns storage."""
    cache=dict(cached);inserts=[];matches=[];failures=[];seen=set();logical=decoded=0
    for entry in entries:
        ident,key=entry['id'],entry['key']
        try:_,pack,clips=cg.actor(key)
        except(ValueError,OSError,IndexError)as error:
            failures.append(dict(key=key,id=ident,reason=str(error)));continue
        for clip in clips:
            for number,frame in enumerate(clip['frames']):
                logical+=1
                token=hashlib.sha256(repr((ident,pack,clip['high'],clip['palette'],clip['flags'],frame[0])).encode()).digest()
                if token not in cache:
                    width=height=0;normal=mirror=None;error=None
                    try:
                        art,_,_=cg.frame_parts(key,clip['index'],number);decoded+=1
                        value=pixel_hash(art)
                        if value:
                            dimensions,sha=value.split(':');width,height=map(int,dimensions.split('x'));normal=bytes.fromhex(sha)
                            mirror=bytes.fromhex(pixel_hash(ImageOps.mirror(art)).split(':')[1])
                    except(ValueError,OSError,IndexError)as problem:error=str(problem)
                    cache[token]=(width,height,normal,mirror,error)
                    inserts.append((token,ident,width,height,normal,mirror,error))
                width,height,normal,mirror,error=cache[token]
                if error:
                    failures.append(dict(key=key,id=ident,action=clip['action'],direction=clip['direction'],frame=number,graphic=frame[0],reason=error));continue
                for digest,mirrored in ((normal,False),(mirror,True)):
                    if digest is None:continue
                    value=f'{width}x{height}:{digest.hex()}'
                    for reference,reference_frames in reference_index.get(value,[]):
                        match_token=(key,reference['url'])
                        if match_token in seen:continue
                        seen.add(match_token)
                        matches.append(dict(key=key,id=ident,clip=clip['index'],action=clip['action'],direction=clip['direction'],frame=number,graphic=frame[0],
                            mirrored=mirrored,pixel_hash=value,reference=reference['url'],reference_frames=reference_frames,names=reference['names'],
                            reference_raw_sha256=reference['retrieved_sha256'],reference_cache=reference['cache']))
    return dict(keys=[row['key']for row in entries],logical=logical,decoded=decoded,inserts=inserts,matches=matches,failures=failures)


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--workers',type=int,choices=[1,2],default=1)
    args=parser.parse_args()
    inventory_path=OUT/'retrieved-reference-signature-inventory.json'
    inventory=json.loads(inventory_path.read_text())
    references=[row for row in inventory['images']if not row['source_matches']]
    index=defaultdict(list)
    for row in references:
        assert hashlib.sha256(Path(row['cache']).read_bytes()).hexdigest()==row['retrieved_sha256']
        for value,frames in row['frame_signatures'].items():index[value].append((row,frames))
    catalog_path=SOURCE/'data/crossgate/catalog.json'
    entries=json.loads(catalog_path.read_text())['entries']
    assert [row['id']for row in entries]==sorted(row['id']for row in entries)
    correction_path=OUT/'source-dimension-corrections.json'
    if correction_path.exists():
        for packs in json.loads(correction_path.read_text())['forms'].values():
            for pack,records in packs.items():cg.graphic_dimensions().setdefault(pack,{}).update(records)
    source_state={}
    for path in [catalog_path,SOURCE/'tools/cg_assets.py',SOURCE/'data/crossgate/resource-keys.json',SOURCE/'data/crossgate/resource-streams.json',
                 SOURCE/'data/crossgate/graphic-dimensions.json',SOURCE/'data/crossgate/graphic-locations.json',correction_path]:
        if path.exists():source_state[str(path.resolve())]=hashlib.sha256(path.read_bytes()).hexdigest()
    for pack in cg.GAME_PACKS.values():
        for name in pack[1:]:
            path=cg.SOURCE/name
            if path.exists():source_state[str(path.resolve())]=[path.stat().st_size,path.stat().st_mtime_ns]
    cache_signature=hashlib.sha256(json.dumps(source_state,sort_keys=True).encode()).hexdigest()
    database=sqlite3.connect(OUT/'source-frame-pixel-hashes.sqlite')
    database.execute('PRAGMA journal_mode=WAL');database.execute('PRAGMA synchronous=NORMAL')
    database.execute('CREATE TABLE IF NOT EXISTS metadata(name TEXT PRIMARY KEY,value TEXT)')
    prior=database.execute('SELECT value FROM metadata WHERE name=?',('source_signature',)).fetchone()
    if prior and prior[0]!=cache_signature:raise ValueError('Original source inputs changed; archive/rebuild the derived pixel-hash database explicitly.')
    database.execute('INSERT OR REPLACE INTO metadata VALUES (?,?)',('source_signature',cache_signature))
    database.execute('CREATE TABLE IF NOT EXISTS frames(token BLOB PRIMARY KEY,actor_id INTEGER,width INTEGER,height INTEGER,normal BLOB,mirror BLOB,error TEXT)')
    database.execute('CREATE INDEX IF NOT EXISTS frames_actor_id ON frames(actor_id)');database.commit()
    input_signature=hashlib.sha256(json.dumps(dict(source=cache_signature,references=references),sort_keys=True).encode()).hexdigest()
    target=OUT/'retrieved-reference-source-search.json'
    previous=json.loads(target.read_text())if target.exists()else{}
    if previous.get('input_sha256')!=input_signature:previous={}
    processed=set(previous.get('processed_keys',[]));matches=previous.get('matches',[]);failures=previous.get('source_failures',[])
    seen_matches={(row['key'],row['reference'])for row in matches};logical=previous.get('logical_frames_checked',0)
    decoded=0;started=time.time();last_published=len(processed)
    def publish():
        database.commit()
        result=dict(input_sha256=input_signature,source_inputs=source_state,source_cache=database.execute('PRAGMA database_list').fetchone()[2],
            reference_urls=len(references),raw_records=len(entries),processed_keys=sorted(processed),logical_frames_checked=logical,
            unique_frames_decoded_this_run=decoded,matches=matches,source_failures=failures,complete=len(processed)==len(entries),
            scope='Every action/direction/frame of ALL12936original records, including selected, nonselected, partial and idle-only actors. Newly retrieved bytes are verified against archived SHA256. Exact cropped RGBA/mirror matches only; source decoder gaps remain explicit. Derived pixel hashes persist by source fingerprint for repeatable future joins.')
        temporary=target.with_suffix('.tmp');temporary.write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n');temporary.replace(target)
    print('RETRIEVED_REFERENCE_SCAN',len(references),'URLs',len(index),'signatures',len(entries),'actors','workers',args.workers,flush=True)
    groups=iter([pending for _,rows in groupby(entries,key=lambda row:row['id'])
                 if (pending:=[row for row in rows if row['key']not in processed])])
    def cached_group(group):
        return {token:(width,height,normal,mirror,error)for token,width,height,normal,mirror,error in database.execute(
            'SELECT token,width,height,normal,mirror,error FROM frames WHERE actor_id=?',(group[0]['id'],))}
    def collect(result):
        nonlocal logical,decoded,last_published
        database.executemany('INSERT INTO frames VALUES (?,?,?,?,?,?,?)',result['inserts'])
        database.commit()  # A key is never checkpointed before its hashes are durable.
        processed.update(result['keys']);logical+=result['logical'];decoded+=result['decoded'];failures.extend(result['failures'])
        for proof in result['matches']:
            token=(proof['key'],proof['reference'])
            if token in seen_matches:continue
            seen_matches.add(token);matches.append(proof)
            print('EXACT_RETRIEVED_REFERENCE_MATCH',json.dumps(proof,ensure_ascii=False),flush=True)
        if len(processed)-last_published>=100:
            publish();last_published=len(processed)
            print('RETRIEVED_REFERENCE_PROGRESS',len(processed),'/',len(entries),'frames',logical,'decoded',decoded,'matches',len(matches),'seconds',round(time.time()-started,1),flush=True)
    try:
        if args.workers==1:
            init_decoder(cg.graphic_dimensions(),index)
            for group in groups:collect(decode_group(group,cached_group(group)))
        else:
            with ProcessPoolExecutor(max_workers=2,mp_context=get_context('spawn'),initializer=init_decoder,initargs=(cg.graphic_dimensions(),index))as pool:
                pending=deque()
                def submit_next():
                    group=next(groups,None)
                    if group is not None:pending.append(pool.submit(decode_group,group,cached_group(group)))
                submit_next();submit_next()
                while pending:collect(pending.popleft().result());submit_next()
    except KeyboardInterrupt:
        publish();raise
    publish();database.close();print('RETRIEVED_REFERENCE_DONE',len(processed),'frames',logical,'matches',len(matches),flush=True)


if __name__=='__main__':main()
