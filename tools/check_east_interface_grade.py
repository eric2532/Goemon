"""Canonical Native before/after replay for the bounded dry interface grade."""
from pathlib import Path
import base64
import csv
import hashlib
import io
import json
import math
import struct
import subprocess
import zlib

ROOT=Path(__file__).resolve().parents[1]
BASE=ROOT/'build/Other Files/Asset Toolkit/East Gate Region/Il Source Completion/Low Source Candidate/Host/Original100 Candidate/Common Source Candidate/GeometryGrade04'
OUT=BASE/'Other Owner Interfaces/Inside Grade01'


def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()


def main():
    patch_path=OUT/'inside-grade.json';patch=json.loads(patch_path.read_text());frame_path=BASE/'Frames/east_gate-field.json';frame=json.loads(frame_path.read_text())
    assert sha(frame_path)==patch['base_field_sha256']and not patch['hard_conflicts']
    baseline=BASE/'Other Owner Interfaces/Allied Lane/private_east_gate-allied-native.bin';raw=bytearray(baseline.read_bytes());assert raw[:8]==b'CGPROD02'
    width=struct.unpack_from('<I',raw,12)[0];assert width==frame['width'];high=list(struct.unpack_from('<'+str(width*width)+'f',raw,80));model_high=list(struct.unpack('<'+str(width*width)+'f',zlib.decompress(base64.b64decode(frame['heights']['deflate']))));covered=zlib.decompress(base64.b64decode(frame['covered']['deflate']));flips=zlib.decompress(base64.b64decode(frame['diagonal_flips']['deflate']))
    changed_indices=set();source_cells=set()
    for row in patch['changes']:
        hx,hz=row['source_half'];x,z=844-hz,hx-698;at=z*width+x;model_high[at]=row['high'];new=struct.unpack('<f',struct.pack('<f',float(row['high'])*1.3))[0]
        if new!=high[at]:changed_indices.add(at)
        high[at]=new;struct.pack_into('<f',raw,80+at*4,new)
        for dz in range(-2,3):
            for dx in range(-2,3):source_cells.add((hx//2+dx,hz//2+dz))
    candidate=OUT/'candidate-allied-native.bin';candidate.write_bytes(raw)
    source_raw=ROOT/frame['source_raw_path'].removeprefix('res://');b=source_raw.read_bytes();bits=base64.b64decode(frame['source_native_bits'])
    def opened(p):
        x,z=p
        return 0<=x<840 and 0<=z<610 and bool(bits[(z*840+x)>>3]&(1<<((z*840+x)&7)))
    edges=set()
    for a in source_cells:
        if not opened(a):continue
        for dx,dz in[(1,0),(0,1),(-1,0),(0,-1),(1,1),(1,-1),(-1,1),(-1,-1)]:
            target=(a[0]+dx,a[1]+dz)
            if not opened(target)or dx and dz and not(opened((a[0]+dx,a[1]))and opened((a[0],a[1]+dz))):continue
            edges.add(tuple(sorted([a,target])))
    inventory=json.loads((BASE/'Binding Fixture/inputs.json').read_text())['outside_interfaces']
    cases=OUT/'all-fixed-and-affected-open-edges.tsv';case_rows=[('fixed',i,tuple(r['cell']),tuple(r['target']))for i,r in enumerate(inventory)]
    case_rows.extend(('adjacent',i,a,b)for i,(a,b)in enumerate(sorted(edges)))
    cases.write_text(''.join(f"{kind}\t{i}\t{a[0]}\t{a[1]}\t{b[0]}\t{b[1]}\n"for kind,i,a,b in case_rows))
    include=ROOT/'build/Other Files/Asset Toolkit/East Gate Region/Village Props/Cliff Audit/Source Context Audit/Prototype/Native Failure Triage/exact_byte_probe.cpp'
    cpp=OUT/'exact-grade-probe.cpp';cpp.write_text('''#define main historical_exact_probe_main
#include "'''+str(include)+'''"
#undef main
int main(int argc,char**argv){if(argc!=4)return2;auto before=load(argv[1]),after=load(argv[2]);Terrain old,now;old.configure(before.current);now.configure(after.current);std::ifstream in(argv[3]);std::string kind;int i,ax,az,bx,bz;
 std::cout<<"kind\\tindex\\tax\\taz\\tbx\\tbz\\tradius\\tbefore\\tafter\\n";
 while(in>>kind>>i>>ax>>az>>bx>>bz)for(float radius:{.25f,.35f,.4967896938f,.60f}){auto a=point(false,float(ax),float(az)),b=point(false,float(bx),float(bz));auto oa=a,ob=b;oa.y=float(old.height(a.x,a.z));ob.y=float(old.height(b.x,b.z));a.y=float(now.height(a.x,a.z));b.y=float(now.height(b.x,b.z));bool previous=old.segment(oa,ob,radius,0)&&old.segment(ob,oa,radius,0),current=now.segment(a,b,radius,0)&&now.segment(b,a,radius,0);
 std::cout<<kind<<'\\t'<<i<<'\\t'<<ax<<'\\t'<<az<<'\\t'<<bx<<'\\t'<<bz<<'\\t'<<radius<<'\\t'<<previous<<'\\t'<<current<<'\\n';}}
'''.replace('return2','return 2'))
    native=ROOT/'native/terrain_math/crowd';build=subprocess.run(['clang++','-std=c++17','-O2','-ffp-contract=off','-fno-fast-math','-I',str(native),str(cpp),str(native/'terrain.cpp'),str(native/'air.cpp'),'-o',str(OUT/'exact-grade-probe')],capture_output=True,text=True);(OUT/'native-build.log').write_text(build.stdout+build.stderr);assert build.returncode==0,build.stderr
    run=subprocess.run([str(OUT/'exact-grade-probe'),str(baseline),str(candidate),str(cases)],capture_output=True,text=True);assert run.returncode==0,run.stderr;(OUT/'native-results.tsv').write_text(run.stdout)
    results=list(csv.DictReader(io.StringIO(run.stdout),delimiter='\t'));regressions=[r for r in results if r['before']=='1'and r['after']=='0'];selected=set(patch['selected_interface_indices']);fixed=[r for r in results if r['kind']=='fixed'];selected_fail=[r for r in fixed if int(r['index'])in selected and r['after']=='0']
    quads={z*width+x for at in changed_indices for z in[at//width-1,at//width]for x in[at%width-1,at%width]if 0<=x<width-1 and 0<=z<width-1};slopes=[]
    for at in quads:
        indices=[at,at+1,at+width,at+width+1]
        if not all(covered[j]for j in indices):continue
        h00,h10,h01,h11=[model_high[j]for j in indices]
        triangles=[(h10-h00,h01-h00),(h11-h01,h11-h10)]if not flips[at]else[(h10-h00,h11-h10),(h11-h01,h01-h00)]
        slopes.extend(math.hypot(x,z)/1.5 for x,z in triangles)
    paths=[Path(__file__),patch_path,frame_path,baseline,source_raw,cpp,include,native/'terrain.cpp',native/'terrain.h',native/'air.cpp'];inputs={str(p.relative_to(ROOT)):sha(p)for p in paths}
    report=dict(selected_interfaces=len(selected),selected_radius_cases=4*len(selected),selected_failures=selected_fail,all_fixed_interfaces_direct_after=sum(all(r['after']=='1'for r in fixed if int(r['index'])==i)for i in range(197)),affected_original_open_edges=len(edges),all_radius_cases=len(results),new_regressions=regressions,covered_triangles_touching_changes=len(slopes),maximum_covered_triangle_slope=max(slopes,default=0),input_hashes=inputs,scope='Canonical Native allied before/after replay of exact Packed arrays. Selected dry grade only; no source layout, covered-bit, outside-channel, obstacle, frame, facing or arrival change. No Godot consumer or activation proof.')
    (OUT/'native-grade-review.json').write_text(json.dumps(report,indent=2)+'\n');print(json.dumps({k:v for k,v in report.items()if k not in['input_hashes','scope']}));assert not regressions and not selected_fail and max(slopes,default=0)<=.35


if __name__=='__main__':main()
