"""Read-only source-art counterpart preflight for newly confirmed human forms."""
import hashlib
import json
from pathlib import Path
from audit_bluecg_pet_enemy_bases import bank, sample, full_source_match, ROOT, ART

OUT = ROOT / 'build/Other Files/Asset Toolkit/Blue Cross Gate Pets'


def main():
    fit_path = OUT / 'Human Scale Review/provisional-human-fits.json'
    fits = json.loads(fit_path.read_text())['forms']
    sources = {}
    for name in ['companions/bluecg_remaining_048', 'companions/bluecg_remaining_049']:
        data = bank(name)[0]
        for skin, row in enumerate(data['variants']):
            if row['key'] in fits:
                sources[row['key']] = (name, skin, row)
    assert set(sources) == set(fits)
    proof = json.loads((OUT / 'canonical-enemy-source-proof.json').read_text())
    names = sorted({key.split(':')[0] for key in proof['forms']} - {'falan_frontier'})
    enemies = [(name, skin, row) for name in names for skin, row in enumerate(bank(name)[0]['variants'])]
    results = []
    for key, (pet_bank, pet_skin, pet) in sources.items():
        signature = sample(pet_bank, pet_skin, 0, 4, 0)
        same_id = []
        candidates = []
        for name, skin, row in enemies:
            enemy = sample(name, skin, 0, 4, 0)
            if row['id'] == pet['id']:
                same_id.append(f'{name}:{skin}')
            if enemy[0] != signature[0]:
                continue
            count, differences, deltas = full_source_match(name, skin, pet_bank, pet_skin)
            candidates.append(dict(enemy_form=f'{name}:{skin}', enemy_id=row['id'],
                normalized_source_frames=count, differences=differences, origin_deltas=deltas,
                exact_same_source_motion=not differences and len(deltas) == 1))
        results.append(dict(key=key, id=pet['id'], prepared_source=pet_bank,
            same_id_enemy_rows=same_id, first_idle_rgba_candidates=candidates,
            status='source counterpart candidate' if candidates else 'no current enemy counterpart',
            limit='All current enemy IDs and normalized grounded-idle direction4 first-frame RGBA compared. Any candidate gets every normalized action/direction/frame checked; no ID-only merge or world-size inference.'))
    report = dict(scope='Six newly confirmed staged human art forms against every form in17 active prepared enemy banks; read-only before final composition.',
        active_banks=names, enemy_forms=len(enemies), fit_evidence_sha256=hashlib.sha256(fit_path.read_bytes()).hexdigest(),
        source_manifest_sha256={name: hashlib.sha256((ART / name / 'motions.json').read_bytes()).hexdigest() for name in names},
        forms=results, production_changes=False)
    (OUT / 'Human Scale Review/enemy-counterpart-preflight.json').write_text(json.dumps(report, ensure_ascii=False, indent=2) + '\n')
    print(json.dumps(dict(active_banks=len(names), enemy_forms=len(enemies), humans=len(results),
        source_candidates=sum(len(row['first_idle_rgba_candidates']) for row in results),
        same_id_rows=sum(len(row['same_id_enemy_rows']) for row in results))))


if __name__ == '__main__':
    main()
