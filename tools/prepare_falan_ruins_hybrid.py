"""Source59510 hybrid masonry. Original pixels and grid stay read-only.

Reunite foreground crests with their lower background masonry. Explicit architecture masks supply height; native paving is never a height source.
"""
import base64
import hashlib
import json
import math
import struct
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter
import recover_elsa_island as source
from prepare_elsa_gate import native_layers
from prepare_elsa_props import nearest_material_paint

ROOT=source.ROOT
OUT=ROOT/'assets/maps/falan/elsa/ruins_hybrid'
REPORT=ROOT/'build/Other Files/Asset Toolkit/Falan Ruins/Hybrid'
V=math.sqrt(2*((32/3)**2-8**2))


def packed(values):return base64.b64encode(struct.pack('<%sf'%len(values),*values)).decode()
def point(u,v,h):return [u*3/64-(v+h*V)/16,h,u*3/64+(v+h*V)/16]
def digest(im):return hashlib.sha256(im.tobytes()).hexdigest()


def prepare():
    OUT.mkdir(parents=True,exist_ok=True);REPORT.mkdir(parents=True,exist_ok=True)
    props=json.loads((ROOT/'assets/maps/falan/elsa/props/data.json').read_text())
    # Full native cylinder, including the lower courses stored in BG, not just175's CUT triangle.
    rect=(3940,-1680,4096,-1280);fg,bg=native_layers(props['maps']['59510'],rect,59510)
    original=bg.copy();original.alpha_composite(fg)
    mask=Image.new('L',original.size);draw=ImageDraw.Draw(mask)
    draw.polygon([(u-rect[0],v-rect[1]) for u,v in [(3960,-1573),(3965,-1600),(3991,-1615),(4000,-1626),(4030,-1628),(4060,-1610),(4076,-1580),(4087,-1550),(4087,-1330),(4077,-1314),(4050,-1299),(4020,-1290),(3996,-1293),(3996,-1415),(3961,-1455)]],fill=255)
    # Keep the original three-lamp crest, including its narrow stem and transparent gaps.
    group=props['groups']['175'];page=Image.open(ROOT/f"assets/maps/falan/elsa/props/atlas-{group['page']}.png").convert('RGBA')
    x,y,w,h=group['rect'];upper=page.crop((x,y,x+w,y+h))
    for yy in range(0,75):
        for xx in range(165,244):
            if upper.getpixel((xx,yy))[3]:mask.putpixel((3840+xx-rect[0],yy),255)
    art=original.copy();art.putalpha(mask);art.save(OUT/'entrance-turret.png');original.save(REPORT/'entrance-original-context.png')
    # Physical round footprint from the original deck ellipse:128px wide x96px deep.
    cx=4028.;rx=64.;ry=48.;foot=-1340.;deck=-1556.;height=(foot-deck)/V
    def height_at(u,v):
        arc=math.sqrt(max(0,1-max(-1,min(1,(u-cx)/rx))**2))
        return max(0,(foot+ry*arc-v)/V)
    vertices=[];uv=[]
    def emit(pixels):
        pts=[point(rect[0]+x,rect[1]+y,height_at(rect[0]+x,rect[1]+y)) for x,y in pixels]
        for i in [0,1,2,0,2,3]:vertices.extend(pts[i]);uv.extend((pixels[i][0]/art.width,pixels[i][1]/art.height))
    step=4
    for y in range(180,art.height,step):
        for x in range(0,art.width,step):
            if mask.crop((x,y,x+step,y+step)).getbbox():emit([(x,y),(x+step,y),(x+step,y+step),(x,y+step)])
    # Hidden continuation uses only neutral original cylinder masonry, never paving.
    rear=original.crop((4020-rect[0],-1500-rect[1],4044-rect[0],-1444-rect[1])).convert('RGB');rear.save(OUT/'entrance-masonry.png')
    body=[];bodyuv=[];turret_radius=rx/(math.sqrt(2)*32/3);centre=point(cx,foot,0)
    for i in range(64):
        a=2*math.pi*i/64;b=2*math.pi*(i+1)/64
        # Rear half lies behind the source-visible cylinder in native projection.
        pts=[]
        for angle,level in [(a,0),(a,height),(b,height),(b,0)]:
            s=math.cos(angle)*(turret_radius-.025);d=-math.sin(angle)*(turret_radius-.025)
            pts.append([centre[0]+(s-d)/math.sqrt(2),level,centre[2]+(s+d)/math.sqrt(2)])
        for k in [0,1,2,0,2,3]:body.extend(pts[k]);bodyuv.extend([(i/4,4),(i/4,0),((i+1)/4,0),((i+1)/4,4)][k])
    #175's remaining left wall is kept until its own review; no global prop replacement.
    cut=upper.copy()
    for y in range(h):
        for x in range(w):
            mx=3840+x-rect[0];my=-1680+y-rect[1]
            if 0<=mx<mask.width and 0<=my<mask.height and mask.getpixel((mx,my)):cut.putpixel((x,y),(0,0,0,0))
    cut.save(OUT/'entrance-wall-fragment.png')
    # Coherent ring and inset deck: native paint on measured volumes, no pixel-height spikes.
    nearest_material_paint(upper.crop((159,59,181,67))).save(OUT/'entrance-cap-stone.png')
    crown_vertices=[];crown_uv=[];deck_vertices=[];deck_uv=[]
    def world_at(angle,radius_,level):
        across=math.cos(angle)*radius_;depth=math.sin(angle)*radius_
        return [centre[0]+(across-depth)/math.sqrt(2),level,centre[2]+(across+depth)/math.sqrt(2)]
    def crown_quad(points,deck_face=False):
        for k in ([0,1,2,0,2,3] if deck_face else [0,2,1,0,3,2]):
            p=points[k]
            if not deck_face:
                crown_vertices.extend(p)
                horizontal=abs(points[0][1]-points[1][1])<.001 and abs(points[0][1]-points[2][1])<.001
                crown_uv.extend((p[0]*.7,p[2]*.7) if horizontal else ((p[0]+p[2])*.5,-p[1]*1.4))
                continue
            deck_vertices.extend(p)
            u=(p[0]+p[2])*32/3;v=(p[2]-p[0])*8-p[1]*V
            deck_uv.extend(((u-rect[0])/art.width,(v-rect[1])/art.height))
    outer=turret_radius;inner=outer-.72;low=height-.3
    for i in range(64):
        a=math.tau*i/64;b_=math.tau*(i+1)/64;top=height+(2.2 if i%8<4 else .6)
        crown_quad([world_at(a,outer,low),world_at(a,outer,top),world_at(b_,outer,top),world_at(b_,outer,low)])
        crown_quad([world_at(b_,inner,low),world_at(b_,inner,top),world_at(a,inner,top),world_at(a,inner,low)])
        crown_quad([world_at(a,outer,top),world_at(a,inner,top),world_at(b_,inner,top),world_at(b_,outer,top)])
        previous=height+(2.2 if (i-1)%8<4 else .6)
        if previous!=top:crown_quad([world_at(a,inner,min(previous,top)),world_at(a,outer,min(previous,top)),world_at(a,outer,max(previous,top)),world_at(a,inner,max(previous,top))])
        crown_quad([world_at(a,0,height-.08),world_at(a,inner,height-.08),world_at(b_,inner,height-.08),world_at(b_,0,height-.08)],True)
    lamp=upper.copy();lamp.putalpha(Image.new('L',lamp.size))
    for yy in range(58):
        for xx in range(165,244):lamp.putpixel((xx,yy),upper.getpixel((xx,yy)))
    lamp.save(OUT/'entrance-lamps.png');lamp_vertices=[];lamp_uv=[]
    for px,py in [(0,0),(256,0),(256,384),(0,0),(256,384),(0,384)]:
        u=3840+px;v=-1680+py;lamp_vertices.extend(point(u,v,(foot-ry-v)/V));lamp_uv.extend((px/256,py/384))
    crown_rows=[{'name':'EntranceCrown','paint':'entrance-cap-stone.png','vertices':packed(crown_vertices),'uv':packed(crown_uv)},
                {'name':'EntranceDeck','paint':'entrance-turret.png','vertices':packed(deck_vertices),'uv':packed(deck_uv)},
                {'name':'EntranceLamps','paint':'entrance-lamps.png','vertices':packed(lamp_vertices),'uv':packed(lamp_uv)}]
    # Source paving fragments stay on their existing ground plane. Other route
    # fragments use a native-grid foot and a narrow edge instead of striped slabs.
    ground_groups={str(i) for i in [167,168,169,170,172,173,174,176,177,178,179,180,181,182,190,193,194,197,199,200,201,202]}
    fits={}
    for placement in props['maps']['59510']:
        token=placement['group']
        if not 147<=int(token)<=204 or token=='175':continue
        group_=props['groups'][token]
        fits[token]={'ground':token in ground_groups,'depth':.10,
                     'source_rgba_sha256':group_['rgba_sha256']}
    # Central blue rotunda: the original roof is an oblate dome, not a tall card.
    blue=props['groups']['152'];bx,by,bw,bh=blue['rect']
    roof_art=Image.open(ROOT/f"assets/maps/falan/elsa/props/atlas-{blue['page']}.png").convert('RGBA').crop((bx,by,bx+bw,by+bh))
    roof_art.save(OUT/'central-blue-roof.png')
    dcx=6547.;dfoot=-957.;rim=-1060.;drx=87.;dry=drx*.75;radius=drx/(math.sqrt(2)*32/3);dh=(dfoot-rim)/V
    centre_=point(dcx,dfoot,0)
    roof_vertices=[];roof_uv=[]
    def project(p):return ((p[0]+p[2])*32/3,(p[2]-p[0])*8-p[1]*V)
    for ring in range(16):
        for segment in range(64):
            points=[]
            for rho,angle in [(ring/16,segment*math.tau/64),((ring+1)/16,segment*math.tau/64),((ring+1)/16,(segment+1)*math.tau/64),(ring/16,(segment+1)*math.tau/64)]:
                across=radius*rho*math.cos(angle);depth=radius*rho*math.sin(angle)
                points.append([centre_[0]+(across-depth)/math.sqrt(2),dh+3.5*(1-rho*rho),centre_[2]+(across+depth)/math.sqrt(2)])
            for k in [0,1,2,0,2,3]:
                roof_vertices.extend(points[k]);u,v=project(points[k]);roof_uv.extend(((u-6400)/bw,(v+1152)/bh))
    body_rect=(6450,-1090,6644,-880);f,b=native_layers(props['maps']['59510'],body_rect,59510);b.alpha_composite(f)
    facade=Image.new('RGBA',b.size);facade_vertices=[];facade_uv=[]
    def body_height(u,v):
        t=max(-1,min(1,(u-dcx)/(drx+5)));return max(0,(dfoot+(drx+5)*.75*math.sqrt(max(0,1-t*t))-v)/V)
    for yy in range(b.height):
        for xx in range(b.width):
            u=xx+body_rect[0];v=yy+body_rect[1];t=(u-dcx)/(drx+5)
            if abs(t)>1:continue
            arc=math.sqrt(max(0,1-t*t));top=rim+dry*arc-4;bottom=dfoot+(drx+5)*.75*arc+3
            r,g,bl,a=b.getpixel((xx,yy))
            column=any(abs(u-column)<7 for column in [6468,6518,6571,6627])
            if top<=v<=bottom and (v<=bottom-25 or column) and a and not (g>r*1.28 and g>bl*1.45 and g>65):facade.putpixel((xx,yy),(r,g,bl,a))
    facade.save(OUT/'central-rotunda-facade.png')
    for yy in range(0,b.height,4):
        for xx in range(0,b.width,4):
            if not facade.getchannel('A').crop((xx,yy,xx+4,yy+4)).getbbox():continue
            pixels=[(xx,yy),(min(xx+4,b.width),yy),(min(xx+4,b.width),min(yy+4,b.height)),(xx,min(yy+4,b.height))]
            for k in [0,1,2,0,2,3]:
                x_,y_=pixels[k];u=x_+body_rect[0];v=y_+body_rect[1]
                facade_vertices.extend(point(u,v,body_height(u,v)));facade_uv.extend((x_/b.width,y_/b.height))
    extras=[{'name':'CentralBlueDome','source_graphic':300968,'paint':'central-blue-roof.png','vertices':packed(roof_vertices),'uv':packed(roof_uv)},
            {'name':'CentralRotundaFacade','source_graphic':300968,'paint':'central-rotunda-facade.png','vertices':packed(facade_vertices),'uv':packed(facade_uv)}]
    data={'map':59510,'fits':fits,'groups':['175','152'],'rect':rect,'source_rgba_sha256':group['rgba_sha256'],'art_sha256':digest(art),
          'meshes':[{'name':'EntranceTurret','paint':'entrance-turret.png','vertices':packed(vertices),'uv':packed(uv)},
                    {'name':'EntranceTurretRear','paint':'entrance-masonry.png','vertices':packed(body),'uv':packed(bodyuv)}]+crown_rows+extras,
          'footprint':{'centre':[cx,foot],'radius':turret_radius,'deck_height':height},
          'limits':['Hidden rear masonry and cylinder depth inferred from native deck ellipse; no original3D geometry exists.']}
    (OUT/'data.json').write_text(json.dumps(data,separators=(',',':'))+'\n')
    print('RUINS_HYBRID',len(vertices)//9,'painted triangles',len(body)//9,'rear triangles','ground unchanged')

if __name__=='__main__':prepare()
