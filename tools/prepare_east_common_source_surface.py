"""Prepare one PRIVATE source100 surface proposal; never mutate regional products."""
from array import array
import argparse
import base64
from collections import Counter
import hashlib
import heapq
import json
from math import cos,hypot,inf,sin,sqrt
from pathlib import Path
import struct
import sys
import zlib

ROOT=Path(__file__).resolve().parents[1]
REPORT=ROOT/'build/Other Files/Asset Toolkit/East Gate Region'
HOST=REPORT/'Il Source Completion/Low Source Candidate/Host/Original100 Candidate'
DEFAULT_RESTORE=REPORT/'Village Props/Cliff Audit/Source Context Audit/Prototype/field100-restore.json'
WIDTH,HEIGHT=840,610
HALF_WIDTH,HALF_HEIGHT=WIDTH*2+1,HEIGHT*2+1
GEOMETRY_SLOPE=.2


def digest(path):return hashlib.sha256(path.read_bytes()).hexdigest()
def f32(value):return struct.unpack('<f',struct.pack('<f',value))[0]
def goal(x,z):return x>=440 and(z<360 or 636<=x<726 and 312<=z<423 or 529<=x<629 and 20<=z<120)
def blob(values,kind):
    raw=array(kind,values).tobytes()if kind!='B'else bytes(values)
    return{'raw_bytes':len(raw),'deflate':base64.b64encode(zlib.compress(raw,9)).decode()}
