"""Augment only failed frame-hash tokens after independently proved decoder repairs."""
from collections import defaultdict
import hashlib
import json
from pathlib import Path
import sqlite3
import sys
from PIL import ImageOps

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'build/Other Files/Asset Toolkit/Blue Cross Gate Pets'
SOURCE=ROOT.parent/'Magic Power'
sys.path.insert(0,str(SOURCE/'tools'))
import cg_assets as cg
from recover_pet_stat_matches import pixel_hash
from crossgate_pet_source_streams import apply_source_stream_extensions


def main():
    scan_path=OUT/'retrieved-reference-source-search.json'
    scan=json.loads(scan_path.read_text());assert scan['complete']
    manifest=ROOT/'tools/crossgate_pet_source_streams.json'
    extension=apply_source_stream_extensions(cg)
    for packs in json.loads((OUT/'source-dimension-corrections.json').read_text())['forms'].values():
        for pack,records in packs.items():cg.graphic_dimensions().setdefault(pack,{}).update(records)
    candidate_path=OUT/'db03-extension-independent-frame-candidates.json'
    candidates=json.loads(candidate_path.read_text())['frames']
    affected={(row['pack'],row['graphic'])for row in candidates}
    db=sqlite3.connect(OUT/'source-frame-pixel-hashes.sqlite')
    assert db.execute('SELECT value FROM metadata WHERE name=?',('source_signature',)).fetchone()[0]==hashlib.sha256(json.dumps(scan['source_inputs'],sort_keys=True).encode()).hexdigest()
    by_key=defaultdict(list)
    for row in scan['source_failures']:
        if (row['key'].rsplit(':',1)[0],row.get('graphic'))in affected:by_key[row['key']].append(row)
    repaired=[];remaining=[];seen={};reference_tokens={};already=0
    for key,failures in by_key.items():
        ident,pack,clips=cg.actor(key)
        for failure in failures:
            matches=[clip for clip in clips if clip['action']==failure['action']and clip['direction']==failure['direction']
                and failure['frame']<len(clip['frames'])and clip['frames'][failure['frame']][0]==failure['graphic']]
            assert matches,(key,failure)
            for clip in matches:
                token=hashlib.sha256(repr((ident,pack,clip['high'],clip['palette'],clip['flags'],failure['graphic'])).encode()).digest()
                reference_tokens[key,clip['index'],failure['frame']]=token
                if token in seen:continue
                old=db.execute('SELECT width,height,normal,mirror,error FROM frames WHERE token=?',(token,)).fetchone()
                assert old is not None
                try:
                    art,_,_=cg.frame_parts(key,clip['index'],failure['frame'])
                    normal=pixel_hash(art);mirror=pixel_hash(ImageOps.mirror(art));assert normal and mirror
                    dimensions,digest=normal.split(':');width,height=map(int,dimensions.split('x'))
                    values=(width,height,bytes.fromhex(digest),bytes.fromhex(mirror.split(':')[1]))
                    if old[4]is None:
                        assert old[:4]==values
                        already+=1;seen[token]=True;continue
                    assert old[4]==failure['reason'],(key,old[4],failure['reason'])
                    db.execute('UPDATE frames SET width=?,height=?,normal=?,mirror=?,error=NULL WHERE token=? AND error=?',(*values,token,old[4]))
                    repaired.append(dict(token=token.hex(),key=key,id=ident,clip=clip['index'],action=clip['action'],direction=clip['direction'],
                        frame=failure['frame'],graphic=failure['graphic'],prior_error=old[4],normal=normal,mirrored=mirror))
                    seen[token]=True
                except(ValueError,OSError,IndexError)as error:
                    remaining.append(dict(key=key,graphic=failure['graphic'],error=str(error)));seen[token]=False
    proof=dict(source_scan_sha256=hashlib.sha256(scan_path.read_bytes()).hexdigest(),
        source_extension_manifest=str(manifest),source_extension_manifest_sha256=hashlib.sha256(manifest.read_bytes()).hexdigest(),
        extension_module_sha256=hashlib.sha256((ROOT/'tools/crossgate_pet_source_streams.py').read_bytes()).hexdigest(),
        candidate_list_sha256=hashlib.sha256(candidate_path.read_bytes()).hexdigest(),extensions=extension,
        changed_tokens=len(repaired),already_repaired_tokens=already,affected_failure_references=len(reference_tokens),
        successfully_repaired_failure_references=sum(seen.get(token,False)for token in reference_tokens.values()),
        repaired=repaired,remaining=remaining,scope='Only previously failed source tokens in the136 independently validated db03 candidate graphics may change. Successful original hashes and original source bytes are untouched; original failure records remain retained as historical evidence. A source-method overlay is recorded separately from the immutable source fingerprint.')
    target=OUT/'source-frame-index-repair-delta.json'
    if target.exists():
        prior=json.loads(target.read_text())
        if prior['source_extension_manifest_sha256']==proof['source_extension_manifest_sha256']and prior['source_scan_sha256']==proof['source_scan_sha256']:
            cumulative={row['token']:row for row in prior['repaired']+repaired}
            proof['current_run_changed_tokens']=len(repaired)
            proof['changed_tokens']=len(cumulative)
            proof['repaired']=list(cumulative.values())
    db.execute('INSERT OR REPLACE INTO metadata VALUES (?,?)',('source_stream_overlay_sha256',proof['source_extension_manifest_sha256']))
    db.commit()
    target.write_text(json.dumps(proof,ensure_ascii=False,indent=2)+'\n')
    print(json.dumps({key:proof[key]for key in ('changed_tokens','already_repaired_tokens','affected_failure_references','successfully_repaired_failure_references')})+' remaining='+str(len(remaining)))


if __name__=='__main__':main()
