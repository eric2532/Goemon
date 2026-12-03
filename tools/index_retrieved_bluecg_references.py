"""Inventory retrieved GIF signatures and exact byte joins to preserved source proofs."""
from collections import defaultdict
import hashlib
from io import BytesIO
import json
from pathlib import Path
import sys

from PIL import Image, ImageOps, ImageSequence

ROOT=Path(__file__).resolve().parents[1]
SOURCE=ROOT.parent/'Magic Power'
OUT=ROOT/'build/Other Files/Asset Toolkit/Blue Cross Gate Pets'
sys.path.insert(0,str(SOURCE/'tools'))
import cg_assets as cg
from recover_pet_stat_matches import pixel_hash


def main():
    source_index=defaultdict(list)
    manifests=[SOURCE/'research/pet-stat-image-evidence.json',
               SOURCE/'research/pet-stats-expansion-20261030/matches.json',
               SOURCE/'research/pet-stats-remaining-20261030/matches.json']
    inputs={}
    for path in manifests:
        inputs[str(path)]=hashlib.sha256(path.read_bytes()).hexdigest()
        for row in json.loads(path.read_text())['images']:
            for match in row['matches']:
                for proof in [match]+match.get('supportingProofs',[]):
                    digest=proof.get('pixelHash',row.get('pixelHash'))
                    if digest:source_index[digest].append(dict(proof,source_manifest=str(path),source_image=row['image'],source_pixel_hash=digest))
    raw_path=OUT/'unmapped-reference-source-search.json'
    inputs[str(raw_path)]=hashlib.sha256(raw_path.read_bytes()).hexdigest()
    for row in json.loads(raw_path.read_text())['matches']:
        source_index[row['pixel_hash']].append(dict(row,source_manifest=str(raw_path),source_pixel_hash=row['pixel_hash']))
    retrieval=json.loads((OUT/'public-reference-retrieval.json').read_text())
    result=[];verified={};gaps=[]
    for row in retrieval['images']:
        record={key:row[key]for key in ['url','names','status','expected_sha256','retrieved_sha256']}
        record['source_matches']=[]
        if row['status'].startswith('retrieved'):
            cache=Path(row['cache']);raw=cache.read_bytes();assert hashlib.sha256(raw).hexdigest()==row['image_sha256']
            signatures=defaultdict(list)
            with Image.open(BytesIO(raw))as image:
                for frame,art in enumerate(ImageSequence.Iterator(image)):
                    digest=pixel_hash(art)
                    if digest:signatures[digest].append(frame)
            record.update(cache=str(cache),reference_raw_sha256_verified=True,frame_signatures=dict(signatures))
            matches={}
            for digest,frames in signatures.items():
                for proof in source_index.get(digest,[]):
                    token=(proof['key'],proof['clip'],proof['frame'],proof.get('mirrored',False),digest)
                    if token not in verified:
                        try:
                            image,_,_=cg.frame_parts(proof['key'],proof['clip'],proof['frame'])
                            if proof.get('mirrored'):image=ImageOps.mirror(image)
                            verified[token]=pixel_hash(image)==digest
                            if not verified[token]:gaps.append(dict(key=proof['key'],clip=proof['clip'],frame=proof['frame'],error='Preserved proof differs from decoded current original pixels'))
                        except(ValueError,OSError,IndexError)as error:
                            verified[token]=False;gaps.append(dict(key=proof['key'],clip=proof['clip'],frame=proof['frame'],error=str(error)))
                    if verified[token]:matches[(proof['key'],digest)]=dict(proof,reference_frames=frames,decoded_original_pixels_reverified=True)
            record['source_matches']=list(matches.values())
        result.append(record)
        print('FRESH_REFERENCE_JOIN',len(result),row['names'],len(record['source_matches']),flush=True)
    output={'scope':'Every retrieved raw GIF is SHA256 rechecked. Exact cropped visible RGBA signatures join preserved curated/raw source proofs; every joined source frame is decoded again. This is not an exhaustive new scan of every source frame.','input_sha256':inputs,'preserved_source_signatures':len(source_index),'images':result,'source_proof_gaps':gaps}
    (OUT/'retrieved-reference-signature-inventory.json').write_text(json.dumps(output,ensure_ascii=False,indent=2)+'\n')
    print('REFERENCE_INVENTORY_COMPLETE',len(result),'joined',sum(bool(r['source_matches'])for r in result),'sourcegaps',len(gaps),flush=True)


if __name__=='__main__':main()
