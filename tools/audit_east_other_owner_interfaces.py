"""Read-only replay of the frozen197 source100 other-owner interfaces."""
from pathlib import Path
import collections
import csv
import hashlib
import importlib.util
import io
import json
import math
import struct
import subprocess
import sys

ROOT=Path(__file__).resolve().parents[1]
REPORT=ROOT/'build/Other Files/Asset Toolkit/East Gate Region'
GRADE=REPORT/'Il Source Completion/Low Source Candidate/Host/Original100 Candidate/Common Source Candidate/GeometryGrade04'
OUT=GRADE/'Other Owner Interfaces'


def sha(path):return hashlib.sha256(path.read_bytes()).hexdigest()


def allied():
    folder=OUT/'Allied Lane';path=folder/'allied-payload-review.json';data=json.loads(path.read_text())
    assert not data['failures']and not data['source_changed']
    helper=REPORT/'Village Props/Cliff Audit/Source Context Audit/Prototype/Native Failure Triage/replay_production.py'
    spec=importlib.util.spec_from_file_location('replay_production',helper);module=importlib.util.module_from_spec(spec);spec.loader.exec_module(module)
    inputs={str(p.relative_to(ROOT)):sha(p)for p in[Path(__file__),path,helper,OUT/'physical-owner-review.json']}
    names=['private_east_gate','east_gate','freyja','south_gate'];lookup={(r['owner'],r['index']):r for r in data['actual_binding_endpoints']}
    for area in names:
        packed=module.pack_nav(data['exports'][area]['allied'],inputs,2)
        (folder/(area+'-allied-native.bin')).write_bytes(b'CGPROD02'+struct.pack('<I',0)+packed+packed+struct.pack('<I',0))
    physical=json.loads((OUT/'physical-owner-review.json').read_text());cases=folder/'fixed-cases-and-gd-heights.tsv'
    cases.write_text(''.join('\t'.join(map(str,[r['index'],*r['cell'],*r['target'],*[('nan'if e['gd_height']is None else e['gd_height'])for area in names for e in lookup[(area,r['index'])]['endpoints']]]))+'\n'for r in physical['interfaces']))
    include=REPORT/'Village Props/Cliff Audit/Source Context Audit/Prototype/Native Failure Triage/exact_byte_probe.cpp';cpp=folder/'exact-allied-interface-probe.cpp'
    cpp.write_text('''#define main historical_exact_probe_main
#include "'''+str(include)+'''"
#undef main
Vec3 source_point(int area,float x,float z){constexpr float s=1.3f;if(area<2)return point(false,x,z);if(area==2)return{(z*3-582)*s,0,(1287-x*3)*s};return{(x*3-1269)*s,0,(z*3-606)*s};}
bool actual_body(Terrain& ground,Vec3 p,double gd,float radius){p.y=float(gd)*1.3f;int layer=std::isfinite(p.y)?ground.choose_layer(p):-1;return layer>=0&&ground.clear(p,radius,layer);}
int main(int argc,char**argv){
 if(argc!=6)return2;std::array<Input,4> data={load(argv[1]),load(argv[2]),load(argv[3]),load(argv[4])};std::array<Terrain,4> grounds;for(int i=0;i<4;++i)grounds[i].configure(data[i].current);
 std::ifstream in(argv[5]);int id;float ax,az,bx,bz;const char* names[]={"private_east_gate","east_gate","freyja","south_gate"};
 std::cout<<"index\\tarea\\tradius\\tfrom_height\\ttarget_height\\tfrom_actual_body\\ttarget_actual_body\\tall21clear\\tforward\\treturn\\n";
 while(in>>id>>ax>>az>>bx>>bz){double gd[4][2];std::string token;for(auto& pair:gd)for(auto& value:pair){in>>token;value=std::stod(token);}
  for(int i=0;i<4;++i){auto& ground=grounds[i];auto a=source_point(i,ax,az),b=source_point(i,bx,bz);a.y=float(ground.height(a.x,a.z));b.y=float(ground.height(b.x,b.z));
   for(float radius:{.25f,.35f,.4967896938f,.60f}){bool all=true;for(int sample=0;sample<=20;++sample){float t=float(sample)/20;auto p=source_point(i,ax+(bx-ax)*t,az+(bz-az)*t);p.y=float(ground.height(p.x,p.z));all=all&&std::isfinite(p.y)&&ground.clear(p,radius,0);}
    std::cout<<id<<'\\t'<<names[i]<<'\\t'<<std::setprecision(12)<<radius<<'\\t'<<a.y/1.3<<'\\t'<<b.y/1.3<<'\\t'<<actual_body(ground,a,gd[i][0],radius)<<'\\t'<<actual_body(ground,b,gd[i][1],radius)<<'\\t'<<all<<'\\t'<<ground.segment(a,b,radius,0)<<'\\t'<<ground.segment(b,a,radius,0)<<'\\n';}
  }
 }
}
'''.replace('return2','return 2'))
    native=ROOT/'native/terrain_math/crowd';command=['clang++','-std=c++17','-O2','-ffp-contract=off','-fno-fast-math','-I',str(native),str(cpp),str(native/'terrain.cpp'),str(native/'air.cpp'),'-o',str(folder/'exact-allied-interface-probe')]
    built=subprocess.run(command,capture_output=True,text=True);(folder/'build.log').write_text(built.stdout+built.stderr);assert built.returncode==0,built.stderr
    result=subprocess.run([str(folder/'exact-allied-interface-probe'),*[str(folder/(area+'-allied-native.bin'))for area in names],str(cases)],capture_output=True,text=True);assert result.returncode==0,result.stderr
    (folder/'results.tsv').write_text(result.stdout);native_rows=list(csv.DictReader(io.StringIO(result.stdout),delimiter='\t'));assert len(native_rows)==197*4*4
    parity=[];records=[]
    for row in physical['interfaces']:
        index=row['index'];entry={key:row[key]for key in['index','cell','target','role','outside_role']};entry['owners']={}
        for area in names:
            selected=[r for r in native_rows if int(r['index'])==index and r['area']==area];binding=lookup[(area,index)]
            for j,r in enumerate(selected):
                for endpoint,key in enumerate(['from_actual_body','target_actual_body']):
                    if bool(int(r[key]))!=binding['endpoints'][endpoint]['allied_clear'][j]:parity.append(dict(index=index,owner=area,endpoint=endpoint,radius=r['radius']))
            entry['owners'][area]=dict(all_radii_direct=all(all(bool(int(r[key]))for key in['all21clear','forward','return'])for r in selected),actual_binding_both_endpoints_clear=all(all(e['allied_clear'])for e in binding['endpoints']),heights=[float(selected[0][key])if math.isfinite(float(selected[0][key]))else None for key in['from_height','target_height']])
        owners=entry['owners'];wet='water_control'in row['role']or'water_control'in row['outside_role']or'bank'in row['role']or'bank'in row['outside_role']
        entry['existing_direct_owners']=[area for area in names[1:]if owners[area]['all_radii_direct']]
        entry['classification']='wet_datum_or_city_owner_hold'if wet else'already_allied_direct'if owners['private_east_gate']['all_radii_direct']else'inside_grade_to_existing_east_owner'if owners['east_gate']['all_radii_direct']else'existing_whole_owner_projection_candidate'if entry['existing_direct_owners']else'no_direct_existing_owner_exact_support_review'
        records.append(entry)
    assert not parity,parity[:10]
    for p in[cpp,include,native/'terrain.cpp',native/'terrain.h',native/'air.cpp']:inputs[str(p.relative_to(ROOT))]=sha(p)
    changed=[name for name,digest in inputs.items()if sha(ROOT/name)!=digest];assert not changed
    report=dict(interfaces=197,allied_frame_radius_cases=len(native_rows),actual_binding_endpoint_comparisons=197*4*2*4,actual_binding_parity_mismatches=parity,classifications=dict(collections.Counter(r['classification']for r in records)),records=records,input_hashes=inputs,source_changed=changed,scope='Exact ALLIED Native arrays and canonical C++ replay, checked against every actual GDExtension endpoint query. Earlier generic-lane counts remain separate historical evidence; physical owner selection and bounded repairs are not activated.')
    (folder/'allied-interface-review.json').write_text(json.dumps(report,indent=2,allow_nan=False)+'\n');print(json.dumps({k:report[k]for k in['interfaces','allied_frame_radius_cases','actual_binding_endpoint_comparisons','actual_binding_parity_mismatches','classifications','source_changed']}))


