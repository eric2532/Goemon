"""Measure PRIVATE common100 half-quad slopes from the emitted float32 product."""
from array import array
import argparse
import base64
from collections import Counter
import json
from math import hypot, sqrt
from pathlib import Path
import struct

import prepare_east_common_source_surface as source


def gradients(h00, h10, h01, h11, spacing):
    # Source h10-h01 diagonal, matching Terrain::height's default split.
    return [((h10 - h00) / spacing, (h01 - h00) / spacing),
            ((h11 - h01) / spacing, (h11 - h10) / spacing)]


def main(surface_path, output):
    assert all(abs(hypot(*g) - .2) < 1e-10 for g in gradients(0., .3, 0., .3, 1.5))
    assert hypot(*gradients(0., .3, .3, sqrt(.18), 1.5)[0]) > .28
    prepared = json.loads(surface_path.read_text())
    hashes = {str(surface_path.relative_to(source.ROOT)): source.digest(surface_path),
              str(Path(__file__).relative_to(source.ROOT)): source.digest(Path(__file__)),
              'native/terrain_math/crowd/terrain.cpp': source.digest(source.ROOT / 'native/terrain_math/crowd/terrain.cpp')}
    assert prepared['source_hashes']['tools/prepare_east_common_source_surface.py'] == source.digest(Path(source.__file__)), 'Surface product preparer is stale'
    restore = json.loads(source.DEFAULT_RESTORE.read_text())
    raw_path = source.ROOT / restore['raw_path'].removeprefix('res://')
    assert source.digest(raw_path) == prepared['raw_sha256'] == restore['raw_sha256']
    hashes[str(raw_path.relative_to(source.ROOT))] = source.digest(raw_path)
    raw = raw_path.read_bytes()
    width, height = struct.unpack_from('<II', raw, 12)
    size = width * height
    bg = struct.unpack_from('<' + str(size) + 'H', raw, 20)
    pg = struct.unpack_from('<' + str(size) + 'H', raw, 20 + size * 2)
    bits = base64.b64decode(restore['native_walk_bits'])
    opened = lambda i: bool(bits[i >> 3] & (1 << (i & 7)))
    owned = source.unpack(prepared['owned_source_cells'])
    covered = source.unpack(prepared['covered'])
    heights = array('f')
    heights.frombytes(source.unpack(prepared['heights']))
    fine_width, fine_height = prepared['half_size']
    spacing = float(prepared['spacing_model_m'])
    eligible = {i for i in range(size) if owned[i] and opened(i) and (bg[i] not in (0, 100) and not 5000 <= bg[i] <= 5008 or 12500 <= pg[i] < 12536)}
    quads = set()
    closed_stencils = {}
    skipped = Counter()
    # Inspect every quarter of an original-open source cell, while excluding
    # any shared interpolation stencil that reaches outside this owner.
    for i in eligible:
        x, z = i % width, i // width
        for hz in [z * 2 - 1, z * 2]:
            for hx in [x * 2 - 1, x * 2]:
                if not (0 <= hx < fine_width - 1 and 0 <= hz < fine_height - 1):
                    skipped['outside_grid'] += 1
                    continue
                corners = [(hx, hz), (hx + 1, hz), (hx, hz + 1), (hx + 1, hz + 1)]
                stencil = {zz * width + xx for xxh, zzh in corners for zz in source.cells_at(zzh) for xx in source.cells_at(xxh)
                           if 0 <= xx < width and 0 <= zz < height}
                if not all(owned[j] for j in stencil):
                    skipped['outside_owner_stencil'] += 1
                    continue
                offsets = [zz * fine_width + xx for xx, zz in corners]
                if not all(covered[j] for j in offsets):
                    skipped['uncovered_terrain_quad'] += 1
                    continue
                quads.add((hx, hz))
                closed_stencils[(hx, hz)] = [[j % width, j // width] for j in sorted(stencil) if not opened(j)]
    counts = Counter()
    largest = None
    examples = []
    radii = [.25, .35, .496789693832, .600000023842]
    radius_counts = {str(r): 0 for r in radii}
    slopes = []
    stencil_groups = {}
    for hx, hz in sorted(quads, key=lambda p: (p[1], p[0])):
        at = hz * fine_width + hx
        values = [heights[at], heights[at + 1], heights[at + fine_width], heights[at + fine_width + 1]]
        for triangle, (dx, dz) in enumerate(gradients(*values, spacing)):
            slope = hypot(dx, dz)
            native_axes = max(abs(dx), abs(dz), abs((dx + dz) * .707), abs((dx - dz) * .707))
            row = dict(half_quad=[hx, hz], source_origin=[hx * .5, hz * .5], triangle=triangle,
                       heights=values, gradient=[dx, dz], true_slope=slope, native_eight_axis_slope=native_axes,
                       closed_source_cells_in_stencil=closed_stencils[(hx, hz)])
            group = 'touches_closed_source_neighbor' if closed_stencils[(hx, hz)] else 'all_source_stencil_cells_open'
            if group not in stencil_groups:
                stencil_groups[group] = dict(triangles=0, over_1to5=0, over_native_coefficient=0, maximum=None)
            summary = stencil_groups[group]
            summary['triangles'] += 1
            summary['over_1to5'] += slope > .20001
            summary['over_native_coefficient'] += slope > .35001
            if summary['maximum'] is None or slope > summary['maximum']['true_slope']:
                summary['maximum'] = row
            slopes.append(slope)
            counts['triangles'] += 1
            counts['true_slope_over_1to5'] += slope > .20001
            counts['true_slope_over_native_coefficient'] += slope > .35001
            counts['native_eight_axis_over_coefficient'] += native_axes > .35001
            counts['slope_over_segment_0_7m_threshold'] += slope > .35 + .15 / .7 + .00001
            for radius in radii:
                radius_counts[str(radius)] += native_axes > .35 + .15 / radius + .00001
            if largest is None or slope > largest['true_slope']:
                largest = row
            if slope > .20001 and len(examples) < 100:
                examples.append(row)
    slopes.sort()
    changed = [name for name, expected in hashes.items() if source.digest(source.ROOT / name) != expected]
    assert not changed, f'Inputs changed during triangle check: {changed}'
    report = dict(scope='Independent CPU analysis of actual emitted source float32 half-quads using fixed source h10-h01. Fully owned interpolation stencils within original-open dry/bank source cells only. Not a Native clearance or runtime proof.',
                  source_hashes=hashes, source_changed=changed, source_preparer_current=True,
                  source_centres=len(eligible), inspected_half_quads=len(quads), skipped_quarters=dict(skipped),
                  counts=dict(counts), maximum=largest, p95_true_slope=slopes[int(.95 * (len(slopes) - 1))], examples_over_1to5=examples,
                  source_stencil_groups=stencil_groups,
                  native_contract=dict(path='native/terrain_math/crowd/terrain.cpp',
                                       clear_lines=[201, 212], clear_formula='abs(height(centre + axis*radius)-height(centre)) <= .15 + radius*.35',
                                       segment_lines=[230, 248], segment_formula='abs(next_height-previous_height) <= .15 + travel*.35; steps ceil(distance/.7)',
                                       coefficient_is_not_hard_triangle_limit=True,
                                       explanation='A true continuous planar slope<=.35 is sufficient for these height-delta inequalities away from holes/steps/obstacles. Above.35 can still pass because of the additive.15 allowance. Eight native axes use.707 diagonal components. Height() takes max of covered terrain and explicit pieces; those winning surfaces are not resolved here.'),
                  planar_eight_axis_thresholds=[dict(radius_world_m=radius, threshold=.35 + .15 / radius, triangles_over=radius_counts[str(radius)]) for radius in radii],
                  conclusions=dict(all_triangle_slopes_1to5=counts['true_slope_over_1to5'] == 0,
                                   all_triangle_slopes_below_native_coefficient=counts['true_slope_over_native_coefficient'] == 0,
                                   projection_only='If no native-coefficient exceedance, this diagnostic does not identify a triangle-gradient reason to delay bounded projection. It does not approve effective piece precedence, source-open support, other-owner interfaces or live movement.',
                                   inference_label='The existing1:5 label must be scoped to graph/edge bounds if any true triangles exceed.2; passing source edges alone is not a strict1:5 surface certificate.'))
    output.mkdir(parents=True, exist_ok=True)
    (output / 'triangle-gradients.json').write_text(json.dumps(report, ensure_ascii=False, indent=2) + '\n')
    (output / 'TRIANGLE_GRADIENT_REVIEW.md').write_text(
        '# Common source100 triangle-gradient review\n\n'
        f"Actual emitted float32 product: `{surface_path.relative_to(source.ROOT)}`. Preparer hash is current and inputs remained unchanged.\n\n"
        f"Inspected {len(quads):,} fully owned source half-quads / {counts['triangles']:,} triangles. Maximum true slope: {largest['true_slope']:.9f}; p95: {report['p95_true_slope']:.9f}. "
        f"{counts['true_slope_over_1to5']:,} triangles exceed strict1:5(.2); {counts['true_slope_over_native_coefficient']:,} exceed the Native .35 coefficient.\n\n"
        'Native does not reject a triangle merely for exceeding.35: `terrain.cpp:212` compares body-offset height delta against `.15 + radius*.35`; `terrain.cpp:248` compares travel delta against `.15 + travel*.35`. The additive allowance and winning support pieces still matter. This check does not run Native.\n\n'
        'Graph and half-edge bounds do not guarantee a strict1:5 plane inside every triangle. If any triangles exceed.2, retain the narrower graph/edge wording or correct the prepared surface before claiming strict1:5.\n\n'
        'Pending: effective max-piece surfaces, interfaces, holes/closed-cell stencils, exact Native disk/segment tests, player/pet movement and rendered appearance. No activation or source/preparer modification.\n')
    print(json.dumps(dict(quads=len(quads), counts=dict(counts), maximum=largest, stencil_groups=stencil_groups, radius_thresholds=report['planar_eight_axis_thresholds'])))
    if counts['true_slope_over_native_coefficient']:
        raise SystemExit(1)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--surface', type=Path, default=source.HOST / 'Common Source Candidate/GeometryGrade04/source-surface.json')
    parser.add_argument('--out', type=Path, default=source.HOST / 'Common Source Candidate/GeometryGrade04/Triangle Review')
    args = parser.parse_args()
    main(args.surface.resolve(), args.out.resolve())
