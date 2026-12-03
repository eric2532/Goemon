"""Retrieve only existing small public pet-image URLs; preserve and report byte pins."""
import concurrent.futures
import datetime
import hashlib
from io import BytesIO
import json
from pathlib import Path
import urllib.parse
import urllib.request

from PIL import Image, ImageSequence

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'build/Other Files/Asset Toolkit/Blue Cross Gate Pets'
SOURCE=ROOT.parent/'Magic Power'
CACHE=Path('/tmp/bluecg-profile-cache')
MAX_BYTES=2*1024*1024


def inputs():
    pins={}; records={}
    for folder in ['pet-stats-expansion-20261030','pet-stats-remaining-20261030']:
        manifest=SOURCE/'research'/folder/'reference-images.json'
        for row in json.loads(manifest.read_text()):
            if row.get('imageSha256'):pins.setdefault(row['image'],set()).add(row['imageSha256'])
    data=json.loads((OUT/'unmapped-reference-cache-coverage.json').read_text())
    for row in data['missing_signature_name_details']:
        for image in row['images']:
            url=image['url'];records.setdefault(url,{'url':url,'names':set(),'reasons':set()})['names'].add(row['name'])
            records[url]['reasons'].add('Missing cached signature')
    seq=json.loads((OUT/'pet-number-reference-sequence-verification.json').read_text())
    for row in seq['images']:
        if 'error' not in row:continue
        url=row['image'];pins.setdefault(url,set()).add(row['image_sha256'])
        record=records.setdefault(url,{'url':url,'names':set(),'reasons':set()})
        record['names'].update(row.get('names',[]));record['reasons'].add('Missing ambiguous-reference raw bytes')
    for url,row in records.items():
        row['names']=sorted(row['names']);row['reasons']=sorted(row['reasons']);row['expected_sha256']=sorted(pins.get(url,set()))
    return list(records.values())


def retrieve(row):
    record=dict(row);url=row['url']
    assert urllib.parse.urlparse(url).hostname in {'ibluecg.com','cdn.gamerch.com','patchwiki.biligame.com'},url
    try:
        request=urllib.request.Request(url,headers={'User-Agent':'Mozilla/5.0','Accept':'image/gif,image/png,image/*;q=0.8'})
        with urllib.request.urlopen(request,timeout=25) as response:
            length=response.headers.get('Content-Length')
            if length and int(length)>MAX_BYTES:raise ValueError('Reference exceeds small-image byte limit')
            raw=response.read(MAX_BYTES+1)
            if len(raw)>MAX_BYTES:raise ValueError('Reference exceeds small-image byte limit')
            record.update(http_status=response.status,final_url=response.url,content_type=response.headers.get('Content-Type'),bytes=len(raw))
        digest=hashlib.sha256(raw).hexdigest();record['retrieved_sha256']=digest
        if row['expected_sha256'] and digest not in row['expected_sha256']:
            rejected=OUT/'Rejected Reference Bytes';rejected.mkdir(exist_ok=True)
            rejected_path=rejected/(hashlib.sha256(url.encode()).hexdigest()+'-'+digest)
            if not rejected_path.exists():rejected_path.write_bytes(raw)
            record.update(status='changed_bytes_rejected',rejected_path=str(rejected_path),error='Retrieved bytes differ from every archived SHA256 pin; preserved separately and not accepted');return record
        with Image.open(BytesIO(raw)) as image:
            if image.format not in {'GIF','PNG','JPEG','WEBP'}:raise ValueError('Not a supported reference image')
            if image.width>4096 or image.height>4096:raise ValueError('Reference dimensions exceed bounded image scope')
            frames=0
            for frame in ImageSequence.Iterator(image):
                frame.load();frames+=1
                if frames>512:raise ValueError('Reference animation exceeds bounded frame scope')
            record.update(format=image.format,width=image.width,height=image.height,frames=frames)
        CACHE.mkdir(exist_ok=True)
        cache=CACHE/hashlib.sha256(url.encode()).hexdigest()
        if cache.exists() and hashlib.sha256(cache.read_bytes()).hexdigest()!=digest:
            record.update(status='cache_version_conflict',error='Existing cache bytes differ; no overwrite performed');return record
        cache.write_bytes(raw)
        record.update(status='retrieved_verified_archived_pin' if row['expected_sha256'] else 'retrieved_newly_pinned',cache=str(cache),image_sha256=digest)
    except Exception as error:
        record.update(status='retrieval_failed',error=str(error))
    return record


def main():
    rows=inputs();results=[]
    with concurrent.futures.ThreadPoolExecutor(max_workers=6) as executor:
        for record in executor.map(retrieve,rows):
            results.append(record)
            print(json.dumps({'url':record['url'],'status':record['status'],'bytes':record.get('bytes'),'error':record.get('error')},ensure_ascii=False),flush=True)
    result={'retrieved_at_utc':datetime.datetime.now(datetime.timezone.utc).isoformat(),'scope':'Known public reference image URLs only;2MiB/512frame limit; archived hashes required when present, otherwise a fresh byte pin is recorded. No client assets, source banks or pet mappings changed.','images':results}
    (OUT/'public-reference-retrieval.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n')


if __name__=='__main__':main()
