"""Collect independently named pet guides whose numerical card IDs are unknown."""
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'build/Other Files/Asset Toolkit/Blue Cross Gate Pets'


def main():
    paths = [OUT / name for name in ('qu-yuan-pet-confirmation.json',
        'cowherd-pet-confirmation.json', 'supplemental-physical-guide-confirmations.json')]
    inventory = json.loads((OUT / 'retrieved-reference-signature-inventory.json').read_text())
    references = {row['url']: row for row in inventory['images']}
    rows = []
    for path in paths:
        document = json.loads(path.read_text())
        pets = document.get('pets', [document])
        for pet in pets:
            profile = pet.get('pet_profile', pet.get('reference_pet_profile'))
            assert profile and profile['name'] == pet['name']
            image = profile['image']
            reference = references[image]
            cache = Path(reference['cache'])
            assert hashlib.sha256(cache.read_bytes()).hexdigest() == reference['retrieved_sha256']
            proof = pet.get('source_reference_image')
            if proof:
                candidates = [row for row in proof['source_keys'] if row['key'] == pet['key']]
                assert len(candidates) == 1 and candidates[0]['all_reference_frame_pixels_present']
                frames = candidates[0]['reference_signatures']
                assert candidates[0]['matched_reference_signatures'] == frames
            else:
                assert pet['full_reference_frame_pool_verified']
                frames = pet['distinct_reference_frames']
                assert pet['matched_reference_frames'] == frames
            assert not pet.get('numeric_pet_number') and 'Unknown' in profile['info']
            rows.append(dict(key=pet['key'], id=pet['id'], name=pet['name'],
                guide=profile['source'], image=image, image_sha256=reference['retrieved_sha256'],
                reference_cache=str(cache.resolve()), full_reference_frame_pool_verified=True,
                distinct_reference_signatures=frames, pet_profile=profile, numeric_pet_number=None,
                source_proof=str(path.resolve()), source_proof_sha256=hashlib.sha256(path.read_bytes()).hexdigest(),
                identity='Independently named BlueCG pet guide and exact complete reference GIF frame pool; numerical card identity remains unknown.',
                behavior_gap='Guide birth skills and grades are source facts. Original server formulas, acquisition and innate behavior are not implemented as source-identical.',
                scale_status='provisional'))
    assert len(rows) == 6 and len({row['key'] for row in rows}) == 6
    result = dict(pets=rows, scope='Named guide identities are accounted independently of the 2690 numbered pet-detail rows. GIF filenames are never treated as pet numbers.')
    (OUT / 'named-source-pet-confirmations.json').write_text(json.dumps(result, ensure_ascii=False, indent=2) + '\n')
    print(json.dumps(dict(confirmed_named_pets=len(rows), keys=[row['key'] for row in rows]), ensure_ascii=False))


if __name__ == '__main__':
    main()