def unpack(row):return zlib.decompress(base64.b64decode(row['deflate']))
def cells_at(half):return(half//2,)if half%2==0 else(half//2,half//2+1)


class SourceSurface:
    """Offline proposal used by both frame emitters, not another runtime backend."""
    def __init__(self,bg,pg,walk,bridge_cells):
        self.bg,self.pg,self.walk=bg,pg,walk;self.bridge=set(bridge_cells)
        self.grade_anchors=self.bridge|{200*WIDTH+440}
        assert walk[200*WIDTH+440]and bg[200*WIDTH+440]==1004
        self.owned=bytearray(goal(i%WIDTH,i//WIDTH)or i in self.bridge for i in range(WIDTH*HEIGHT))
        self.water=lambda i:5000<=bg[i]<=5008
        self.bank=lambda i:12500<=pg[i]<12536
        self.control=lambda i:pg[i]in(250,251,252)
        self.dry=lambda i:bg[i]not in(0,100)and not self.water(i)
        # Native control attributes join the shore even when their BG is paving.
        self.wet={i for i in range(WIDTH*HEIGHT)if walk[i]and(self.bank(i)or self.control(i))}
        self.wet_height={};self.components=[];parts=[]
        self.coarse={};self.cache={};self.primary_cells=set()
        remaining=set(self.wet)
        while remaining:
            seed=min(remaining);remaining.remove(seed);part={seed};queue=[seed]
            for i in queue:
                for j in self.neighbors(i):
                    if j in remaining:remaining.remove(j);part.add(j);queue.append(j)
            selected={i for i in part if self.owned[i]}
            if not selected:continue
            primary=any(636<=i%WIDTH<726 and 312<=i//WIDTH<423 for i in part)
            if primary:assert len(part)==2989
            bank_height=2.1 if primary else 6.
            for i in selected:self.wet_height[i]=bank_height
            parts.append(selected)
            if primary:self.primary_cells=selected
            self.components.append({'seed':[seed%WIDTH,seed//WIDTH],'source_cells':len(part),'owned_cells':len(selected),'outside_interface_cells':len(part-selected),'bank_height':bank_height,'water_height':bank_height-.1,'primary':primary})
        self.solve_geometry(parts)

    def footprint_nodes(self,i):
        x,z=(i%WIDTH)*2,(i//WIDTH)*2
        return{hz*HALF_WIDTH+hx for hz in range(z-1,z+2)for hx in range(x-1,x+2)
               if 0<=hx<HALF_WIDTH and 0<=hz<HALF_HEIGHT}

    def geometry_neighbors(self,i):
        edges=self.geometry_edges
        if edges[i]&1:yield i+1,1.5
        if i%HALF_WIDTH and edges[i-1]&1:yield i-1,1.5
        if edges[i]&2:yield i+HALF_WIDTH,1.5
        if i>=HALF_WIDTH and edges[i-HALF_WIDTH]&2:yield i-HALF_WIDTH,1.5
        if i%HALF_WIDTH and edges[i-1]&4:yield i+HALF_WIDTH-1,1.5*sqrt(2.)
        if i>=HALF_WIDTH and edges[i-HALF_WIDTH]&4:yield i-HALF_WIDTH+1,1.5*sqrt(2.)

    def geometry_bound(self,seeds,component_links=False):
        values=array('d',[inf])*(HALF_WIDTH*HALF_HEIGHT);pending=[];expanded=set()
        for i,high in seeds:
            if high<values[i]:values[i]=high;heapq.heappush(pending,(high,i))
        while pending:
            high,i=heapq.heappop(pending)
            if high!=values[i]:continue
            if component_links:
                for component in self.node_components.get(i,[]):
                    if component in expanded:continue
                    expanded.add(component)
                    for j in self.component_nodes[component]:
                        if high<values[j]:values[j]=high;heapq.heappush(pending,(high,j))
            for j,length in self.geometry_neighbors(i):
                candidate=high+GEOMETRY_SLOPE*length
                if candidate<values[j]-1e-12:values[j]=candidate;heapq.heappush(pending,(candidate,j))
        return values

    def solve_geometry(self,parts):
        self.geometry_edges=bytearray(HALF_WIDTH*HALF_HEIGHT);self.geometry_nodes=set();quad_count=0
        for i in range(WIDTH*HEIGHT):
            if not(self.owned[i]and self.walk[i]and(self.dry(i)or self.bank(i))):continue
            x,z=(i%WIDTH)*2,(i//WIDTH)*2
            for hz in[z-1,z]:
                for hx in[x-1,x]:
                    if not(0<=hx<HALF_WIDTH-1 and 0<=hz<HALF_HEIGHT-1):continue
                    at=hz*HALF_WIDTH+hx;quad_count+=1
                    # The source h10-h01 diagonal is a geometric constraint,
                    # never an added walking connection across closed cells.
                    self.geometry_edges[at]|=7;self.geometry_edges[at+1]|=2;self.geometry_edges[at+HALF_WIDTH]|=1
                    self.geometry_nodes.update([at,at+1,at+HALF_WIDTH,at+HALF_WIDTH+1])
        self.component_nodes=[];self.node_components={}
        for component,part in enumerate(parts):
            nodes=set()
            for i in part:
                if self.bank(i)or self.dry(i):nodes.update(self.footprint_nodes(i))
            self.component_nodes.append(nodes)
            for node in nodes:self.node_components.setdefault(node,[]).append(component)
        hard={};self.geometry_conflicts=[]
        def fixed(node,high,role):
            if node in hard and abs(hard[node][0]-high)>.00001:
                self.geometry_conflicts.append({'half_vertex':[node%HALF_WIDTH,node//HALF_WIDTH],'kind':'overlapping_hard_planes','first':hard[node],'second':[high,role]})
            else:hard[node]=(high,role)
        for component,row in enumerate(self.components):
            if row['primary']:
                for node in self.component_nodes[component]:fixed(node,2.1,'primary_bank_or_paving')
        for i in self.grade_anchors:
            for node in self.footprint_nodes(i):fixed(node,6.,'protected_bridge_or_440200_paving')
        seeds=[(node,row['bank_height'])for nodes,row in zip(self.component_nodes,self.components)for node in nodes]
        seeds.extend((node,high)for node,(high,_)in hard.items())
        preferred=self.geometry_bound(seeds,True)
        for node,(high,role)in hard.items():
            if preferred[node]<high-.00001:self.geometry_conflicts.append({'half_vertex':[node%HALF_WIDTH,node//HALF_WIDTH],'kind':'hard_plane_grade_conflict','role':role,'height':high,'upper_bound':preferred[node]})
        planes={node:high for node,(high,_)in hard.items()}
        for row,part,nodes in zip(self.components,parts,self.component_nodes):
            high=min((preferred[node]for node in nodes),default=row['bank_height'])
            row.update(bank_height=high,water_height=high-.1,geometry_datum_upper_bound=high,
                       geometry_bound_distance_model_m=(high-2.1)/GEOMETRY_SLOPE if high<6.-.00001 else None)
            for i in part:self.wet_height[i]=high
            for node in nodes:
                if node in planes and abs(planes[node]-high)>.00001:
                    self.geometry_conflicts.append({'half_vertex':[node%HALF_WIDTH,node//HALF_WIDTH],'kind':'incompatible_component_plane','component':row['seed'],'height':high,'fixed_height':planes[node]})
                else:planes[node]=high
        self.geometry_upper=self.geometry_bound(planes.items())
        self.geometry_lower=self.geometry_bound((node,-high)for node,high in planes.items())
        self.geometry_values={};changed=[];largest=0.
        for node in self.geometry_nodes|planes.keys():
            lower,upper=-self.geometry_lower[node],self.geometry_upper[node]
            if lower>upper+.00001:self.geometry_conflicts.append({'half_vertex':[node%HALF_WIDTH,node//HALF_WIDTH],'kind':'incompatible_vertex_bounds','lower':lower,'upper':upper})
            base,_=self.base(node%HALF_WIDTH,node//HALF_WIDTH)
            value=f32(max(min(base,upper),lower));self.geometry_values[node]=value
            delta=abs(value-base)
            if delta>.00001:changed.append(node);largest=max(largest,delta)
        self.grade_conflicts=sorted({round(row['half_vertex'][1]*.5)*WIDTH+round(row['half_vertex'][0]*.5)for row in self.geometry_conflicts})
        self.upper={i:self.geometry_upper[(i//WIDTH)*2*HALF_WIDTH+(i%WIDTH)*2]for i in self.wet_height}
        self.lower={i:self.geometry_lower[(i//WIDTH)*2*HALF_WIDTH+(i%WIDTH)*2]for i in self.wet_height}
        self.geometry_review={'source_half_quads':quad_count,'represented_vertices':len(self.geometry_nodes),'plane_vertices':len(planes),
                              'maximum_edge_slope':GEOMETRY_SLOPE,'triangle_norm_upper_bound':GEOMETRY_SLOPE*sqrt(2.),
                              'modified_from_base_vertices':len(changed),'maximum_base_delta_model_m':largest,
                              'modified_half_vertex_bounds':None if not changed else[min(n%HALF_WIDTH for n in changed),min(n//HALF_WIDTH for n in changed),max(n%HALF_WIDTH for n in changed),max(n//HALF_WIDTH for n in changed)],
                              'hard_conflicts':self.geometry_conflicts,'anchor_samples':[]}
        for x,z in[(686,193),(686,196)]:
            node=z*2*HALF_WIDTH+x*2;base,_=self.base(x*2,z*2);high=self.geometry_values.get(node,base)
            self.geometry_review['anchor_samples'].append({'cell':[x,z],'base':base,'height':high,'outside_grade_apron':abs(high-base)<.00001})
    def neighbors(self,i):
        x,z=i%WIDTH,i//WIDTH
        for xx,zz in[(x-1,z),(x+1,z),(x,z-1),(x,z+1)]:
            if 0<=xx<WIDTH and 0<=zz<HEIGHT:yield zz*WIDTH+xx
    def coarse_wave(self,x,z):
        key=(x,z)
        if key not in self.coarse:
            sx,sz=x*3.,z*3.;self.coarse[key]=f32(6.+1.6*sin(sx*.014+sz*.008)+1.1*cos(sz*.018-sx*.008))
        return self.coarse[key]
    def base(self,hx,hz):
        x,z=hx//2,hz//2
        if not hx%2 and not hz%2:value=self.coarse_wave(x,z)
        elif not hz%2:value=f32((self.coarse_wave(x,z)+self.coarse_wave(x+1,z))*.5)
        elif not hx%2:value=f32((self.coarse_wave(x,z)+self.coarse_wave(x,z+1))*.5)
        else:value=f32((self.coarse_wave(x+1,z)+self.coarse_wave(x,z+1))*.5)
        return value,0.
    def point(self,hx,hz):
        key=(hx,hz)
        if key in self.cache:return self.cache[key]
        touch=[z*WIDTH+x for z in cells_at(hz)for x in cells_at(hx)if 0<=x<WIDTH and 0<=z<HEIGHT]
        enrolled=[i for i in touch if self.owned[i]]
        if not enrolled:return None
        base,_=self.base(hx,hz);node=hz*HALF_WIDTH+hx
        target=self.geometry_values.get(node,base)
        visual=any(self.dry(i)for i in enrolled)
        land=any(self.walk[i]and(self.dry(i)or self.bank(i))for i in enrolled)
        # A control's centre stays uncovered; its exact source-cell water piece
        # supplies2m without granting nearby closed water or raising it to a bank.
        high=6. if any(i in self.bridge for i in enrolled)else target if land else 0.
        bed=0. if any(i in self.bridge for i in enrolled)else target if visual else 0.
        lower=-self.geometry_lower[node]
        result=(f32(high),f32(bed),int(land),f32(lower if lower!=-inf else 0.))
        self.cache[key]=result;return result
    def role(self,i):
        if i in self.bridge:return'bridge_open'if self.walk[i]else'bridge_closed_or_unrecorded'
        if self.control(i)and self.walk[i]and not self.water(i):return'nonwater_control_'+str(self.pg[i])
        if self.bg[i]in(0,100):return'void_or_unrecorded'
        if self.bank(i):return('wet_bank'if self.water(i)else'bank_nonwater_context')+('_open'if self.walk[i]else'_closed')
        if self.water(i)and self.control(i)and self.walk[i]:return'water_control_'+str(self.pg[i])
        if self.water(i):return'closed_water'if not self.walk[i]else'other_open_water_role'
        return'dry_open'if self.walk[i]else'dry_closed_art'


def main(restore_path,output):
    sys.path.insert(0,str(ROOT.parent/'Magic Power/tools'));import cg_library as lib
    restore=json.loads(restore_path.read_text());raw_path=ROOT/restore['raw_path'].removeprefix('res://')
    paths=[restore_path,raw_path,HOST/'manifest.json',Path(__file__),ROOT/'scripts/forest/forest_freyja_regions.gd']
    paths += [HOST/(a+'-field.json')for a in['east_gate','north_coast']]
    before={str(p.relative_to(ROOT)):digest(p)for p in paths}
    assert digest(raw_path)==restore['raw_sha256'];w,h,bg,pg,_=lib.parse_map(raw_path.read_bytes());assert(w,h)==(WIDTH,HEIGHT)
    bits=base64.b64decode(restore['native_walk_bits']);walk=[bool(bits[i>>3]&(1<<(i&7)))for i in range(w*h)]
    bridge=set()
    for area in['east_gate','north_coast']:bridge.update(json.loads((HOST/(area+'-field.json')).read_text())['protected_bridge_cells'])
    assert len(bridge)==198
    surface=SourceSurface(bg,pg,walk,bridge);half_w,half_h=w*2+1,h*2+1
    output.mkdir(parents=True,exist_ok=True);(output/'.gdignore').touch()
    if surface.geometry_conflicts:
        (output/'geometry-conflicts.json').write_text(json.dumps(surface.geometry_review,indent=2)+'\n')
        raise RuntimeError('Incompatible hard geometry planes; no source surface emitted')
    heights=array('f',[0.])*(half_w*half_h);bed=heights[:];covered=bytearray(len(heights));owned_points=bytearray(len(heights))
    for hz in range(half_h):
        for hx in range(half_w):
            result=surface.point(hx,hz)
            if result is None:continue
            i=hz*half_w+hx;heights[i],bed[i],covered[i],_=result;owned_points[i]=1
    roles=Counter(surface.role(i)for i in range(w*h)if surface.owned[i])
    water=[i for i in range(w*h)if surface.owned[i]and surface.water(i)and surface.control(i)and walk[i]]
    banks=[i for i in range(w*h)if surface.owned[i]and surface.bank(i)]
    conflicts=[]
    for i in water+banks:
        if i not in surface.wet_height:continue
        expected=surface.wet_height[i]-(.1 if i in water else 0.);lower=-surface.lower.get(i,inf)
        # Controls are explicit floors below their bank, not dry-grade anchors.
        if i in water:lower-=.1
        if lower>expected+.00001:conflicts.append({'cell':[i%w,i//w],'role':surface.role(i),'desired_role_height':expected,'bridge_grade_lower_bound':lower})
    changed=[k for k,v in before.items()if digest(ROOT/k)!=v];assert not changed
    data={'schema':3,'status':'PRIVATE offline proposed source-space surface; regional products not replaced','raw_sha256':restore['raw_sha256'],'source_size':[w,h],'half_size':[half_w,half_h],'spacing_source_cells':.5,'spacing_model_m':1.5,'origin_source_cell':[0,0],'world_scale':1.3,'heights':blob(heights,'f'),'bed':blob(bed,'f'),'covered':blob(covered,'B'),'owned_points':blob(owned_points,'B'),'owned_source_cells':blob(surface.owned,'B'),'water_cells':water,'bank_cells':banks,'bridge_cells':sorted(bridge),'role_counts':dict(roles),'components':surface.components,'geometry_grade':surface.geometry_review,'dry_grade_conflict_cells':[[i%w,i//w]for i in surface.grade_conflicts],'bridge_role_height_conflicts':conflicts,'source_hashes':before,'source_changed':changed,'limits':['No local-frame field has consumed this proposal. No Native, player, pet, camera, route or performance acceptance.','Boundary/other-owner constraints, source24bridge raw completion, closed ownership and effective max-piece precedence require projection/review before any activation.','Primary bank2.1m/control2m; whole secondary components prefer6m or their shared-halfgrid geometry bound, whichever is lower; controls sit.1m below. Hard bridge/paving planes remain6m.','The offline open-quarter geometry graph constrains existing shared vertices, including corner-only contacts across closed cells; these are not walking edges and no source-closed cell is opened.','Inferred1:5mesh-edge grading gives a conservative sqrt2*.2triangle-norm ceiling, not a strict1:5surface or original elevation claim. Actual float32 triangle slopes and Native body/segment checks remain required.','Only the necessary grade apron changes; compatible base-wave vertices and the686,193/196base samples remain unchanged. Raw source roles and walk bits are immutable.']}
    p=output/'source-surface.json';p.write_text(json.dumps(data)+'\n')
    summary={k:data[k]for k in['status','raw_sha256','role_counts','components','geometry_grade','dry_grade_conflict_cells','bridge_role_height_conflicts','source_hashes','source_changed','limits']};summary['surface_sha256']=digest(p);summary['prepared_source_half_points']=sum(owned_points);summary['covered_half_points']=sum(covered)
    (output/'review.json').write_text(json.dumps(summary,indent=2)+'\n');print(json.dumps({k:summary[k]for k in['surface_sha256','prepared_source_half_points','covered_half_points','role_counts','bridge_role_height_conflicts']}))


if __name__=='__main__':
    parser=argparse.ArgumentParser();parser.add_argument('--restore',type=Path,default=DEFAULT_RESTORE);parser.add_argument('--out',type=Path,default=HOST/'Common Source Candidate');args=parser.parse_args();main(args.restore.resolve(),args.out.resolve())
