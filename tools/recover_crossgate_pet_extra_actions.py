"""Archive the remaining readable numeric source actions without changing gameplay bindings."""
import argparse
import hashlib
import json
from pathlib import Path
import shutil
import struct
import sys

from PIL import Image
from recover_crossgate_hounds import ROOT,TABLE_WIDTH,index_frame,write_atlas
from crossgate_pet_source_streams import apply_source_stream_extensions

OUT=ROOT/'assets/characters/crossgate/pet_source_extras'
STAGE=ROOT/'build/Other Files/Asset Toolkit/Blue Cross Gate Pets/Extra Source Actions'
REQUESTS=(('original:2820',2),('joy-ex:932',2),('joy-ex:933',2),('ex:1575',2),
          ('puk2:703',2),('v3:1178',2),('ch1:890',4))
ALIASES={'original:2820#pet-10005':'original:2820'}
EXPECTED_ERRORS={(direction,frame):363455+direction*52+frame for direction in range(8) for frame in (0,1)}


def digest(path):return hashlib.sha256(path.read_bytes()).hexdigest()


def decoder(source):
    sys.path.insert(0,str(source/'tools'))
    import cg_assets as cg
    import cg_sounds
    apply_source_stream_extensions(cg)
    return cg,cg_sounds


def protected_files():
    paths=[ROOT/'assets/characters/crossgate/guard_pets'/name for name in ('motions.json','frames.bin','palette.png')]
    paths.append(ROOT/'assets/characters/crossgate/pet_world_scales.json')
    return {str(path.relative_to(ROOT)):digest(path) for path in paths}


def recover(source):
    cg,sounds=decoder(source);before=protected_files()
    unique={};frames=[];palettes=[];rows=[];variants=[];pins={};unavailable=[]
    for key,action in REQUESTS:
        ident,pack,original=cg.actor(key);clips=sorted((clip for clip in original if clip['action']==action),key=lambda clip:clip['direction'])
        assert [clip['direction'] for clip in clips]==list(range(8))
        for info in (cg.GAME_PACKS[pack][1],cg.GAME_PACKS[pack][2],cg.GAME_PACKS[pack][2].replace('Info','').replace('info','')):
            path=cg.SOURCE/info;pins[str(path)]=digest(path)
        metadata=[];palette={(0,0,0,0):0};cache={}
        for clip in clips:
            missing=set();cues=sounds.clip_cues(clip,missing=missing)
            cues.extend(dict(id=0,frame=i,flag=10000,atMs=i*clip['duration']/len(clip['frames']),silent=True)
                        for i,frame in enumerate(clip['frames']) if frame[3]==10000)
            assert not missing and not cues # These exact extra actions carry only original flag0.
            slots=[];start=len(frames)
            for number,frame in enumerate(clip['frames']):
                slot=dict(frame=number,graphic=frame[0],source_frame=list(frame),atMs=number*clip['duration']/len(clip['frames']))
                try:
                    token=(tuple(frame[:3]),clip['palette'],clip['flags'],clip['high'])
                    if token not in cache:
                        image,x,y=cg.frame_parts(key,clip['index'],number)
                        cache[token],palette=index_frame(image,x,y,palette,palettes,unique)
                    slot['packed_frame']=len(frames);frames.append(cache[token])
                except ValueError as error:
                    assert key=='ch1:890' and action==4 and EXPECTED_ERRORS[clip['direction'],number]==frame[0]
                    assert str(error)=='The artwork key for this source has not been recovered yet'
                    slot.update(packed_frame=None,error=str(error))
                    unavailable.append(dict(key=key,action=action,direction=clip['direction'],source_index=clip['index'],**slot))
                slots.append(slot)
            complete=all(slot['packed_frame'] is not None for slot in slots)
            packed_row=len(rows) if complete else None
            if complete:rows.append((start,len(slots),clip['duration']/1000,.0375))
            metadata.append(dict(action=action,direction=clip['direction'],source_index=clip['index'],
                duration_ms=clip['duration'],frames=len(slots),sounds=cues,complete=complete,packed_row=packed_row,
                palette=clip['palette'],flags=clip['flags'],high=clip['high'],source_frame_slots=slots))
        palettes.append(list(palette));variants.append(dict(id=ident,key=key,clips=metadata))
    assert len(rows)==48 and len(frames)==464 and len(unavailable)==16
    pages=write_atlas(STAGE,unique,palettes,rows,frames,2048,TABLE_WIDTH)
    for path in (Path(__file__),Path(__file__).with_name('recover_crossgate_hounds.py'),Path(__file__).with_name('crossgate_pet_source_streams.py'),Path(__file__).with_name('crossgate_pet_source_streams.json')):
        pins[str(path.relative_to(ROOT))]=digest(path)
    files=['frames.bin','palette.png']+[f'atlas-{page}.png' for page in range(pages)]
    data=dict(variants=variants,aliases=ALIASES,actions=[2,4],clip_count=len(rows),frame_count=len(frames),pages=pages,
        table_width=TABLE_WIDTH,sounds={},source_hashes=pins,unavailable_frames=unavailable,
        packed_asset_hashes={name:digest(STAGE/name) for name in files},
        provenance='Original numeric source actions only. Inspector labels Before run/After run do not establish original triggers. No gameplay binding, inferred behavior, picture substitution or missing-frame placeholder. Complete clips have packed_row; partial clips retain exact source time slots and only their readable frames.',
        pixel_size=.0375,world_scale_status='Archive storage density only; no original in-game scale assertion.')
    (STAGE/'motions.json').write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n')
    result=verify(STAGE,source)
    OUT.mkdir(parents=True,exist_ok=True)
    for name in files+['motions.json']:shutil.copy2(STAGE/name,OUT/name)
    assert protected_files()==before,'Active bank or world-scale registry changed during this archive operation'
    result.update(active_bank_and_scale_unchanged=before,authoritative_archive=str(OUT.relative_to(ROOT)))
    (STAGE.parent/'source-extra-action-archive-recovery.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n')
    print(json.dumps(result,ensure_ascii=False,indent=2))


