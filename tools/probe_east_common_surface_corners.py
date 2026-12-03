"""Local CPU Native Terrain diagnostics for the private source100 corner slopes."""
from array import array
import argparse
import base64
from collections import Counter
import json
from pathlib import Path
import struct
import subprocess

import prepare_east_common_source_surface as source

CPP = r'''
#include "terrain.h"
#include <fstream>
#include <iomanip>
#include <iostream>
using namespace army;
template<class T>T read(std::ifstream& in){T v{};in.read(reinterpret_cast<char*>(&v),sizeof(v));return v;}
template<class T>std::vector<T> values(std::ifstream& in,int count){std::vector<T> v(count);in.read(reinterpret_cast<char*>(v.data()),sizeof(T)*count);return v;}
int main(int argc,char**argv){
 for(int file=1;file<argc;++file){
  std::ifstream in(argv[file],std::ios::binary);NavigationData d;
  d.width=read<int>(in);int pieces=read<int>(in),closed=read<int>(in),samples=read<int>(in);
  d.spacing=read<float>(in);d.route_spacing=read<float>(in);d.origin={0,0,0};d.bounds_min={0,0,0};d.bounds_max={(d.width-1)*d.spacing,0,(d.width-1)*d.spacing};
  Vec3 start{read<float>(in),0,read<float>(in)};
  d.heights=values<float>(in,d.width*d.width);d.covered=values<uint8_t>(in,d.width*d.width);d.pieces=values<float>(in,pieces*10);
  d.obstacle_min=values<Vec3>(in,closed);d.obstacle_max=values<Vec3>(in,closed);
  Terrain terrain;terrain.configure(d);start.y=float(terrain.height(start.x,start.z));
  for(int i=0;i<samples;++i){Vec3 p{read<float>(in),0,read<float>(in)};float radius=read<float>(in);p.y=float(terrain.height(p.x,p.z));
   std::cout<<file-1<<'\t'<<i<<'\t'<<std::setprecision(12)<<p.y<<'\t'<<terrain.clear(p,radius,0,false)<<'\t'<<terrain.clear(p,radius,0,true)<<'\t'<<terrain.segment(start,p,radius,0,true)<<'\t'<<terrain.segment(p,start,radius,0,true)<<'\n';
  }
  if(!in)return 2;
 }
}
'''


