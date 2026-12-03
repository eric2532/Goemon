"""Independent source-role and preservation checks for uninstalled frame data."""
from array import array
import base64
import hashlib
import json
from pathlib import Path
import struct
import zlib

ROOT=Path(__file__).resolve().parents[1]
HOST=ROOT/'build/Other Files/Asset Toolkit/East Gate Region/Il Source Completion/Low Source Candidate/Host/Original100 Candidate'
FOLDER=HOST/'Common Source Candidate/GeometryGrade04/Frames'


def raw_blob(row):return zlib.decompress(base64.b64decode(row['deflate']))
def floats(row):
    result=array('f');result.frombytes(raw_blob(row));return result
def f32(value):return struct.unpack('<f',struct.pack('<f',value))[0]


def main():
    common=json.loads((FOLDER.parent/'source-surface.json').read_text());manifest=json.loads((FOLDER/'manifest.json').read_text())
    inputs=[Path(__file__),FOLDER.parent/'source-surface.json',FOLDER/'manifest.json',FOLDER/'projection-review.json']
    inputs += [p for area in['east_gate','north_coast']for p in[FOLDER/(area+'-field.json'),HOST/(area+'-field.json'),HOST.parent/'Reference'/(area+'-field.json')]]
    source_hashes={str(p.relative_to(ROOT)):hashlib.sha256(p.read_bytes()).hexdigest()for p in inputs}
    restore=json.loads((ROOT/'build/Other Files/Asset Toolkit/East Gate Region/Village Props/Cliff Audit/Source Context Audit/Prototype/field100-restore.json').read_text())
    raw=(ROOT/restore['raw_path'].removeprefix('res://')).read_bytes();w,h=struct.unpack_from('<II',raw,12);n=w*h
    bg=struct.unpack_from('<'+str(n)+'H',raw,20);pg=struct.unpack_from('<'+str(n)+'H',raw,20+2*n)
    walk=base64.b64decode(restore['native_walk_bits']);opened=lambda i:bool(walk[i>>3]&(1<<(i&7)))
    owned=raw_blob(common['owned_source_cells']);bank_cells=set();water_cells=set();nonwater_controls=set()
    expected_banks={i for i in range(n)if owned[i]and opened(i)and 12500<=pg[i]<12536}
    expected_water={i for i in range(n)if owned[i]and opened(i)and 5000<=bg[i]<=5008 and pg[i]in[250,251,252]}
    bridge={zz*(w*2+1)+xx for i in common['bridge_cells']for zz in range((i//w)*2-1,(i//w)*2+2)for xx in range((i%w)*2-1,(i%w)*2+2)}
    common_h,common_b,common_c=floats(common['heights']),floats(common['bed']),raw_blob(common['covered']);fw=common['half_size'][0]
    assertions=[];counts={}
    def check(yes,label,detail=None):
        assertions.append(dict(check=label,passed=bool(yes),detail=detail));assert yes,(label,detail)
    check(not manifest['installed']and not manifest['host_ready'],'Candidates are explicitly uninstalled/unready')
    for area in['east_gate','north_coast']:
        path=FOLDER/(area+'-field.json');d=json.loads(path.read_text());ref=json.loads((HOST.parent/'Reference'/(area+'-field.json')).read_text());old=json.loads((HOST/(area+'-field.json')).read_text())
        for key in['covered','bridges']:
            if isinstance(ref[key],str):ref[key]=json.loads(ref[key])
        check(hashlib.sha256(path.read_bytes()).hexdigest()==manifest['areas'][area]['sha256'],'Manifest pins '+area)
        check(d['schema']==2 and d['requires_component_height_consumers']and not d['water_rectangles'],'Old hardcoded-water consumer cannot silently read new floor rows: '+area)
        check(d['source_native_bits']==restore['native_walk_bits'],'Native source bits preserved: '+area)
        H,B,C=floats(d['heights']),floats(d['bed']),raw_blob(d['covered']);FH,FB,FC=floats(old['heights']),floats(old['bed']),raw_blob(old['covered']);flip=raw_blob(d['diagonal_flips'])
        size=d['width'];coarse=ref['width'];ref_c=ref['covered'];scope=raw_blob(d['scope_bits'])
        projected=outside=protected=0
        def baseline(values,x,z):
            ix,iz=x//2,z//2;at=iz*coarse+ix
            if not x%2 and not z%2:return f32(values[at])
            if not z%2:return f32((values[at]+values[at+1])*.5)
            if not x%2:return f32((values[at]+values[at+coarse])*.5)
            return f32((values[at+1]+values[at+coarse])*.5)
        def baseline_c(x,z):
            # A fine vertex is covered exactly when some valid original coarse
            # quad containing it has all four canonical corners covered.
            for iz in{z//2,(z-1)//2}:
                for ix in{x//2,(x-1)//2}:
                    if 0<=ix<coarse-1 and 0<=iz<coarse-1:
                        at=iz*coarse+ix
                        if all(ref_c[j]for j in[at,at+1,at+coarse,at+coarse+1]):return 1
            return 0
        for z in range(size):
            for x in range(size):
                hx,hz=(948+x,-98+z)if area=='north_coast'else(698+z,844-x);at=z*size+x
                inside=0<=hx<fw and 0<=hz<common['half_size'][1];node=hz*fw+hx
                if inside and node in bridge:
                    assert(H[at],B[at],C[at])==(FH[at],FB[at],FC[at]);protected+=1;continue
                touched=[zz*w+xx for zz in({hz//2}if hz%2==0 else{hz//2,hz//2+1})for xx in({hx//2}if hx%2==0 else{hx//2,hx//2+1})if 0<=xx<w and 0<=zz<h]
                adopt=inside and x<=(d['base_columns']-1)*2 and z<=(d['base_rows']-1)*2 and touched and all(owned[i]for i in touched)
                if adopt:
                    assert(H[at],B[at],C[at])==(common_h[node],common_b[node],common_c[node]);projected+=1
                else:
                    assert(H[at],B[at],C[at])==(baseline(ref['heights'],x,z),baseline(ref['bed'],x,z),baseline_c(x,z)),(area,x,z,'outside baseline');outside+=1
        check(True,'Every projected, frozen-bridge and immutable-baseline channel checked: '+area,dict(projected=projected,bridge=protected,outside=outside))
        check(not any(flip[-size:])and not any(flip[x]for x in range(size-1,len(flip),size)),'Native diagonal border bytes remain zero: '+area)
        check(all(v==0 for v in flip)if area=='north_coast'else set(flip)=={0,1},'Only East carries source-diagonal rotation: '+area)
        actual_water=set()
        for row in d['water_floor_rectangles']:
            x,z,ww,hh=row['rect']
            for zz in range(z,z+hh):
                for xx in range(x,x+ww):
                    i=zz*w+xx;assert i not in actual_water and opened(i)and 5000<=bg[i]<=5008 and pg[i]in[250,251,252];actual_water.add(i)
                    assert row['height']in{component['water_height']for component in common['components']if component['seed']==row['component_seed']}
        expected_local_water={i for i in expected_water if scope[i>>3]&(1<<(i&7))}
        check(actual_water==expected_local_water,'Water rectangles exactly cover strict-BG controls250/251/252 without duplication: '+area,len(actual_water))
        water_cells.update(actual_water)
        actual_banks=set(map(int,d['bank_cell_heights']));check(actual_banks=={i for i in expected_banks if scope[i>>3]&(1<<(i&7))},'Bank map exactly covers native-open bank cells: '+area,len(actual_banks));bank_cells.update(actual_banks)
        for i in range(n):
            if scope[i>>3]&(1<<(i&7))and opened(i)and pg[i]==252 and not 5000<=bg[i]<=5008:
                assert i not in actual_water;nonwater_controls.add(i)
        actual_closed=set()
        for x,z,ww,hh in d['closed_rectangles']:
            for zz in range(z,z+hh):
                for xx in range(x,x+ww):
                    i=zz*w+xx;assert not opened(i)and i not in actual_closed;actual_closed.add(i)
        check(actual_closed=={i for i in range(n)if scope[i>>3]&(1<<(i&7))and not opened(i)},'Closed rectangles preserve exact original closed cells: '+area,len(actual_closed))
        counts[area]=dict(projected_vertices=projected,preserved_bridge_vertices=protected,immutable_other_vertices=outside,water_cells=len(actual_water),bank_cells=len(actual_banks))
    check(water_cells==expected_water,'Both frame unions retain every owned strict-BG water control',len(water_cells))
    check(bank_cells==expected_banks,'Both frame unions retain every owned open bank',len(bank_cells))
    check({245*w+696,247*w+696}<=nonwater_controls,'Both approved primary nonwater252 paving cells stay out of water floors')
    report=json.loads((FOLDER/'projection-review.json').read_text())
    check(len(report['outside_owner_open_edges'])==197 and len({tuple(x['cell']+x['target'])for x in report['outside_owner_open_edges']})==197,'All197 other-owner open edges remain explicit')
    check(not report['shared_stencils']['mismatches'],'All source float stencil comparisons match inside declared scope',report['shared_stencils'])
    check(not report['original_open_cells_outside_both_visual_envelopes'],'Both visual envelopes retain all owned original-open cells')
    changed=[name for name,expected in source_hashes.items()if hashlib.sha256((ROOT/name).read_bytes()).hexdigest()!=expected];assert not changed
    result=dict(checks=len(assertions),failures=0,assertions=assertions,counts=counts,union_water_roles={str(role):sum(pg[i]==role for i in water_cells)for role in[250,251,252]},nonwater_controls_retained=len(nonwater_controls),source_hashes=source_hashes,source_changed=changed,
                scope='Independent uninstalled data/schema/role/immutable-channel checks. No production Native, winning-piece, player/pet, rendered or route proof.')
    (FOLDER/'independent-projection-check.json').write_text(json.dumps(result,indent=2)+'\n');print(json.dumps({k:result[k]for k in['checks','failures','counts','union_water_roles','nonwater_controls_retained']}))


if __name__=='__main__':main()
