"""Resolve exact archived File titles through the site's read-only imageinfo API."""
from concurrent.futures import ThreadPoolExecutor
import datetime
import hashlib
import json
from pathlib import Path
import urllib.parse
import urllib.request
from retrieve_bluecg_pet_references import OUT, retrieve

DEST = OUT / 'Declared File Resolution'


def main():
    DEST.mkdir(exist_ok=True)
    manifest = OUT / 'numbered-reference-missing-image-files.json'
    rows = json.loads(manifest.read_text())['pets']
    for path, pin in {(row['archived_source'], row['archived_source_sha256']) for row in rows}:
        assert hashlib.sha256(Path(path).read_bytes()).hexdigest() == pin
    batches = [rows[start:start + 20] for start in range(0, len(rows), 20)]

    def resolve(batch):
        params = dict(action='query', prop='imageinfo', iiprop='url|sha1|size',
                      titles='|'.join('File:' + row['exact_declared_image_filename'] for row in batch), format='json')
        url = 'https://wiki.biligame.com/bluecg/api.php?' + urllib.parse.urlencode(params)
        result = dict(request_url=url, exact_filenames=[row['exact_declared_image_filename'] for row in batch])
        try:
            request = urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0', 'Accept': 'application/json'})
            with urllib.request.urlopen(request, timeout=30) as response:
                raw = response.read(2 * 1024 * 1024 + 1)
                assert len(raw) <= 2 * 1024 * 1024
                result.update(http_status=response.status, final_url=response.url)
            digest = hashlib.sha256(raw).hexdigest()
            path = DEST / (hashlib.sha256(url.encode()).hexdigest() + '-' + digest[:12] + '.json')
            if not path.exists():
                path.write_bytes(raw)
            result.update(response_sha256=digest, response_path=str(path))
            data = json.loads(raw)
            result.update(status='api_response_pinned', normalized=data.get('query', {}).get('normalized', []),
                          pages=list(data.get('query', {}).get('pages', {}).values()), error=data.get('error'))
        except Exception as error:
            result.update(status='api_request_failed', error=str(error))
        return result

    with ThreadPoolExecutor(max_workers=4) as pool:
        responses = list(pool.map(resolve, batches))
    resolved = []
    for response in responses:
        for page in response.get('pages', []):
            if not page.get('imageinfo'):
                continue
            filename = page['title'].partition(':')[2]
            matching = [row for row in rows if row['exact_declared_image_filename'].replace('_', ' ') == filename]
            if not matching:
                continue
            info = page['imageinfo'][0]
            record = dict(url=info['url'], names=[row['name'] for row in matching],
                          pet_numbers=[row['pet_number'] for row in matching],
                          exact_declared_image_filename=filename, source_pages=[row['source_page'] for row in matching],
                          api_imageinfo=info, api_response_sha256=response['response_sha256'], expected_sha256=[],
                          evidence_status='Fresh API-resolved URL, not an archived raw-image pin or appearance-ID proof')
            resolved.append(record)
    with ThreadPoolExecutor(max_workers=4) as pool:
        images = list(pool.map(retrieve, resolved))
    for image in images:
        if not image['status'].startswith('retrieved'):
            continue
        raw = Path(image['cache']).read_bytes()
        image['fresh_api_sha1_match'] = hashlib.sha1(raw).hexdigest() == image['api_imageinfo'].get('sha1')
        if not image['fresh_api_sha1_match']:
            image.update(status='fresh_api_image_changed_rejected', error='Image bytes do not match pinned fresh API SHA1 metadata; do not admit as that file version.')
    report = dict(scope='Only74 exact File filenames declared in SHA-pinned archived numbered templates. Read-only imageinfo requests, no guessed raw URL/source ID or broad crawl. Fresh API and image bytes remain separate evidence.',
                  manifest_sha256=hashlib.sha256(manifest.read_bytes()).hexdigest(),
                  checked_at_utc=datetime.datetime.now(datetime.timezone.utc).isoformat(),
                  requested_files=len(rows), responses=responses, images=images,
                  unresolved_file_names=[row['exact_declared_image_filename'] for row in rows
                                         if not any(image['exact_declared_image_filename'] == row['exact_declared_image_filename'] for image in images)])
    (DEST / 'resolution.json').write_text(json.dumps(report, ensure_ascii=False, indent=2) + '\n')
    print(json.dumps(dict(requested_files=len(rows), batch_statuses=[row['status'] for row in responses],
                          resolved_urls=len(resolved), downloaded_images=len(images)), ensure_ascii=False))


if __name__ == '__main__':
    main()
