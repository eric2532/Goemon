"""Prove shared pet/enemy art and prepared anchor transforms without resizing it."""
import argparse
import collections
import hashlib
import json
import struct
from functools import lru_cache
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / 'assets/characters/crossgate'
OUT = ROOT / 'build/Other Files/Asset Toolkit/Blue Cross Gate Pets/canonical-enemy-source-proof.json'
ACTIONS = (0, 3, 5, 8, 10, 1)
DIRECTIONS = (0, 2, 4, 6)
PILOTS = {'habaru:4': ('original:2807', [0, 4]), 'zombie_cave:1': ('original:2822', [0, 1]),
          'falan_encounters:5': ('original:2812', [0, -1]), 'falan_encounters:4': ('original:2876', [0, 19])}
# Pinned importer source contracts, not a guess from shared appearance IDs.
SOURCE_KEYS = {'cursed_maze:2': 'original:2980', 'cursed_maze:3': 'original:2978', 'cursed_maze:4': 'original:2979',
               'falan_encounters:3': 'original:2865', 'falan_frontier:3': 'original:2865'}


@lru_cache(maxsize=24)
def bank(name):
    folder = ART / name
    data = json.loads((folder / 'motions.json').read_text())
    data.setdefault('actions', list(ACTIONS))
    rows = list(struct.iter_unpack('<4f', (folder / 'frames.bin').read_bytes()))
    return data, rows, Image.open(folder / 'palette.png').convert('RGBA')


@lru_cache(maxsize=192)
def page(name, number):
    data, _, _ = bank(name)
    paths = data.get('atlas_paths')
    path = ROOT / paths[number].removeprefix('res://') if paths else ART / name / f'atlas-{number}.png'
    return Image.open(path).convert('L')


@lru_cache(maxsize=1024)
def colors(name, palette_row):
    _, _, palette = bank(name)
    columns = palette.width // 256
    x, y = palette_row % columns * 256, palette_row // columns
    rgba = bytearray(palette.crop((x, y, x + 256, y + 1)).tobytes())
    # Compare visible RGBA, just like the raw-source signature index. Hidden
    # palette RGB must not turn the same transparent pixels into a false gap.
    for start in range(0, len(rgba), 4):
        if rgba[start + 3] == 0:
            rgba[start:start + 3] = b'\0\0\0'
    return bytes(rgba)


