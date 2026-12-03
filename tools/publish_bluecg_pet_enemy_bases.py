"""Stage, then publish only proved same-form source-unit normalization."""
import argparse
import hashlib
import json
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'build/Other Files/Asset Toolkit/Blue Cross Gate Pets'
REGISTRY = ROOT / 'assets/characters/crossgate/pet_world_scales.json'
CANDIDATE = OUT / 'canonical-enemy-candidate.json'
INPUTS = OUT / 'canonical-enemy-publication-inputs.json'


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def registry_defaults(variants):
    result = {'default_status': 'provisional', 'default_world_scale': 1.0,
              'enemy_role_scale': 1.0, 'enemy_forms': {}, 'forms': {}}
    for variant in variants:
        base = variant.get('base_form', variant['key'])
        result['forms'].setdefault(base, {'world_scale': 1.0, 'status': 'provisional'})
        if base != variant['key']:
            result['forms'][variant['key']] = {'base_form': base, 'status': 'provisional'}
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--activate', action='store_true')
    args = parser.parse_args()
    current = json.loads(REGISTRY.read_text()) if REGISTRY.exists() else registry_defaults(json.loads((ROOT / 'assets/characters/crossgate/guard_pets/motions.json').read_text())['variants'])
    proof_path = OUT / 'canonical-enemy-source-proof.json'
    proof = json.loads(proof_path.read_text())
    if args.activate:
        candidate = json.loads(CANDIDATE.read_text())
        for filename in ['canonical-enemy-preflight.json', 'canonical-enemy-rendered-review.json']:
            report = json.loads((OUT / filename).read_text())
            assert report['failures'] == 0 and report['candidate_sha256'] == sha(CANDIDATE), filename
        assert candidate['forms'] == current['forms'], 'Pet sizes must remain unchanged'
        assert candidate['canonical_source_proof_sha256'] == sha(proof_path)
        for filename, expected in json.loads(INPUTS.read_text())['sha256'].items():
            if ROOT / filename == REGISTRY and REGISTRY.exists() and REGISTRY.read_bytes() == CANDIDATE.read_bytes():continue
            if expected is None and not (ROOT / filename).exists():continue
            assert sha(ROOT / filename) == expected, 'Publication input changed: ' + filename
        temporary = REGISTRY.with_suffix('.json.canonical-refresh')
        temporary.write_bytes(CANDIDATE.read_bytes()); temporary.replace(REGISTRY)
    else:
        candidate = current.copy()
        candidate['enemy_role_scale'] = current.get('enemy_role_scale', 1.0)
        candidate['canonical_enemies'] = {}
        for name, form in proof['forms'].items():
            # This retired five-form bank is a preservation reference with no runtime owner.
            if name.startswith('falan_frontier:') or form['status'] != 'exact shared source form':
                continue
            assert form['exact_source_frames'] > 0
            candidate['canonical_enemies'][name] = {key: form[key] for key in
                ['key', 'enemy_pixel_size', 'pet_pixel_size', 'origin_delta', 'exact_source_frames']}
        candidate['canonical_source_proof_sha256'] = sha(proof_path)
        CANDIDATE.write_text(json.dumps(candidate, ensure_ascii=False, indent=2) + '\n')
        protected = [REGISTRY, ROOT / 'scripts/forest/pet_catalog.gd',
                     ROOT / 'scripts/forest/forest_enemy_roles.gd',
                     ROOT / 'assets/characters/crossgate/guard_pets/motions.json',
                     ROOT / 'assets/characters/crossgate/companions/catalog.json']
        for name in sorted({key.split(':')[0] for key in candidate['canonical_enemies']}):
            folder = ROOT / 'assets/characters/crossgate' / name
            data = json.loads((folder / 'motions.json').read_text())
            rows = list(struct.iter_unpack('<4f', (folder / 'frames.bin').read_bytes()))
            for key, form in candidate['canonical_enemies'].items():
                if not key.startswith(name + ':'):continue
                skin = int(key.split(':')[1]); start = skin * len(data['actions']) * 8
                assert {row[3] for row in rows[start:start + len(data['actions']) * 8] if row[1]} == {form['enemy_pixel_size']}, key
            protected += [folder / filename for filename in ['motions.json', 'frames.bin', 'palette.png']]
        INPUTS.write_text(json.dumps({'sha256': {str(path.relative_to(ROOT)): sha(path) if path.exists() else None for path in protected},
                                     'every_enemy_action_has_one_positive_pixel_unit': True,
                                     'pet_stats_catalog_and_form_inventory_preserved': True}, indent=2) + '\n')
    print(json.dumps({'canonical_runtime_forms': len(candidate['canonical_enemies']),
                      'pet_sizes_preserved': candidate['forms'] == current['forms'],
                      'enemy_role_scale': candidate['enemy_role_scale'], 'activated': args.activate}))


if __name__ == '__main__':
    main()
