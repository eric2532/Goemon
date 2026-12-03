"""Bound the proven inside-only dry seams; leave every outside-goal channel intact."""
from array import array
import base64
import hashlib
import heapq
import json
from math import inf,sqrt
from pathlib import Path
import struct
import zlib

ROOT=Path(__file__).resolve().parents[1]
GRADE=ROOT/'build/Other Files/Asset Toolkit/East Gate Region/Il Source Completion/Low Source Candidate/Host/Original100 Candidate/Common Source Candidate/GeometryGrade04'
OUT=GRADE/'Other Owner Interfaces/Inside Grade01'
W,H=840,610
FW,FH=W*2+1,H*2+1
SLOPE=.2


def unpack(row):return zlib.decompress(base64.b64decode(row['deflate']))
def floats(row):
    values=array('f');values.frombytes(unpack(row));return values
def sha(path):return hashlib.sha256(path.read_bytes()).hexdigest()
def f32(value):return struct.unpack('<f',struct.pack('<f',value))[0]
def touch(h):return(h//2,)if h%2==0 else(h//2,h//2+1)


def main():
    source_path=GRADE/'source-surface.json';frame_path=GRADE/'Frames/east_gate-field.json';audit_path=GRADE/'Other Owner Interfaces/Allied Lane/allied-interface-review.json'
    source=json.loads(source_path.read_text());frame=json.loads(frame_path.read_text());audit=json.loads(audit_path.read_text())
    raw_path=ROOT/frame['source_raw_path'].removeprefix('res://');raw=raw_path.read_bytes();assert sha(raw_path)==frame['raw_sha256']==source['raw_sha256']
    paths=[Path(__file__),source_path,frame_path,audit_path,raw_path];before={str(p.relative_to(ROOT)):sha(p)for p in paths}
    n=W*H;bg=struct.unpack_from('<'+str(n)+'H',raw,20);pg=struct.unpack_from('<'+str(n)+'H',raw,20+n*2)
    walk=base64.b64decode(frame['source_native_bits']);opened=lambda i:bool(walk[i>>3]&(1<<(i&7)))
    owned=unpack(source['owned_source_cells']);high,bed,covered=floats(frame['heights']),floats(frame['bed']),unpack(frame['covered']);size=frame['width']
    def local(node):
        hx,hz=node%FW,node//FW;x,z=844-hz,hx-698
        return z*size+x if 0<=x<=(frame['base_columns']-1)*2 and 0<=z<=(frame['base_rows']-1)*2 else None
    def mutable(node):
        hx,hz=node%FW,node//FW
        return local(node)is not None and all(owned[z*W+x]for z in touch(hz)for x in touch(hx)if 0<=x<W and 0<=z<H)
    dry=lambda i:bg[i]not in(0,100)and not 5000<=bg[i]<=5008
    edges=bytearray(FW*FH);nodes=set();bank_nodes=set();protected=set()
    def footprint(i):
        x,z=(i%W)*2,(i//W)*2
        return{zz*FW+xx for zz in range(z-1,z+2)for xx in range(x-1,x+2)if 0<=xx<FW and 0<=zz<FH}
    for i in source['bridge_cells']+[200*W+440]:protected.update(footprint(i))
    for key in frame['bank_cell_heights']:bank_nodes.update(footprint(int(key)))
    for i in range(n):
        if not owned[i]or not(dry(i)or opened(i)and 12500<=pg[i]<12536):continue
        x,z=(i%W)*2,(i//W)*2
        for hz in[z-1,z]:
            for hx in[x-1,x]:
                if not(0<=hx<FW-1 and 0<=hz<FH-1):continue
                at=hz*FW+hx
                if any(local(j)is None for j in[at,at+1,at+FW,at+FW+1]):continue
                edges[at]|=7;edges[at+1]|=2;edges[at+FW]|=1;nodes.update([at,at+1,at+FW,at+FW+1])
    def neighbors(i):
        if edges[i]&1:yield i+1,1.5
        if i%FW and edges[i-1]&1:yield i-1,1.5
        if edges[i]&2:yield i+FW,1.5
        if i>=FW and edges[i-FW]&2:yield i-FW,1.5
        if i%FW and edges[i-1]&4:yield i+FW-1,1.5*sqrt(2.)
        if i>=FW and edges[i-FW]&4:yield i-FW+1,1.5*sqrt(2.)
    fixed_nodes=bank_nodes|protected
    values={node:high[local(node)]if covered[local(node)]or node in fixed_nodes else bed[local(node)]for node in nodes}
    selected=[r for r in audit['records']if r['classification']=='inside_grade_to_existing_east_owner'];assert len(selected)==38
    anchors={}
    for row in selected:
        a,b=row['cell'],row['target'];hx,hz=int(a[0]+b[0]),int(a[1]+b[1])
        for dx,dz in([(0,-1),(0,0),(0,1)]if a[0]!=b[0]else[(-1,0),(0,0),(1,0)]):
            node=(hz+dz)*FW+hx+dx;at=local(node);assert at is not None and abs(high[at]-6.)<.00001
            anchors[node]=6.
    # Neighboring successful edges share the same immutable outside owner;
    # leaving gaps between its existing6m vertices preserves a steep seam.
    for row in audit['records']:
        if row['role']!='dry_open'or row['outside_role']!='dry_open':continue
        a,b=row['cell'],row['target'];hx,hz=int(a[0]+b[0]),int(a[1]+b[1])
        for dx,dz in([(0,-1),(0,0),(0,1)]if a[0]!=b[0]else[(-1,0),(0,0),(1,0)]):
            node=(hz+dz)*FW+hx+dx;at=local(node)
            if node in nodes and at is not None and covered[at]and abs(high[at]-6.)<.00001:anchors[node]=6.
    max_value=max(values.values());min_value=min(values.values())
    def bound(sign):
        limits={node:sign*value for node,value in anchors.items()};pending=[(v,node)for node,v in limits.items()];heapq.heapify(pending)
        ceiling=max_value if sign==1 else-min_value
        while pending:
            value,node=heapq.heappop(pending)
            if value!=limits[node]or value>ceiling+.00001:continue
            for other,length in neighbors(node):
                candidate=value+length*SLOPE
                if candidate<limits.get(other,inf)-1e-12 and candidate<=ceiling+.00001:limits[other]=candidate;heapq.heappush(pending,(candidate,other))
        return limits
    upper,lower=bound(1),bound(-1);changes=[];visual={};conflicts=[]
    for node in upper.keys()|lower.keys():
        if node not in values or not mutable(node):continue
        value=f32(max(min(values[node],upper.get(node,inf)),-lower.get(node,inf)))
        if abs(value-values[node])<=.00001:continue
        if node in fixed_nodes:
            conflicts.append(dict(source_half=[node%FW,node//FW],old=values[node],requested=value,role='fixed existing bank/bridge/paving'));continue
        at=local(node);new_high=value if covered[at]else high[at];new_bed=value if bed[at]!=0 else bed[at]
        changes.append(dict(source_half=[node%FW,node//FW],old_high=high[at],high=new_high,old_bed=bed[at],bed=new_bed,covered=covered[at]))
        if node%FW%2==0 and node//FW%2==0:
            i=(node//FW//2)*W+node%FW//2
            if not opened(i)and pg[i]>=1000:visual[str(i)]=value
    assert not conflicts,conflicts[:5]
    assert all(mutable(row['source_half'][1]*FW+row['source_half'][0])for row in changes)
    assert all(row['source_half'][0]<948 or row['source_half'][1]>542 for row in changes),'No changed vertex can enter the other goal frame overlap'
    changed=[name for name,digest in before.items()if sha(ROOT/name)!=digest];assert not changed
    OUT.mkdir(exist_ok=True)
    report=dict(schema=1,status='PRIVATE offline inside-only grade proposal; no consumer activated',raw_sha256=frame['raw_sha256'],base_field_sha256=sha(frame_path),edge_slope_limit=SLOPE,selected_interface_indices=[r['index']for r in selected],anchors=[dict(source_half=[node%FW,node//FW],height=value)for node,value in sorted(anchors.items())],changes=changes,visual_anchor_overrides=visual,hard_conflicts=conflicts,source_hashes=before,source_changed=changed,scope='Only inferred inside-goal dry terrain/visual grade changes. All outside/shared-border channels, covered bits, original source obstacles, fixed bank/bridge/paving planes, positions, frames and arrivals are preserved. Closed dry art participates only in visual grade; it never becomes a movement connection.')
    (OUT/'inside-grade.json').write_text(json.dumps(report,indent=2)+'\n')
    print(json.dumps(dict(interfaces=len(selected),anchors=len(anchors),changed_vertices=len(changes),closed_visual_anchor_overrides=len(visual),bounds=None if not changes else[min(r['source_half'][0]for r in changes),min(r['source_half'][1]for r in changes),max(r['source_half'][0]for r in changes),max(r['source_half'][1]for r in changes)],hard_conflicts=conflicts)))


if __name__=='__main__':main()