def sample(name, skin, action, direction, moment, frame_index=None):
    data, rows, _ = bank(name)
    if action not in data['actions']:
        return None
    start, count, _, density = rows[(skin * len(data['actions']) + data['actions'].index(action)) * 8 + direction]
    count = int(count)
    if count <= 0:
        return None
    frame = int(start) + ((0, count // 2, count - 1)[moment] if frame_index is None else frame_index)
    x, y, w, h = map(int, rows[data['clip_count'] + frame * 2])
    ox, oy, atlas, palette = rows[data['clip_count'] + frame * 2 + 1]
    indexed = page(name, int(atlas)).crop((x, y, x + w, y + h))
    image = Image.frombytes('P', indexed.size, indexed.tobytes())
    image.putpalette(colors(name, int(palette)), rawmode='RGBA')
    digest = hashlib.sha256(struct.pack('<2I', w, h) + image.convert('RGBA').tobytes()).hexdigest()
    return digest, (ox, oy), density


def compare(name, skin, pet_bank, pet_skin):
    matches = 0
    mismatches = []
    deltas = set()
    for action in ACTIONS:
        source_action = bank(name)[0]['variants'][skin].get('native_action_sources', {}).get(str(action), action)
        for direction in DIRECTIONS:
            for moment in range(3):
                enemy = sample(name, skin, action, direction, moment)
                pet = sample(pet_bank, pet_skin, source_action, direction, moment)
                if enemy and pet and enemy[0] == pet[0]:
                    matches += 1
                    deltas.add(tuple(b - a for a, b in zip(enemy[1], pet[1])))
                else:
                    mismatches.append([action, direction, moment])
    return matches, mismatches, sorted(deltas)


def full_idle_match(name, skin, pet_bank, pet_skin):
    deltas = set(); count = 0
    for direction in range(8):
        enemy_data, enemy_rows, _ = bank(name); pet_data, pet_rows, _ = bank(pet_bank)
        enemy = enemy_rows[(skin * len(enemy_data['actions']) + enemy_data['actions'].index(0)) * 8 + direction]
        pet = pet_rows[(pet_skin * len(pet_data['actions']) + pet_data['actions'].index(0)) * 8 + direction]
        if enemy[1:3] != pet[1:3]:
            return 0, []
        for frame in range(int(enemy[1])):
            a = sample(name, skin, 0, direction, 0, frame)
            b = sample(pet_bank, pet_skin, 0, direction, 0, frame)
            if a[0] != b[0]:
                return 0, []
            deltas.add(tuple(y - x for x, y in zip(a[1], b[1]))); count += 1
    return count, sorted(deltas)


def full_source_match(name, skin, pet_bank, pet_skin, archive_variant=False):
    """Check every normalized base-action frame, retaining the bee's death variant."""
    data, rows, _ = bank(name); pet_data, pet_rows, _ = bank(pet_bank)
    checked = 0; deltas = set(); differences = []
    for action in ACTIONS:
        source_action = data['variants'][skin].get('native_action_sources', {}).get(str(action), action)
        if archive_variant and action == 10:
            continue
        if source_action not in pet_data['actions']:
            differences.append([action, 'missing source action']); continue
        for direction in range(8):
            enemy = rows[(skin * len(data['actions']) + data['actions'].index(action)) * 8 + direction]
            pet = pet_rows[(pet_skin * len(pet_data['actions']) + pet_data['actions'].index(source_action)) * 8 + direction]
            if enemy[1:3] != pet[1:3]:
                differences.append([action, direction, 'count or duration']); continue
            for frame in range(int(enemy[1])):
                a = sample(name, skin, action, direction, 0, frame)
                b = sample(pet_bank, pet_skin, source_action, direction, 0, frame)
                if a[0] != b[0]:
                    differences.append([action, direction, frame]); continue
                deltas.add(tuple(y - x for x, y in zip(a[1], b[1]))); checked += 1
    return checked, differences, sorted(deltas)


def audit(only_pilots=False):
    pets = bank('guard_pets')[0]['variants']
    forms = json.loads((ART / 'pet_world_scales.json').read_text())['forms']
    def base_form(key):
        seen = set()
        while 'base_form' in forms.get(key, {}):
            assert key not in seen, key
            seen.add(key); key = forms[key]['base_form']
        return key
    raw_pets = {}
    folders = ['hounds', 'mantises', 'dragon_lizards', 'bees']
    folders += ['companions/' + f['folder'] for f in json.loads((ROOT / 'tools/crossgate_pet_families.json').read_text())['families'] if not f.get('metadata_only', False)]
    for folder in folders:
        if json.loads((ART / folder / 'motions.json').read_text()).get('shared_forms'):
            continue
        for skin, variant in enumerate(bank(folder)[0]['variants']):
            raw_pets[variant['key']] = (folder, skin)
    ids = collections.defaultdict(list)
    seen_bases = collections.defaultdict(set)
    for skin, variant in enumerate(pets):
        base = base_form(variant['key'])
        if base not in seen_bases[variant['id']]:
            ids[variant['id']].append(skin); seen_bases[variant['id']].add(base)
    records = {}
    for folder in sorted(ART.iterdir()):
        manifest = folder / 'motions.json'
        if not manifest.exists():
            continue
        data = json.loads(manifest.read_text())
        variants = data.get('variants', [])
        if not variants or not isinstance(variants[0], dict) or 'standing_height' not in variants[0]:
            continue
        print('Checking', folder.name, len(variants), flush=True)
        for skin, variant in enumerate(variants):
            if skin and skin % 50 == 0:
                print('  source forms checked', skin, flush=True)
            key = f'{folder.name}:{skin}'
            if only_pilots and key not in PILOTS:
                continue
            record = dict(id=variant['id'], status='no companion candidate')
            candidates = []
            for pet_skin in ids[variant['id']]:
                enemy = sample(folder.name, skin, 0, 4, 0)
                pet_bank, raw_skin = raw_pets[base_form(pets[pet_skin]['key'])]
                pet = sample(pet_bank, raw_skin, 0, 4, 0)
                if not enemy or not pet or enemy[0] != pet[0]:
                    continue
                matches, mismatches, deltas = compare(folder.name, skin, pet_bank, raw_skin)
                alias_idle = 0; archive_action_differences = []
                if key in ['falan_encounters:3', 'falan_frontier:3'] and pets[pet_skin]['key'] == 'original:3170':
                    alias_idle, idle_deltas = full_idle_match(folder.name, skin, pet_bank, raw_skin)
                    if alias_idle and len(idle_deltas) == 1 and deltas == idle_deltas:
                        archive_action_differences = mismatches
                        mismatches = []
                full_count = 0
                if not mismatches and len(deltas) == 1:
                    full_count, full_differences, full_deltas = full_source_match(folder.name, skin, pet_bank, raw_skin, bool(alias_idle))
                    if full_differences or full_deltas != deltas:
                        mismatches = full_differences or [['varying source anchor']]
                candidates.append(dict(key=pets[pet_skin]['key'], matching_samples=matches,
                                       mismatched_samples=mismatches, origin_deltas=deltas,
                                       enemy_pixel_size=enemy[2], pet_pixel_size=pet[2] or .0375,
                                       normalized_action_sources=variant.get('native_action_sources', {}),
                                       alternate_archive_idle_frames=alias_idle,
                                       archive_action_differences=archive_action_differences,
                                       exact_source_frames=full_count, base_form=base_form(pets[pet_skin]['key'])))
            exact = [c for c in candidates if not c['mismatched_samples'] and len(c['origin_deltas']) == 1]
            if exact and len({c['base_form'] for c in exact}) == 1:
                exact = [next((c for c in exact if c['key'] == c['base_form']), exact[0])]
            if key in SOURCE_KEYS and any(c['base_form'] == SOURCE_KEYS[key] for c in exact):
                exact = [c for c in exact if c['base_form'] == SOURCE_KEYS[key]]
            if len(exact) == 1:
                result = exact[0]
                record.update(status='exact shared source form', key=result['base_form'],
                              enemy_pixel_size=result['enemy_pixel_size'], pet_pixel_size=result['pet_pixel_size'],
                              origin_delta=list(result['origin_deltas'][0]), matching_samples=result['matching_samples'],
                              normalized_action_sources=result['normalized_action_sources'],
                              alternate_archive_idle_frames=result['alternate_archive_idle_frames'],
                              archive_action_differences=result['archive_action_differences'],
                              exact_source_frames=result['exact_source_frames'])
            elif exact:
                record.update(status='ambiguous identical source forms', candidates=exact)
            elif candidates:
                record.update(status='partial frame or anchor match', candidates=candidates)
            elif ids[variant['id']]:
                record['status'] = 'same ID but source frame differs'
            records[key] = record
    for key, (pet_key, delta) in PILOTS.items():
        assert records[key]['status'] == 'exact shared source form', records[key]
        assert records[key]['key'] == pet_key and records[key]['origin_delta'] == delta, records[key]
        assert records[key]['matching_samples'] == 72
    return dict(method='Stable ID plus exact decoded RGBA and constant prepared-origin transform; no dimension-based sizing.',
                source_world_scale_verified=False, actions=ACTIONS, directions=DIRECTIONS,
                frame_moments=['first', 'middle', 'last'],
                summary=dict(collections.Counter(r['status'] for r in records.values())), forms=records)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--self-test', action='store_true')
    parser.add_argument('--output', type=Path, default=OUT)
    args = parser.parse_args()
    result = audit(args.self_test)
    if not args.self_test:
        args.output.parent.mkdir(parents=True, exist_ok=True)
        args.output.write_text(json.dumps(result, ensure_ascii=False, indent=2) + '\n')
    print(json.dumps(result['summary'], ensure_ascii=False))


if __name__ == '__main__':
    main()