def verify(folder,source):
    cg,sounds=decoder(source);data=json.loads((folder/'motions.json').read_text());rows=list(struct.iter_unpack('<4f',(folder/'frames.bin').read_bytes()))
    assert data['aliases']==ALIASES
    for name,sha in data['packed_asset_hashes'].items():assert digest(folder/name)==sha
    for name,sha in data['source_hashes'].items():
        path=Path(name);assert digest(path if path.is_absolute() else ROOT/path)==sha
    palette=Image.open(folder/'palette.png').convert('RGBA');pages=[Image.open(folder/f'atlas-{i}.png').convert('L') for i in range(data['pages'])]
    checked=missing=complete=0;seen=set()
    for variant in data['variants']:
        ident,_,original=cg.actor(variant['key']);assert ident==variant['id']
        for clip in variant['clips']:
            native=original[clip['source_index']]
            assert (clip['action'],clip['direction'],clip['duration_ms'],clip['frames'])==(native['action'],native['direction'],native['duration'],len(native['frames']))
            assert not clip['sounds'] and sounds.clip_cues(native)==[]
            if clip['complete']:
                start,count,duration,pixel=rows[clip['packed_row']];assert count==len(native['frames']) and abs(duration-native['duration']/1000)<1e-7 and abs(pixel-.0375)<1e-7;complete+=1
            else:assert clip['packed_row'] is None
            for number,slot in enumerate(clip['source_frame_slots']):
                assert slot['source_frame']==list(native['frames'][number]) and slot['frame']==number
                assert abs(slot['atMs']-number*native['duration']/len(native['frames']))<1e-9
                try:image,x,y=cg.frame_parts(variant['key'],native['index'],number)
                except ValueError as error:
                    assert slot['packed_frame'] is None and str(error)==slot['error'];missing+=1;continue
                assert slot['packed_frame'] is not None
                bounds=image.getbbox()
                if bounds:x+=bounds[0];y+=bounds[1];image=image.crop(bounds)
                else:image=Image.new('RGBA',(1,1))
                at=data['clip_count']+slot['packed_frame']*2;rect,placement=rows[at:at+2]
                left,top,width,height=map(int,rect);ox,oy,page,color=map(int,placement);assert (ox,oy)==(x,y)
                indices=pages[page].crop((left,top,left+width,top+height));actual=Image.frombytes('P',indices.size,indices.tobytes());actual.putpalette(palette.crop((0,color,256,color+1)).tobytes(),'RGBA')
                canonical=Image.new('RGBA',image.size);canonical.alpha_composite(image)
                assert actual.convert('RGBA').tobytes()==canonical.tobytes(),(variant['key'],clip['action'],clip['direction'],number)
                seen.add(slot['packed_frame']);checked+=1
    assert complete==48 and checked==464 and missing==16 and len(seen)==data['frame_count']
    return dict(physical_source_forms=7,shared_selection_aliases=1,complete_action2_directions=complete,
        complete_action2_frames=448,partial_action4_directions=8,partial_action4_readable_frames=16,
        exact_unrecoverable_frame_records=data['unavailable_frames'],all_prepared_picture_origin_clock_cue_checks=checked,
        no_picture_fallbacks_or_placeholders=True,pages=data['pages'],asset_hashes=data['packed_asset_hashes'],
        runtime_trigger_contract='Unknown; inspector action labels only. No gameplay controls or active bank changed.')


if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__);parser.add_argument('--source',type=Path,default=ROOT.parent/'Magic Power');parser.add_argument('--verify',action='store_true');args=parser.parse_args()
    if args.verify:print(json.dumps(verify(OUT,args.source),ensure_ascii=False,indent=2))
    else:recover(args.source)
