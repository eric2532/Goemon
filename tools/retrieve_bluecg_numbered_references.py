"""Retrieve only pinned known URLs still absent from the numbered-species cache."""
from concurrent.futures import ThreadPoolExecutor, as_completed
import datetime
import hashlib
import json
from pathlib import Path
from retrieve_bluecg_pet_references import retrieve, OUT


def main():
    path = OUT / 'numbered-reference-cache-inventory.json'
    source = json.loads(path.read_text())
    rows = []
    manifests = {}
    for row in source['images']:
        if row.get('cache'):
            continue
        manifest_path = Path(row['manifest'])
        if manifest_path not in manifests:
            manifests[manifest_path] = json.loads(manifest_path.read_text())
        assert any(x['image'] == row['url'] and x.get('imageSha256') == row['image_sha256']
                   for x in manifests[manifest_path]), row['url']
        rows.append(dict(row, expected_sha256=[row['image_sha256']],
                         manifest_sha256=hashlib.sha256(manifest_path.read_bytes()).hexdigest()))
    results = []
    target = OUT / 'numbered-reference-retrieval.json'

    def publish():
        report = dict(scope='Only exact previously recorded public GIF URLs for existing numbered-species identity blockers. Archived manifest SHA256 pins are mandatory; changed bytes are preserved separately and never admitted. No client assets, roster rows or source bank changed.',
                      requested_urls=len(rows), completed_urls=len(results),
                      input_sha256=hashlib.sha256(path.read_bytes()).hexdigest(),
                      retrieved_at_utc=datetime.datetime.now(datetime.timezone.utc).isoformat(),
                      images=results)
        temporary = target.with_suffix('.tmp')
        temporary.write_text(json.dumps(report, ensure_ascii=False, indent=2) + '\n')
        temporary.replace(target)

    with ThreadPoolExecutor(max_workers=6) as executor:
        futures = {executor.submit(retrieve, row): row for row in rows}
        for future in as_completed(futures):
            result = future.result()
            results.append(result)
            if len(results) % 25 == 0 or not result['status'].startswith('retrieved'):
                publish()
                print('NUMBERED_REFERENCE_RETRIEVAL', len(results), '/', len(rows),
                      result['status'], result['url'], flush=True)
    publish()
    statuses = {status: sum(row['status'] == status for row in results) for status in sorted({row['status'] for row in results})}
    print('NUMBERED_REFERENCE_RETRIEVAL_COMPLETE', json.dumps(statuses),
          'bytes', sum(row.get('bytes', 0) for row in results), flush=True)


if __name__ == '__main__':
    main()
