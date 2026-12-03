"""Project PRIVATE common100 data into two uninstalled frame candidates."""
from array import array
import argparse
from collections import Counter, defaultdict
import io
import json
from math import floor, isfinite
from pathlib import Path
import struct

from PIL import Image

import prepare_east_common_source_surface as source
import prepare_east_host100_fields as host

DEFAULT = source.HOST / 'Common Source Candidate/GeometryGrade04'


def floats(row, name):
    result = array('f'); result.frombytes(source.unpack(row[name])); return result


def local_half(area, hx, hz):
    return (hx - 948, hz + 98) if area == 'north_coast' else (844 - hz, hx - 698)


def touched(hx, hz):
    return [z * source.WIDTH + x for z in source.cells_at(hz) for x in source.cells_at(hx)
            if 0 <= x < source.WIDTH and 0 <= z < source.HEIGHT]


def sample(values, width, x, z, flipped):
    ix, iz = floor(x), floor(z)
    u, v = x - ix, z - iz
    at = iz * width + ix
    a, b, c, d = values[at], values[at + 1], values[at + width], values[at + width + 1]
    if flipped:
        return a + (b - a) * u + (d - b) * v if u >= v else a + (d - c) * u + (c - a) * v
    return a + (b - a) * u + (c - a) * v if u + v <= 1 else d + (c - d) * (1 - u) + (b - d) * (1 - v)


