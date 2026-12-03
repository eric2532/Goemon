"""Read-only32-GIF join to the completed original-source SQLite pixel index."""
import hashlib
import json
from pathlib import Path
import sqlite3
import sys
from collections import defaultdict
from PIL import ImageOps

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT.parent / 'Magic Power'
OUT = ROOT / 'build/Other Files/Asset Toolkit/Blue Cross Gate Pets'
PAGES = OUT / 'Reference Page Recovery'
sys.path.insert(0, str(SOURCE / 'tools'))
import cg_assets as cg
from recover_pet_stat_matches import pixel_hash


def main():
    search = json.loads((OUT / 'retrieved-reference-source-search.json').read_text())
    if not search.get('complete'):
        raise SystemExit('Source scan is not terminal; no exhaustive join claimed.')
    catalog_path = SOURCE / 'data/crossgate/catalog.json'
    entries = json.loads(catalog_path.read_text())['entries']
    assert len(search['processed_keys']) == len(entries) == search['raw_records']
    for path, expected in search['source_inputs'].items():
        source_path = Path(path)
        if isinstance(expected, str):
            assert hashlib.sha256(source_path.read_bytes()).hexdigest() == expected, path
        else:
            assert [source_path.stat().st_size, source_path.stat().st_mtime_ns] == expected, path
    database_path = OUT / 'source-frame-pixel-hashes.sqlite'
    database = sqlite3.connect(database_path.as_uri() + '?mode=ro', uri=True)
    database.execute('PRAGMA query_only=ON')
    signature = database.execute("SELECT value FROM metadata WHERE name='source_signature'").fetchone()[0]
    assert signature == hashlib.sha256(json.dumps(search['source_inputs'], sort_keys=True).encode()).hexdigest()
    inventory_path = PAGES / 'signature-inventory.json'
    references = json.loads(inventory_path.read_text())['images']
    index = defaultdict(list)
    for reference in references:
        assert hashlib.sha256(Path(reference['cache']).read_bytes()).hexdigest() == reference['image_sha256']
        for value, frames in reference['frame_signatures'].items():
            dimensions, digest = value.split(':')
            width, height = map(int, dimensions.split('x'))
            index[(width, height, bytes.fromhex(digest))].append((reference, value, frames))
    hashes = sorted({key[2] for key in index})
    placeholders = ','.join('?' for _ in hashes)
    query = f'SELECT token,actor_id,width,height,normal,mirror FROM frames WHERE error IS NULL AND (normal IN ({placeholders}) OR mirror IN ({placeholders}))'
    candidates = defaultdict(dict)
    for token, actor_id, width, height, normal, mirror in database.execute(query, hashes + hashes):
        values = []
        for digest, mirrored in [(normal, False), (mirror, True)]:
            for reference, value, frames in index.get((width, height, digest), []):
                values.append((reference, value, frames, mirrored))
        if values:
            candidates[actor_id][token] = values
    database.close()
    correction = OUT / 'source-dimension-corrections.json'
    if correction.exists():
        for packs in json.loads(correction.read_text())['forms'].values():
            for pack, records in packs.items():
                cg.graphic_dimensions().setdefault(pack, {}).update(records)
    cg.graphic_data.cache_clear()
    matches = defaultdict(lambda: defaultdict(dict))
    failures = []
    checked = set()
    for entry in entries:
        actor_id, key = entry['id'], entry['key']
        if actor_id not in candidates:
            continue
        _, pack, clips = cg.actor(key)
        for clip in clips:
            for frame_index, frame in enumerate(clip['frames']):
                token = hashlib.sha256(repr((actor_id, pack, clip['high'], clip['palette'], clip['flags'], frame[0])).encode()).digest()
                if token not in candidates[actor_id]:
                    continue
                for reference, value, reference_frames, mirrored in candidates[actor_id][token]:
                    identity = (key, token, reference['image'], mirrored)
                    if identity in checked:
                        continue
                    checked.add(identity)
                    try:
                        art, origin_x, origin_y = cg.frame_parts(key, clip['index'], frame_index)
                        rendered = ImageOps.mirror(art) if mirrored else art
                        assert pixel_hash(rendered) == value
                    except (ValueError, OSError, IndexError, AssertionError) as error:
                        failures.append(dict(key=key, clip=clip['index'], frame=frame_index, error=str(error)))
                        continue
                    matches[reference['image']][key][value] = dict(key=key, id=actor_id, clip=clip['index'], action=clip['action'],
                        direction=clip['direction'], frame=frame_index, graphic=frame[0], source_origin=[origin_x, origin_y],
                        duration_ms=clip['duration'], mirrored=mirrored, pixel_hash=value, reference_frames=reference_frames,
                        decoded_original_rgba_reverified=True)
    images = []
    for reference in references:
        source_keys = []
        for key, proofs in matches[reference['image']].items():
            source_keys.append(dict(key=key, all_reference_frame_pixels_present=len(proofs) == len(reference['frame_signatures']),
                matched_reference_signatures=len(proofs), reference_signatures=len(reference['frame_signatures']), proofs=list(proofs.values())))
        images.append(dict(image=reference['image'], image_sha256=reference['image_sha256'],
            candidate_names=reference['candidate_names'], source_pages=reference['source_pages'], source_keys=source_keys))
    result = dict(scope='Read-only exhaustive completed-source hash join of32 explicitly linked GIFs. Matching original frame tokens are decoded again. This proves cropped frame pixel coverage, not timing, server behavior, source world size or invented variant IDs.',
        source_scan_complete=True, raw_actor_records=len(entries), source_signature=signature,
        inventory_sha256=hashlib.sha256(inventory_path.read_bytes()).hexdigest(),
        dom_assessment='dom-image-assessment.json', images=images, source_proof_gaps=failures)
    (PAGES / 'source-join-proof.json').write_text(json.dumps(result, ensure_ascii=False, indent=2) + '\n')
    print(json.dumps(dict(images=len(images), with_matches=sum(bool(row['source_keys']) for row in images),
        complete_pixel_coverage=sum(any(key['all_reference_frame_pixels_present'] for key in row['source_keys']) for row in images),
        source_proof_gaps=len(failures))))


if __name__ == '__main__':
    main()