def references():
    physical_path=OUT/'physical-owner-review.json'
    if not physical_path.exists():return
    physical=json.loads(physical_path.read_text());assert physical['failures']==0 and not physical['source_changed']
    helper=REPORT/'Village Props/Cliff Audit/Source Context Audit/Prototype/Native Failure Triage/replay_production.py'
    spec=importlib.util.spec_from_file_location('replay_production',helper);module=importlib.util.module_from_spec(spec);spec.loader.exec_module(module)
    inputs={str(p.relative_to(ROOT)):sha(p)for p in[Path(__file__),physical_path,helper]}
    frames={'private_east_gate':[0,-1,1,0,1251,591],'east_gate':[0,-1,1,0,1251,591],'freyja':[0,1,-1,0,1287,582],'south_gate':[1,0,0,1,1269,606]}
    for area,frame in frames.items():
        entry=physical['exports'][area];assert entry['source_frame']==frame,(area,entry['source_frame'])
        packed=module.pack_nav(entry['native'],inputs,2)
        (OUT/(area+'-reference-native.bin')).write_bytes(b'CGPROD02'+struct.pack('<I',0)+packed+packed+struct.pack('<I',0))
    include=REPORT/'Village Props/Cliff Audit/Source Context Audit/Prototype/Native Failure Triage/exact_byte_probe.cpp'
    cpp=OUT/'exact-reference-owner-probe.cpp'
    cpp.write_text('''#define main historical_exact_probe_main
#include "'''+str(include)+'''"
#undef main
Vec3 source_point(int area,float x,float z){constexpr float s=1.3f;if(area<2)return point(false,x,z);if(area==2)return{(z*3-582)*s,0,(1287-x*3)*s};return{(x*3-1269)*s,0,(z*3-606)*s};}
int main(int argc,char**argv){
 if(argc!=6)return2;std::array<Input,4> data={load(argv[1]),load(argv[2]),load(argv[3]),load(argv[4])};std::array<Terrain,4> grounds;
 for(int i=0;i<4;++i)grounds[i].configure(data[i].current);
 std::ifstream in(argv[5]);int id,ax,az,bx,bz;const char* names[]={"private_east_gate","east_gate","freyja","south_gate"};
 std::cout<<"index\\tarea\\tradius\\tfrom_height\\ttarget_height\\tall21clear\\tforward\\treturn\\n";
 while(in>>id>>ax>>az>>bx>>bz)for(int i=0;i<4;++i){auto& ground=grounds[i];auto a=source_point(i,float(ax),float(az)),b=source_point(i,float(bx),float(bz));a.y=float(ground.height(a.x,a.z));b.y=float(ground.height(b.x,b.z));
  for(float radius:{.25f,.35f,.4967896938f,.60f}){bool all=true;for(int sample=0;sample<=20;++sample){float t=float(sample)/20;auto p=source_point(i,float(ax)+(bx-ax)*t,float(az)+(bz-az)*t);p.y=float(ground.height(p.x,p.z));all=all&&std::isfinite(p.y)&&ground.clear(p,radius,0);}
   std::cout<<id<<'\\t'<<names[i]<<'\\t'<<std::setprecision(12)<<radius<<'\\t'<<a.y/1.3<<'\\t'<<b.y/1.3<<'\\t'<<all<<'\\t'<<ground.segment(a,b,radius,0)<<'\\t'<<ground.segment(b,a,radius,0)<<'\\n';}
 }
}
'''.replace('return2','return 2'))
    native=ROOT/'native/terrain_math/crowd'
    command=['clang++','-std=c++17','-O2','-ffp-contract=off','-fno-fast-math','-I',str(native),str(cpp),str(native/'terrain.cpp'),str(native/'air.cpp'),'-o',str(OUT/'exact-reference-owner-probe')]
    built=subprocess.run(command,capture_output=True,text=True);(OUT/'reference-native-build.log').write_text(built.stdout+built.stderr);assert built.returncode==0,built.stderr
    result=subprocess.run([str(OUT/'exact-reference-owner-probe'),*[str(OUT/(area+'-reference-native.bin'))for area in frames],str(OUT/'fixed-interface-cases.tsv')],capture_output=True,text=True);assert result.returncode==0,result.stderr
    (OUT/'exact-reference-owner-results.tsv').write_text(result.stdout);native_rows=list(csv.DictReader(io.StringIO(result.stdout),delimiter='\t'));assert len(native_rows)==197*4*4
    records=[]
    for original in physical['interfaces']:
        index=original['index'];wet='water_control'in original['role']or'water_control'in original['outside_role']or'bank'in original['role']or'bank'in original['outside_role'];entry={key:original[key]for key in['index','cell','target','role','outside_role']};entry['native']={}
        for area in frames:
            selected=[r for r in native_rows if int(r['index'])==index and r['area']==area]
            heights=[float(selected[0][key])for key in['from_height','target_height']]
            entry['native'][area]=dict(from_height=heights[0]if math.isfinite(heights[0])else None,target_height=heights[1]if math.isfinite(heights[1])else None,all_radii_direct=all(all(bool(int(r[key]))for key in['all21clear','forward','return'])for r in selected))
        native=entry['native'];candidates=[area for area in['east_gate','freyja','south_gate']if native[area]['all_radii_direct']]
        entry['existing_native_owners_direct']=candidates;entry['water_datum_review_separate']=wet
        entry['physics']={}
        for name in['normal_east','freyja','south_gate']:
            samples=[s[name]for s in original['samples']];finite=[s['height']for s in samples if s['hit']]
            entry['physics'][name]=dict(all21hit=len(finite)==21,height_range=[min(finite),max(finite)]if finite else None,outside_endpoint=samples[-1])
        if wet:kind='wet_datum_or_existing_city_owner_hold'
        elif native['private_east_gate']['all_radii_direct']:kind='already_native_direct_preserve_owner'
        elif native['east_gate']['all_radii_direct']:kind='inside_only_grade_to_unchanged_east_owner'
        elif candidates:kind='existing_canonical_owner_projection_review'
        else:kind='no_existing_native_owner_direct_need_exact_physics_support'
        entry['classification']=kind;records.append(entry)
    for p in[cpp,include,ROOT/'native/terrain_math/crowd/terrain.cpp',ROOT/'native/terrain_math/crowd/terrain.h',ROOT/'native/terrain_math/crowd/air.cpp']:inputs[str(p.relative_to(ROOT))]=sha(p)
    changed=[name for name,digest in inputs.items()if sha(ROOT/name)!=digest];assert not changed
    report=dict(status='Read-only complete197 owner comparison; no repair activated',interfaces=197,cases=len(native_rows),classifications=dict(collections.Counter(r['classification']for r in records)),records=records,input_hashes=inputs,source_changed=changed,scope='Actual normal-East physical winners, isolated existing reference terrain/water/bridge resources, and fresh genuine Native payloads. Candidate selection is evidence only, not permission to copy arbitrary higher terrain or city-presentation surfaces into source100 routes.')
    (OUT/'reference-native-owner-review.json').write_text(json.dumps(report,indent=2,allow_nan=False)+'\n');print(json.dumps({k:report[k]for k in['interfaces','cases','classifications','source_changed']}))