def build(common_path, output):
    common = json.loads(common_path.read_text())
    assert common['schema'] == 3 and not common['geometry_grade']['hard_conflicts']
    assert common['source_hashes']['tools/prepare_east_common_source_surface.py'] == source.digest(Path(source.__file__))
    restore_path = source.DEFAULT_RESTORE
    restore = json.loads(restore_path.read_text())
    raw_path = source.ROOT / restore['raw_path'].removeprefix('res://')
    assert source.digest(raw_path) == common['raw_sha256'] == restore['raw_sha256']
    raw = raw_path.read_bytes(); width, height = struct.unpack_from('<II', raw, 12); size = width * height
    bg = struct.unpack_from('<' + str(size) + 'H', raw, 20)
    pg = struct.unpack_from('<' + str(size) + 'H', raw, 20 + size * 2)
    import base64
    bits = base64.b64decode(restore['native_walk_bits'])
    walk = [bool(bits[i >> 3] & (1 << (i & 7))) for i in range(size)]
    model = source.SourceSurface(bg, pg, walk, common['bridge_cells'])
    high, bed = floats(common, 'heights'), floats(common, 'bed')
    covered = source.unpack(common['covered']); owned = source.unpack(common['owned_source_cells'])
    fine_width, fine_height = common['half_size']
    bridge = set(common['bridge_cells'])
    bridge_vertices = set().union(*(model.footprint_nodes(i) for i in bridge))
    paths = [common_path, restore_path, raw_path, Path(__file__), Path(source.__file__), Path(host.__file__)]
    paths += [host.BASE / (area + suffix) for area in ['east_gate', 'north_coast'] for suffix in ['-field.json', '-mask.png']]
    paths += [source.HOST / (area + '-field.json') for area in ['east_gate', 'north_coast']]
    hashes = {str(path.relative_to(source.ROOT)): source.digest(path) for path in paths}
    components, component_of = [], {}
    for row in model.components:
        seed = row['seed'][1] * width + row['seed'][0]; part = {seed}; pending = [seed]
        for i in pending:
            for j in model.neighbors(i):
                if j in model.wet and j not in part: part.add(j); pending.append(j)
        assert len(part) == row['source_cells']
        index = len(components); components.append(dict(row))
        for i in part: component_of[i] = index
    outside_edges = [dict(cell=[i % width, i // width], target=[j % width, j // width], role=model.role(i), outside_role=model.role(j),
                          status='unresolved other-owner effective-height/support contract')
                     for i in range(size) if owned[i] and walk[i] for j in model.neighbors(i) if not owned[j] and walk[j]]
    assert len(outside_edges) == 197
    outputs, fields, checks = {}, {}, []; all_local_cells=set()
    for area in ['east_gate', 'north_coast']:
        ref = json.loads((host.BASE / (area + '-field.json')).read_text())
        frozen = json.loads((source.HOST / (area + '-field.json')).read_text())
        for key in ['covered', 'bridges']:
            if isinstance(ref[key], str): ref[key] = json.loads(ref[key])
        coarse = int(ref['width']); count = coarse * 2 - 1
        baseline_high = host.refine(ref['heights'], coarse); baseline_bed = host.refine(ref['bed'], coarse)
        baseline_covered, _ = host.refine_support(ref['covered'], coarse)
        out_high, out_bed, out_covered = baseline_high[:], baseline_bed[:], bytearray(baseline_covered)
        frozen_high, frozen_bed, frozen_covered = floats(frozen, 'heights'), floats(frozen, 'bed'), source.unpack(frozen['covered'])
        projected = bytearray(count * count); flips = bytearray(count * count); exceptional = defaultdict(list)
        for z in range(count):
            for x in range(count):
                at = z * count + x; hx, hz = host.source_half(area, x, z)
                if not (0 <= hx < fine_width and 0 <= hz < fine_height): continue
                original = hz * fine_width + hx; touch = touched(hx, hz)
                if original in bridge_vertices:
                    out_high[at], out_bed[at], out_covered[at] = frozen_high[at], frozen_bed[at], frozen_covered[at]
                    if (out_high[at], out_bed[at], out_covered[at]) != (high[original], bed[original], covered[original]):
                        exceptional['bridge_raw_channel_mismatches'].append(dict(source_half=[hx, hz], frozen=[out_high[at], out_bed[at], out_covered[at]], common=[high[original], bed[original], covered[original]], effective6m_owner_status='not yet proved'))
                    continue
                if x > (ref['mask_size'][0] - 1) * 2 or z > (ref['mask_size'][1] - 1) * 2:
                    continue
                if touch and all(owned[i] for i in touch):
                    out_high[at], out_bed[at], out_covered[at] = high[original], bed[original], covered[original]; projected[at] = 1
                elif any(owned[i] for i in touch):
                    exceptional['other_owner_shared_vertices'].append(dict(source_half=[hx, hz], status='baseline preserved; interface effective surface unresolved'))
        # Source h10-h01 becomes the alternate local diagonal in East's quarter turn.
        for z in range(count - 1):
            for x in range(count - 1):
                at = z * count + x
                if all(projected[j] for j in [at, at + 1, at + count, at + count + 1]):
                    flips[at] = int(area == 'east_gate')
        mask = Image.open(host.BASE / (area + '-mask.png')).convert('RGBA')
        mask_original = mask.copy(); local_cells = set(); visual_heights = {}; bank_heights = {}; closed_bank_notes = []
        for z in range(mask.height):
            for x in range(mask.width):
                hx, hz = host.source_half(area, x * 2, z * 2); sx, sz = hx // 2, hz // 2
                if not (0 <= sx < width and 0 <= sz < height): continue
                i = sz * width + sx
                if not owned[i]: continue
                local_cells.add(i)
                if i not in bridge:
                    tile = bg[i]; mask.putpixel((x, z), (255, 0, 0, 0) if tile in (0, 100) else (255 if 5000 <= tile <= 5008 else 0, 224 if 5198 <= tile <= 5233 or 6400 <= tile <= 6409 else 0, 0, 255))
                if pg[i] >= 1000:
                    node = sz * 2 * fine_width + sx * 2
                    # This is the same prepared authority, including its inferred
                    # base for closed decorative cells; no per-area datum branch.
                    visual_heights[str(i)] = float(model.geometry_values.get(node, model.base(sx * 2, sz * 2)[0]))
                if model.bank(i):
                    if walk[i]: bank_heights[str(i)] = model.wet_height[i]
                    else: closed_bank_notes.append(dict(cell=[sx, sz], graphic=pg[i], visual_height=visual_heights[str(i)], status='closed visual only; inferred common base; no physical floor'))
        water_groups = defaultdict(set)
        all_local_cells.update(local_cells)
        for i in local_cells:
            if walk[i] and 5000 <= bg[i] <= 5008 and pg[i] in (250, 251, 252): water_groups[component_of[i]].add(i)
        water_rectangles = []
        for component, selected in sorted(water_groups.items()):
            for rect in host.rectangles(width, height, selected.__contains__):
                water_rectangles.append(dict(rect=rect, height=components[component]['water_height'], component_seed=components[component]['seed']))
        floors = []
        if 200 * width + 440 in local_cells:
            floors.append(dict(rect=[440, 200, 1, 1], height=6., source_bg=1004, source_pg1=0, original_open=True))
        closed = host.rectangles(width, height, lambda i: i in local_cells and not walk[i])
        modified = set()
        for z in range(ref['mask_size'][1] - 1):
            for x in range(ref['mask_size'][0] - 1):
                nodes = [(z * 2 + dz) * count + x * 2 + dx for dz in range(3) for dx in range(3)]
                if any(out_high[j] != baseline_high[j] or out_bed[j] != baseline_bed[j] or out_covered[j] != baseline_covered[j] or flips[j] for j in nodes): modified.add(z * (ref['mask_size'][0] - 1) + x)
        png = io.BytesIO(); mask.save(png, format='PNG'); outputs[area + '-mask.png'] = png.getvalue()
        mask_path = output / (area + '-mask.png')
        row = dict(schema=2, status='PRIVATE_UNINSTALLED_COMPONENT_HEIGHT_DATA', source=100, area=area, raw_sha256=common['raw_sha256'],
                   width=count, spacing=1.5, route_spacing=3., origin=ref['origin'], mask_origin=ref['origin'], mask_size=ref['mask_size'], mask_bounds=ref['mask_bounds'], mask_path='res://' + str(mask_path.relative_to(source.ROOT)),
                   base_width=coarse, base_columns=ref['mask_size'][0], base_rows=ref['mask_size'][1], base_bed=host.blob(ref['bed'], 'float'),
                   heights=host.blob(out_high, 'float'), bed=host.blob(out_bed, 'float'), covered=host.blob(out_covered, 'byte'), bridges=frozen['bridges'], diagonal_flips=host.blob(flips, 'byte'),
                   source_raw_path=restore['raw_path'], source_size=[width, height], source_native_bits=restore['native_walk_bits'], scope_bits=host.blob(host.pack_bits(bytearray(i in local_cells for i in range(size))), 'byte'),
                   modified_quads=sorted(modified), source_dry_floor_rectangles=floors, closed_rectangles=closed,
                   water_rectangles=[], water_floor_rectangles=water_rectangles,
                   water_surface_tiers=[dict(height=components[c]['water_height'], component_seed=components[c]['seed'], control_cells=len(cells), support_only=True,
                                             visual_status='existing2m surface reusable' if components[c]['water_height'] == 2. else 'raised visible-water context/edge treatment not authored or accepted') for c, cells in sorted(water_groups.items())],
                   bank_cells=sorted(map(int, bank_heights)), bank_cell_heights=bank_heights, visual_anchor_heights=visual_heights,
                   protected_bridge_cells=common['bridge_cells'], bridge_owner_contract=dict(required_effective_top_m=6., frozen_channels_preserved=True, effective_winning_piece_coverage='unproved; do not activate'),
                   closed_bank_visual_limits=closed_bank_notes,
                   requires_component_height_consumers=True, common_surface_sha256=source.digest(common_path))
        # Check every nonprojected/nonbridge point stays byte-identical to its immutable baseline.
        outside_changes = []
        for z in range(count):
            for x in range(count):
                at = z * count + x; hx, hz = host.source_half(area, x, z)
                bridge_point = 0 <= hx < fine_width and 0 <= hz < fine_height and hz * fine_width + hx in bridge_vertices
                if not projected[at] and not bridge_point and (out_high[at], out_bed[at], out_covered[at]) != (baseline_high[at], baseline_bed[at], baseline_covered[at]): outside_changes.append([x, z])
        assert not outside_changes
        for z in range(mask.height):
            for x in range(mask.width):
                hx, hz = host.source_half(area, x * 2, z * 2); sx, sz = hx // 2, hz // 2
                if not (0 <= sx < width and 0 <= sz < height and owned[sz * width + sx]): assert mask.getpixel((x, z)) == mask_original.getpixel((x, z))
        fields[area] = dict(row=row, high=out_high, bed=out_bed, covered=out_covered, projected=projected, flips=flips)
        checks.append(dict(area=area, projected_vertices=sum(projected), flipped_quads=sum(flips), baseline_outside_changes=outside_changes,
                           bank_cells=len(bank_heights), water_controls=len(set().union(*water_groups.values())),
                           water_role_counts=dict(Counter(str(pg[i]) for cells in water_groups.values() for i in cells)),
                           exceptions=dict(exceptional)))

    # Equal corners and source-projected diagonals establish each represented
    # piecewise-linear stencil; sample both triangles and their shared edge too.
    common_vertices = common_quads = source_float_samples = 0; mismatch = []; bridge_overlap = []
    anchor_checks = []
    for x, z in [(686, 193), (686, 196)]:
        expected = high[z * 2 * fine_width + x * 2]; values = {}
        for area, field in fields.items():
            fx, fz = local_half(area, x * 2, z * 2); values[area] = field['high'][fz * field['row']['width'] + fx]
        assert all(value == expected for value in values.values())
        anchor_checks.append(dict(cell=[x, z], common=expected, frames=values))
    bounds=[]
    for area,field in fields.items():
        count=field['row']['width'];corners=[host.source_half(area,x,z)for x,z in[(0,0),(count-1,0),(0,count-1),(count-1,count-1)]]
        bounds.append([min(p[0]for p in corners),min(p[1]for p in corners),max(p[0]for p in corners),max(p[1]for p in corners)])
    left=max(0,max(b[0]for b in bounds));top=max(0,max(b[1]for b in bounds));right=min(fine_width-1,min(b[2]for b in bounds));bottom=min(fine_height-1,min(b[3]for b in bounds))
    for hz in range(top,bottom):
        for hx in range(left,right):
            locations4 = {area: [local_half(area, hx + dx, hz + dz) for dx, dz in [(0, 0), (1, 0), (0, 1), (1, 1)]] for area in fields}
            if not all(all(0 <= fx < fields[area]['row']['width'] and 0 <= fz < fields[area]['row']['width'] and fields[area]['projected'][fz * fields[area]['row']['width'] + fx] for fx, fz in positions) for area, positions in locations4.items()):
                if any((hz + dz) * fine_width + hx + dx in bridge_vertices for dx, dz in [(0, 0), (1, 0), (0, 1), (1, 1)]): bridge_overlap.append([hx, hz])
                continue
            common_quads += 1
            for area, positions in locations4.items():
                for (fx, fz), (dx, dz) in zip(positions, [(0, 0), (1, 0), (0, 1), (1, 1)]):
                    at = fz * fields[area]['row']['width'] + fx; original = (hz + dz) * fine_width + hx + dx
                    assert (fields[area]['high'][at], fields[area]['bed'][at], fields[area]['covered'][at]) == (high[original], bed[original], covered[original]); common_vertices += 1
            for u, v in [(0.25, 0.375), (0.75, 0.625), (0.5, 0.5)]:
                for channel, original_values in [('high', high), ('bed', bed)]:
                    expected = source.f32(sample(original_values, fine_width, hx + u, hz + v, False))
                    for area, field in fields.items():
                        fx, fz = local_half(area, hx + u, hz + v); at = floor(fz) * field['row']['width'] + floor(fx)
                        actual = source.f32(sample(field[channel], field['row']['width'], fx, fz, bool(field['flips'][at])))
                        if actual != expected: mismatch.append(dict(source_half=[hx + u, hz + v], area=area, channel=channel, expected=expected, actual=actual))
                        source_float_samples += 1
    assert not mismatch, mismatch[:5]
    changed = [name for name, expected in hashes.items() if source.digest(source.ROOT / name) != expected]
    assert not changed
    report = dict(status='PRIVATE_DATA_ONLY_NOT_READY_FOR_INSTALL', installed=False, host_ready=False, private_context=None,
                  source_hashes=hashes, source_changed=changed, frame_checks=checks,
                  shared_stencils=dict(common_quads=common_quads, exact_corner_channel_comparisons=common_vertices, float32_interpolation_samples=source_float_samples, mismatches=mismatch,
                                       scope='Projected whole-owned nonbridge stencils only. Raw bridge channels and other-owner shared vertices are explicit unresolved exceptions; no universal effective-surface identity claim.'),
                  equal_base_anchors=anchor_checks, bridge_overlap_exception_quads=bridge_overlap,
                  outside_owner_open_edges=outside_edges, outside_owner_open_edge_count=len(outside_edges),
                  original_open_cells_outside_both_visual_envelopes=[[i%width,i//width]for i in range(size)if owned[i]and walk[i]and i not in all_local_cells],
                  remaining=['Prove existing6m bridge geometry/pieces win every listed frozen-channel exception in both frames.',
                             'Reconcile all197other-owner open-edge effective heights and support; no skipped-boundary completion claim.',
                             'Install component-aware bank/floor/visual-anchor/collision and visible-water consumers only after reviewing this data.',
                             'Actual production Native arrays and player/pet/default-gate checks are next; this projector proves no gameplay route or scene.'])
    outputs['projection-review.json'] = (json.dumps(report, ensure_ascii=False, indent=2) + '\n').encode()
    manifest = dict(schema=2, status=report['status'], installed=False, host_ready=False, common_surface_sha256=source.digest(common_path), raw_sha256=common['raw_sha256'], areas={}, source_hashes=hashes)
    for area, field in fields.items():
        name = area + '-field.json'; body = (json.dumps(field['row']) + '\n').encode(); outputs[name] = body
        import hashlib
        manifest['areas'][area] = dict(path='res://' + str((output / name).relative_to(source.ROOT)), sha256=hashlib.sha256(body).hexdigest())
    outputs['manifest.json'] = (json.dumps(manifest, indent=2) + '\n').encode()
    return outputs, report


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--surface', type=Path, default=DEFAULT / 'source-surface.json')
    parser.add_argument('--out', type=Path, default=DEFAULT / 'Frames')
    parser.add_argument('--check', action='store_true')
    args = parser.parse_args(); output = args.out.resolve()
    outputs, report = build(args.surface.resolve(), output)
    if args.check:
        for name, body in outputs.items(): assert (output / name).read_bytes() == body, f'Stale projection: {name}'
    else:
        output.mkdir(parents=True, exist_ok=True); (output / '.gdignore').touch()
        for name, body in outputs.items():
            staging = output / (name + '.staging'); staging.write_bytes(body); staging.replace(output / name)
    print(json.dumps(dict(status=report['status'], shared_stencils=report['shared_stencils'], anchors=report['equal_base_anchors'], outside_open_interfaces=197,
                          frame_counts=[{k: row[k] for k in ['area', 'projected_vertices', 'flipped_quads', 'bank_cells', 'water_controls', 'water_role_counts']} for row in report['frame_checks']])) )


if __name__ == '__main__': main()
