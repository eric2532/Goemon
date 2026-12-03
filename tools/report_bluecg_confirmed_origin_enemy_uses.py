"""Read-only confirmed-origin policy joins; preserve all encounter data."""
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'build/Other Files/Asset Toolkit/Blue Cross Gate Pets/Stone Age Origin Research'
ART = ROOT / 'assets/characters/crossgate'


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main():
    policy_path = ROOT / 'tools/crossgate_pet_origin_exclusions.json'
    policy = json.loads(policy_path.read_text())
    registry = json.loads((ART / 'pet_world_scales.json').read_text())
    pets = json.loads((ART / 'guard_pets/motions.json').read_text())['variants']
    forms = set(policy['forms'])

    def base(key):
        seen = set()
        while registry['forms'].get(key, {}).get('base_form'):
            assert key not in seen
            seen.add(key)
            key = registry['forms'][key]['base_form']
        return key

    pet_ids = {row['id'] for row in pets if base(row['key']) in forms}
    canonical = [dict(enemy_form=key, **row,
                      origin_evidence=policy['forms'][base(row['key'])]['evidence'])
                 for key, row in registry['canonical_enemies'].items()
                 if base(row['key']) in forms]
    banks = []
    for folder in sorted(ART.iterdir()):
        path = folder / 'motions.json'
        if not path.exists():
            continue
        rows = json.loads(path.read_text()).get('variants', [])
        if not rows or not isinstance(rows[0], dict) or 'standing_height' not in rows[0]:
            continue
        for skin, row in enumerate(rows):
            if row.get('id') in pet_ids:
                banks.append(dict(bank=folder.name, skin=skin, id=row['id'],
                                  exact_canonical_form=registry['canonical_enemies'].get(f'{folder.name}:{skin}', {}).get('key'),
                                  manifest_sha256=sha(path)))
    usage = []
    paths = sorted(path for path in (ROOT / 'assets/maps').rglob('*.json')
                   if any(word in path.name for word in ['population', 'encounters', 'battles']))
    for path in paths:
        data = json.loads(path.read_text())
        if not isinstance(data, dict) or not isinstance(data.get('species', []), list):
            continue
        species = [(i, row) for i, row in enumerate(data.get('species', [])) if row.get('id') in pet_ids]
        if not species:
            continue
        indices = {i for i, _ in species}
        groups = []
        group_ids = set()
        for field in ['groups', 'repaired_groups', 'battle_groups']:
            rows = data.get(field, {})
            if isinstance(rows, list):
                rows = dict(enumerate(rows))
            for key, row in rows.items():
                details = [dict(species=x['species'], name=x.get('name', x.get('raw_base', [''])[0]),
                                enemy=x.get('enemy'), level=x.get('level', x.get('raw_enemy', [])[4:6]),
                                count=x.get('count', x.get('raw_enemy', [])[6:8]))
                           for x in row.get('details', []) if x.get('species') in indices]
                members = [x for x in row.get('members', []) + row.get('fixed', [])
                           if isinstance(x, list) and x[0] in indices]
                if details or members:
                    groups.append(dict(field=field, group=str(key), details=details, members=members,
                                       source_member_contract=row.get('source_members', [])))
                    group_ids.add(str(key))
        pools = []

        def walk(value, location):
            if isinstance(value, dict):
                choices = value.get('groups')
                if isinstance(choices, list) and any(isinstance(x, list) and str(x[0]) in group_ids for x in choices):
                    pools.append(dict(path=location, **{key: value[key] for key in
                                     ['id', 'map', 'name', 'bounds', 'groups', 'levels', 'next_encounter', 'next_probability'] if key in value}))
                for key, child in value.items():
                    walk(child, location + [key])
            elif isinstance(value, list):
                for index, child in enumerate(value):
                    walk(child, location + [index])

        walk(data, [])
        usage.append(dict(path=str(path.relative_to(ROOT)), sha256=sha(path),
                          species=[dict(index=i, row=row) for i, row in species], groups=groups, pool_uses=pools))
    survival = json.loads((OUT / 'current-survival-confirmed-origin-uses.json').read_text())
    report = dict(scope='Read-only confirmed policy to current prepared enemy banks, exact canonical sources, Explore declarations and actual Survival catalog. No enemy/encounter data changed.',
                  policy_path=str(policy_path.relative_to(ROOT)), policy_sha256=sha(policy_path),
                  confirmed_base_forms=len(forms), current_pet_selection_keys=sum(base(row['key']) in forms for row in pets),
                  canonical_mappings=canonical, all_prepared_enemy_same_id_candidates=banks,
                  population_source_files_checked=len(paths),
                  population_source_sha256={str(path.relative_to(ROOT)): sha(path) for path in paths},
                  explore_population_sources=usage, actual_survival_catalog=survival,
                  identity_caveat='joy:90 Baras is identified by contemporary explicit BlueCG Stone Age-family testimony plus exact current guide identity; no classic-sprite match is claimed. joy:92 mechanical shield is a separate proved name collision and remains available.',
                  user_policy='The user explicitly selected companion-pet exclusions only; keep all existing enemy appearances, encounter membership, counts, stats and behavior, including joy:90/East120 Nori escorts.',
                  runtime_precedence='East.data merges laboratory repaired_groups/repaired_bosses over the base population, preserving mandatory Nori boss plus four Baras escort source membership. Companion-only origin exclusion must not remove or replace these existing enemy members.',
                  production_changes=False)
    (OUT / 'confirmed-origin-current-enemy-uses.json').write_text(json.dumps(report, ensure_ascii=False, indent=2) + '\n')
    print(json.dumps(dict(confirmed_base_forms=len(forms), canonical_enemy_overlaps=len(canonical),
                          prepared_same_id_candidates=banks, actual_survival_uses=len(survival['uses'])), ensure_ascii=False))


if __name__ == '__main__':
    main()