def main():
    OUT.mkdir(exist_ok=True)
    inventory_path=GRADE/'Binding Fixture/inputs.json'
    rows=json.loads(inventory_path.read_text())['outside_interfaces']
    assert len(rows)==197 and len({tuple(r['cell']+r['target'])for r in rows})==197
    current_path=GRADE/'Whole Il Controlled Travel/player-pet-review.json'
    baseline_path=GRADE/'Bridge Owners/bridge-owner-review.json'
    current=json.loads(current_path.read_text());baseline=json.loads(baseline_path.read_text())
    assert not current['failures']and not current['source_changed']
    helper=REPORT/'Village Props/Cliff Audit/Source Context Audit/Prototype/Native Failure Triage/replay_production.py'
    spec=importlib.util.spec_from_file_location('replay_production',helper);module=importlib.util.module_from_spec(spec);spec.loader.exec_module(module)
    inputs={str(p.relative_to(ROOT)):sha(p)for p in[Path(__file__),inventory_path,current_path,baseline_path,helper]}
    for area in['east_gate','north_coast']:
        packed=bytearray(b'CGPROD02')+struct.pack('<I',int(area=='north_coast'))
        packed.extend(module.pack_nav(current['exports'][area],inputs,2))
        packed.extend(module.pack_nav(baseline['exports'][area]['actual_original_world'],inputs,2))
        packed.extend(struct.pack('<I',0));(OUT/(area+'-interfaces-native.bin')).write_bytes(packed)
    cases=OUT/'fixed-interface-cases.tsv'
    cases.write_text(''.join(f"{i}\t{r['cell'][0]}\t{r['cell'][1]}\t{r['target'][0]}\t{r['target'][1]}\n"for i,r in enumerate(rows)))
    include=REPORT/'Village Props/Cliff Audit/Source Context Audit/Prototype/Native Failure Triage/exact_byte_probe.cpp'
    cpp=OUT/'exact-interface-probe.cpp'
    cpp.write_text('''#define main historical_exact_probe_main
#include "'''+str(include)+'''"
#undef main
int main(int argc,char**argv){
 if(argc!=4)return2;
 Input e=load(argv[1]),n=load(argv[2]);Terrain ec,eo,nc,no;ec.configure(e.current);eo.configure(e.old);nc.configure(n.current);no.configure(n.old);
 std::ifstream in(argv[3]);int id,ax,az,bx,bz;
 std::cout<<"index\\tarea\\tradius\\tfrom_height\\ttarget_height\\told_from_height\\told_target_height\\tfrom_clear\\ttarget_clear\\tall21clear\\tforward\\treturn\\told_all21clear\\told_forward\\told_return\\toutside_height_delta\\n";
 while(in>>id>>ax>>az>>bx>>bz)for(bool north:{false,true}){
  auto& now=north?nc:ec;auto& old=north?no:eo;
  auto a=point(north,float(ax),float(az)),b=point(north,float(bx),float(bz));double ah=now.height(a.x,a.z),bh=now.height(b.x,b.z),oah=old.height(a.x,a.z),obh=old.height(b.x,b.z);a.y=float(ah);b.y=float(bh);
  auto oa=a,ob=b;oa.y=float(oah);ob.y=float(obh);
  for(float radius:{.25f,.35f,.4967896938f,.60f}){
   bool all=true,old_all=true;
   for(int s=0;s<=20;++s){float t=float(s)/20;auto p=point(north,float(ax)+(bx-ax)*t,float(az)+(bz-az)*t);p.y=float(now.height(p.x,p.z));all=all&&std::isfinite(p.y)&&now.clear(p,radius,0);p.y=float(old.height(p.x,p.z));old_all=old_all&&std::isfinite(p.y)&&old.clear(p,radius,0);}
   std::cout<<id<<'\\t'<<(north?"north_coast":"east_gate")<<'\\t'<<std::setprecision(12)<<radius<<'\\t'<<ah/1.3<<'\\t'<<bh/1.3<<'\\t'<<oah/1.3<<'\\t'<<obh/1.3<<'\\t'<<now.clear(a,radius,0)<<'\\t'<<now.clear(b,radius,0)<<'\\t'<<all<<'\\t'<<now.segment(a,b,radius,0)<<'\\t'<<now.segment(b,a,radius,0)<<'\\t'<<old_all<<'\\t'<<old.segment(oa,ob,radius,0)<<'\\t'<<old.segment(ob,oa,radius,0)<<'\\t'<<(bh-obh)/1.3<<'\\n';
  }
 }
}
'''.replace('return2','return 2'))
    native=ROOT/'native/terrain_math/crowd'
    command=['clang++','-std=c++17','-O2','-ffp-contract=off','-fno-fast-math','-I',str(native),str(cpp),str(native/'terrain.cpp'),str(native/'air.cpp'),'-o',str(OUT/'exact-interface-probe')]
    built=subprocess.run(command,capture_output=True,text=True);(OUT/'native-build.log').write_text(built.stdout+built.stderr);assert built.returncode==0,built.stderr
    result=subprocess.run([str(OUT/'exact-interface-probe'),str(OUT/'east_gate-interfaces-native.bin'),str(OUT/'north_coast-interfaces-native.bin'),str(cases)],capture_output=True,text=True);assert result.returncode==0,result.stderr
    (OUT/'exact-interface-results.tsv').write_text(result.stdout)
    native_rows=list(csv.DictReader(io.StringIO(result.stdout),delimiter='\t'));assert len(native_rows)==197*2*4
    records=[]
    for i,row in enumerate(rows):
        entry=dict(index=i,**row);entry['frames']={}
        for area in['east_gate','north_coast']:
            selected=[r for r in native_rows if int(r['index'])==i and r['area']==area]
            summary={}
            for key in['from_height','target_height','old_from_height','old_target_height','outside_height_delta']:
                value=float(selected[0][key]);summary[key]=value if math.isfinite(value)else None
            summary['radii']=[dict(radius=float(r['radius']),**{k:bool(int(r[k]))for k in['from_clear','target_clear','all21clear','forward','return','old_all21clear','old_forward','old_return']})for r in selected]
            summary['all_radii_direct']=all(r['all21clear']and r['forward']and r['return']for r in summary['radii'])
            summary['all_radii_old_direct']=all(r['old_all21clear']and r['old_forward']and r['old_return']for r in summary['radii'])
            entry['frames'][area]=summary
        east=entry['frames']['east_gate'];wet='water_control'in row['role']or'water_control'in row['outside_role']or'bank'in row['role']or'bank'in row['outside_role']
        entry['static_classification']='already_direct_in_existing_frame'if east['all_radii_direct']else'city_whole_owner_review'if row['role']=='bridge_open'else'wet_owner_and_water_datum_review'if wet else'dry_boundary_grade_or_existing_owner_review'
        records.append(entry)
    for p in[cpp,include,native/'terrain.cpp',native/'terrain.h',native/'air.cpp',native/'math_types.h']:inputs[str(p.relative_to(ROOT))]=sha(p)
    changed=[name for name,digest in inputs.items()if sha(ROOT/name)!=digest];assert not changed
    report=dict(status='Read-only static evidence; no owner installed, no runtime or layout change',interfaces=197,native_radius_frame_cases=len(native_rows),classifications=dict(collections.Counter(r['static_classification']for r in records)),records=records,input_hashes=inputs,source_changed=changed,scope='Exact fixed endpoints and canonical unchanged C++ Native support/segments from genuine Packed exports. Current private owner bytes are source-pinned; original normal-world comparison is explicitly historical. Physical winning owners and facing/arrival handoffs require focused follow-up; no Godot or Host activation in this audit.')
    (OUT/'static-interface-review.json').write_text(json.dumps(report,indent=2,allow_nan=False)+'\n')
    print(json.dumps({k:report[k]for k in['interfaces','native_radius_frame_cases','classifications','source_changed']}))
    references()


if __name__=='__main__':allied()if'--allied'in sys.argv else main()