def main(surface_path, output):
    output.mkdir(parents=True, exist_ok=True)
    data = json.loads(surface_path.read_text())
    assert data['source_hashes']['tools/prepare_east_common_source_surface.py'] == source.digest(Path(source.__file__))
    restore = json.loads(source.DEFAULT_RESTORE.read_text())
    raw_path = source.ROOT / restore['raw_path'].removeprefix('res://')
    raw = raw_path.read_bytes()
    width, height = struct.unpack_from('<II', raw, 12)
    size = width * height
    bg = struct.unpack_from('<' + str(size) + 'H', raw, 20)
    pg = struct.unpack_from('<' + str(size) + 'H', raw, 20 + size * 2)
    bits = base64.b64decode(restore['native_walk_bits'])
    walk = [bool(bits[i >> 3] & (1 << (i & 7))) for i in range(size)]
    model = source.SourceSurface(bg, pg, walk, data['bridge_cells'])
    heights = array('f'); heights.frombytes(source.unpack(data['heights']))
    covered = source.unpack(data['covered'])
    fine_width = data['half_size'][0]
    native = source.ROOT / 'native/terrain_math/crowd'
    paths = [surface_path, raw_path, Path(source.__file__), Path(__file__)] + [native / name for name in ['terrain.cpp', 'terrain.h', 'air.cpp', 'math_types.h']]
    hashes = {str(path.relative_to(source.ROOT)): source.digest(path) for path in paths}
    inputs, cases = [], []
    radii = [.25, .35, .496789693832, .600000023842]
    for name, cx, cz in [('closed_diagonal_corner', 664, 379), ('all_open_bank_corner', 561, 14)]:
        left, top, count = cx - 4, cz - 4, 17
        point = lambda x, z: (source.f32((x - left) * 3. * 1.3), source.f32((z - top) * 3. * 1.3))
        local_h, local_c = array('f'), bytearray()
        for hz in range(count):
            for hx in range(count):
                offset = (top * 2 + hz) * fine_width + left * 2 + hx
                local_h.append(source.f32(float(heights[offset]) * 1.3))
                local_c.append(covered[offset])
        pieces, lows, highs = [], [], []
        for z in range(top, top + 9):
            for x in range(left, left + 9):
                i = z * width + x
                a, b = point(x - .5, z - .5), point(x + .5, z + .5)
                if not walk[i]:
                    lows.append([a[0], -13., a[1]]); highs.append([b[0], 39., b[1]])
                elif 5000 <= bg[i] <= 5008 and pg[i] in [250, 251, 252]:
                    high = source.f32((model.wet_height[i] - .1) * 1.3)
                    ax, az = point(x - .5, z)
                    length, half = source.f32(3. * 1.3), source.f32(1.5 * 1.3)
                    pieces.extend([ax, az, 1., 0., half, length, 0., length, high, high])
        samples = []
        for dz in range(-4, 5):
            for dx in range(-4, 5):
                sx, sz = cx + dx * .1, cz + dz * .1
                px, pz = point(sx, sz)
                for radius in radii:
                    obstacle_clear = all((px - max(a[0], min(b[0], px))) ** 2 + (pz - max(a[2], min(b[2], pz))) ** 2 >= (radius + .05) ** 2 for a, b in zip(lows, highs))
                    samples.append(dict(fixture=name, source_position=[sx, sz], radius_world=radius,
                                        source_open=walk[round(sz) * width + round(sx)], analytic_obstacle_clear=obstacle_clear))
        path = output / (name + '.bin')
        with path.open('wb') as stream:
            stream.write(struct.pack('<4i4f', count, len(pieces) // 10, len(lows), len(samples), source.f32(1.5 * 1.3), source.f32(3. * 1.3), *point(cx, cz)))
            stream.write(local_h.tobytes()); stream.write(local_c); stream.write(array('f', pieces).tobytes())
            stream.write(array('f', [v for row in lows for v in row]).tobytes()); stream.write(array('f', [v for row in highs for v in row]).tobytes())
            for sample in samples:
                stream.write(struct.pack('<3f', *point(*sample['source_position']), sample['radius_world']))
        inputs.append(path); cases.append(samples)
    cpp = output / 'corner-probe.cpp'; cpp.write_text(CPP)
    binary = output / 'corner-probe'
    compiled = subprocess.run(['clang++', '-std=c++17', '-O2', '-I', str(native), str(cpp), str(native / 'terrain.cpp'), str(native / 'air.cpp'), '-o', str(binary)], capture_output=True, text=True)
    (output / 'build.log').write_text(compiled.stdout + compiled.stderr)
    assert compiled.returncode == 0, compiled.stderr
    result = subprocess.run([str(binary), *map(str, inputs)], capture_output=True, text=True)
    (output / 'native-samples.tsv').write_text(result.stdout)
    assert result.returncode == 0, result.stderr
    records = []
    for line in result.stdout.splitlines():
        fixture, sample, high, clear, objects, outward, back = line.split('\t')
        row = dict(cases[int(fixture)][int(sample)])
        row.update(world_height=float(high), native_terrain_clear=clear == '1', native_with_objects_clear=objects == '1',
                   segment_from_cell_centre=outward == '1', segment_to_cell_centre=back == '1')
        records.append(row)
    categories = Counter()
    for row in records:
        prefix = row['fixture']
        categories[prefix + ':samples'] += 1
        categories[prefix + ':analytic_obstacle_clear'] += row['analytic_obstacle_clear']
        categories[prefix + ':clear_both'] += row['native_with_objects_clear']
        categories[prefix + ':obstacle_clear_but_terrain_rejected'] += row['analytic_obstacle_clear'] and not row['native_terrain_clear']
        categories[prefix + ':clear_but_centre_segment_rejected'] += row['native_with_objects_clear'] and not row['segment_from_cell_centre']
    changed = [name for name, expected in hashes.items() if source.digest(source.ROOT / name) != expected]
    assert not changed
    report = dict(scope='LOCAL diagnostic using unchanged canonical C++ Terrain/air and emitted float32 patch scaled double→float at1.3; fixed source diagonal, exact source-closed rectangles and component water floors. No production frame/binding, army, rendered or all-region support proof.',
                  source_hashes=hashes, source_changed=changed, categories=dict(categories), records=records,
                  limits=['Patch-local coordinates avoid global float-coordinate cancellation; exact production frame/diagonal projection is still required.',
                          'Only source-closed rectangles installed; scenery obstacle/collision owners and effective final projected pieces remain unassembled.',
                          'Analytic obstacle clearance is compared separately; rejected open/obstacle-clear samples expose height-field restrictions, not new source routes.'])
    (output / 'corner-native-diagnostic.json').write_text(json.dumps(report, ensure_ascii=False, indent=2) + '\n')
    print(json.dumps(dict(categories=categories, examples=[row for row in records if row['analytic_obstacle_clear'] and not row['native_terrain_clear']][:8])))


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--surface', type=Path, default=source.HOST / 'Common Source Candidate/GeometryGrade04/source-surface.json')
    parser.add_argument('--out', type=Path, default=source.HOST / 'Common Source Candidate/GeometryGrade04/Local Corner Native Diagnostic')
    args = parser.parse_args()
    main(args.surface.resolve(), args.out.resolve())
