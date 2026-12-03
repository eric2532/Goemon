"""Focused real-source checks for the private common100 proposal; no Native proof."""
import argparse
from collections import Counter
import base64
import json
from math import hypot
from pathlib import Path
import struct

import prepare_east_common_source_surface as source


def main(output):
    restore_path = source.DEFAULT_RESTORE
    restore = json.loads(restore_path.read_text())
    raw_path = source.ROOT / restore['raw_path'].removeprefix('res://')
    field_paths = [source.HOST / (area + '-field.json') for area in ['east_gate', 'north_coast']]
    shore_path = source.REPORT / 'Il Source Completion/Low Source Candidate/Host/shore-interface-plan.json'
    input_paths = [restore_path, raw_path, Path(source.__file__), Path(__file__), shore_path] + field_paths
    hashes = {str(p.relative_to(source.ROOT)): source.digest(p) for p in input_paths}
    raw = raw_path.read_bytes()
    width, height = struct.unpack_from('<II', raw, 12)
    assert (width, height) == (source.WIDTH, source.HEIGHT)
    size = width * height
    bg = struct.unpack_from('<' + str(size) + 'H', raw, 20)
    pg = struct.unpack_from('<' + str(size) + 'H', raw, 20 + size * 2)
    bits = base64.b64decode(restore['native_walk_bits'])
    walk = [bool(bits[i >> 3] & (1 << (i & 7))) for i in range(size)]
    bridge = set()
    for path in field_paths:
        bridge.update(json.loads(path.read_text())['protected_bridge_cells'])
    shore = json.loads(shore_path.read_text())
    expected_primary = {int(row['cell'][1]) * width + int(row['cell'][0]) for row in shore['private_connected_shore_rows']}
    surface = source.SourceSurface(bg, pg, walk, bridge)
    observations = []
    failures = []

    def check(condition, label, detail=None):
        row = dict(check=label, passed=bool(condition))
        if detail is not None:
            row['detail'] = detail
        observations.append(row)
        if not condition:
            failures.append(row)

    primary = surface.primary_cells
    check(primary == expected_primary and len(primary) == 2989, 'All2989 primary source cells retained exactly')
    check(len(surface.components) == 18, 'One primary plus17 secondary components retained')
    check(sum(row['outside_interface_cells'] for row in surface.components) == 1702, 'All1702 outside component-interface cells accounted without enrolling them')
    check(not surface.grade_conflicts, 'No incompatible fixed graph bounds', len(surface.grade_conflicts))
    check(len(bridge) == 198, 'Exactly198 protected bridge cells')
    for i in bridge:
        check(surface.point((i % width) * 2, (i // width) * 2)[0] == 6., 'Protected bridge source-centre height6m', [i % width, i // width])
    paving = 200 * width + 440
    check(bg[paving] == 1004 and walk[paving] and surface.point(880, 400)[0] == 6., 'Exact440,200 source paving remains6m')
    nonwater_controls = []
    for x, z, graphic in [(696, 245, 8861), (696, 247, 8849)]:
        i = z * width + x
        point = surface.point(x * 2, z * 2)
        nonwater_controls.append(dict(cell=[x, z], bg=bg[i], pg=pg[i], point=point))
        check(i in primary and bg[i] == graphic and pg[i] == 252 and not surface.water(i), 'Nonwater252 stays in primary topology with original paving identity', [x, z])
        check(point[2] == 1 and abs(point[1] - 2.1) < .00001, 'Nonwater252 retains covered visible dry bed', [x, z])
    isolated = next(row for row in surface.components if row['seed'] == [696, 243])
    expected_isolated = isolated['geometry_datum_upper_bound']
    check(abs(surface.wet_height[243 * width + 696] - expected_isolated) < .00001, 'Short isolated696,243 component uses its exact inferred halfgrid geometry bound', dict(actual=surface.wet_height[243 * width + 696], bound=expected_isolated))
    bank_plane_errors = []
    for i, high in surface.wet_height.items():
        if not (surface.bank(i) or surface.dry(i)):
            continue
        for node in surface.footprint_nodes(i):
            actual = surface.point(node % source.HALF_WIDTH, node // source.HALF_WIDTH)[0]
            if abs(actual - high) > .00001:
                bank_plane_errors.append(dict(cell=[i % width, i // width], half_vertex=[node % source.HALF_WIDTH, node // source.HALF_WIDTH], actual=actual, expected=high))
    check(not bank_plane_errors, 'Every source bank/nonwater control full footprint retains its whole-component plane', len(bank_plane_errors))
    check(all(row['outside_grade_apron'] for row in surface.geometry_review['anchor_samples']), '686,193/196 compatible base samples remain outside the grade apron', surface.geometry_review['anchor_samples'])

    eligible = {i for i in range(size) if surface.owned[i] and walk[i] and (surface.dry(i) or surface.bank(i))}
    heights = {i: surface.point((i % width) * 2, (i // width) * 2)[0] for i in eligible}
    edges = 0
    largest = 0.
    violations = []
    half_segments = 0
    half_maximum = 0.
    half_violations = []
    for i in sorted(eligible):
        for j in [i + 1, i + width]:
            if j not in eligible or (j == i + 1 and i % width == width - 1):
                continue
            edges += 1
            delta = abs(heights[i] - heights[j])
            largest = max(largest, delta)
            if delta > .60001:
                violations.append(dict(cell=[i % width, i // width], target=[j % width, j // width], heights=[heights[i], heights[j]], delta_m=delta))
            middle = surface.point(i % width + j % width, i // width + j // width)[0]
            for endpoint in [i, j]:
                half_segments += 1
                half_delta = abs(middle - heights[endpoint])
                half_maximum = max(half_maximum, half_delta)
                if half_delta > .30001:
                    half_violations.append(dict(cell=[i % width, i // width], target=[j % width, j // width], endpoint=[endpoint % width, endpoint // width], endpoint_height=heights[endpoint], midpoint_height=middle, delta_m=half_delta))
    check(not violations, 'Every owned original-open dry/bank cardinal centre edge stays within0.6m per3m', dict(edges=edges, violations=len(violations), maximum_delta_m=largest))
    # This additional diagnostic catches the stronger Euclidean claim that cardinal bounds alone cannot establish.
    diagonals = 0
    diagonal_violations = []
    for i in sorted(eligible):
        x, z = i % width, i // width
        for dx in [-1, 1]:
            if not (0 <= x + dx < width and z + 1 < height):
                continue
            j = i + width + dx
            if j not in eligible or i + dx not in eligible or i + width not in eligible:
                continue
            diagonals += 1
            delta = abs(heights[i] - heights[j])
            if delta > hypot(3., 3.) * .2 + .00001:
                diagonal_violations.append(dict(cell=[x, z], target=[j % width, j // width], heights=[heights[i], heights[j]], delta_m=delta))
    # GeometryGrade04 promises1:5mesh edges and measures the actual triangle norm.
    # A strict1:5diagonal/triangle claim was withdrawn after the conservative
    # .2/sqrt2candidate reported false hard-anchor infeasibility.
    native_diagonal_violations = [row for row in diagonal_violations if row['delta_m'] > hypot(3., 3.) * .35 + .00001]
    check(not native_diagonal_violations, 'Every legal diagonal centre pair stays below the Native.35height coefficient', dict(edges=diagonals, violations=len(native_diagonal_violations), strict1to5_diagnostic=len(diagonal_violations)))
    check(not half_violations, 'Actual half-grid terrain segments stay within Euclidean1:5 bound', dict(segments=half_segments, violations=len(half_violations), maximum_delta_per1_5m=half_maximum))
    interfaces = []
    for i in range(size):
        if not surface.owned[i] or not walk[i]:
            continue
        for j in surface.neighbors(i):
            if not surface.owned[j] and walk[j]:
                interfaces.append(dict(cell=[i % width, i // width], target=[j % width, j // width], role=surface.role(i), outside_role=surface.role(j)))
    changed = [name for name, expected in hashes.items() if source.digest(source.ROOT / name) != expected]
    check(not changed, 'All real-source inputs remained unchanged during focused check', changed)
    prepared_path = output.parent / 'source-surface.json'
    prepared = None
    if prepared_path.is_file():
        from array import array
        prepared = json.loads(prepared_path.read_text())
        check(prepared['source_hashes']['tools/prepare_east_common_source_surface.py'] == hashes['tools/prepare_east_common_source_surface.py'], 'Prepared product uses this exact source preparer')
        emitted = array('f')
        emitted.frombytes(source.unpack(prepared['heights']))
        half_width = prepared['half_size'][0]
        mismatches = [i for i in eligible if emitted[(i // width) * 2 * half_width + (i % width) * 2] != heights[i]]
        check(not mismatches, 'All eligible centre heights equal actual emitted float32 source product', len(mismatches))
        hashes[str(prepared_path.relative_to(source.ROOT))] = source.digest(prepared_path)
    report = dict(scope='PRIVATE offline real-source topology/centre-height self-check. Not a Native, disk-clearance, physical mesh, rendered, route or frame-time proof.',
                  checks=len(observations), failures=len(failures), failed=failures, observations=observations,
                  source_hashes=hashes, source_changed=changed,
                  components=surface.components, primary_nonwater_controls=nonwater_controls,
                  source_open_dry_bank_centres=len(eligible), cardinal_edges=edges,
                  cardinal_maximum_delta_m=largest, cardinal_violations=violations,
                  half_edge_diagnostic=dict(scope='Actual source half-grid centre-to-midpoint terrain heights on the same dry/bank cardinal edges; no explicit-piece or triangle/disk proof.',
                                            segments=half_segments, euclidean1to5_violations=len(half_violations), maximum_delta_per1_5m=half_maximum, examples=half_violations[:100]),
                  diagonal_diagnostic=dict(scope='Original-open dry/bank endpoints with both intermediate cardinal cells eligible; diagnostic only, not a Native movement contract.',
                                           edges=diagonals, euclidean1to5_violations=len(diagonal_violations), examples=diagonal_violations[:100]),
                  outside_interfaces=dict(open_cardinal_edges=len(interfaces), rows=interfaces,
                                          scope='Existing outside owners are not sampled or altered here; matching their effective heights remains required before projection acceptance.'),
                  geometry_grade=surface.geometry_review,
                  pending=['Actual half-quad triangle slopes and winning explicit pieces require their independent emitted-product checks;1:5edges do not promise a strict1:5plane.',
                           'PG250/251/252 water-floor and collision consumers still require component-specific projected data; paving252 remains dry art.',
                           'Secondary controls raised above global2m water require separate visible-water/context review.',
                           'Original686,193/196 equal crossings and every other-owner source-open interface need exact effective-height comparison.'])
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(json.dumps(report, ensure_ascii=False, indent=2) + '\n')
    print(json.dumps({k: report[k] for k in ['checks', 'failures', 'source_open_dry_bank_centres', 'cardinal_edges', 'cardinal_maximum_delta_m']}))
    print(json.dumps(dict(diagonal_edges=diagonals, diagonal1to5_violations=len(diagonal_violations), outside_open_edges=len(interfaces))))
    print(json.dumps(dict(half_segments=half_segments, half_edge1to5_violations=len(half_violations), maximum_delta_per1_5m=half_maximum)))
    if failures:
        raise SystemExit(1)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--out', type=Path, default=source.HOST / 'Common Source Candidate/GeometryGrade04/focused-source-check.json')
    main(parser.parse_args().out.resolve())
