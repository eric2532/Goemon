"""Recover every reviewed mantis record and compose a shared guard-pet sprite bank."""
import argparse
import hashlib
import json
import struct
import sys
import wave
from pathlib import Path
from PIL import Image
from recover_crossgate_hounds import ROOT, TABLE_WIDTH, index_frame, index_source_frame, write_atlas
from crossgate_pet_action_fallbacks import effective_clips
from crossgate_pet_source_streams import apply_source_stream_extensions

OUT = ROOT / 'assets/characters/crossgate/mantises'
BANK = ROOT / 'assets/characters/crossgate/guard_pets'
HOUNDS = ROOT / 'assets/characters/crossgate/hounds'
SNOW_HOUND_GUARD = BANK / 'snow_hound_guard'
SNOW_HOUND = 'original:2821'
ACTORS = [(101320+i, f'original:{2867+i}') for i in range(5)] + [
    (108165, 'joy-ex:622'), (108166, 'joy-ex:623'), (108209, 'joy-ex:553'),
    (108443, 'ch1:486'), (109271, 'ch1:688'), (109880, 'puk3:823'),
    (109932, 'puk3:875'), (116563, 'puk3:709'), (117029, 'v3:775'),
    (117137, 'puk3:338')] + [(119195+i, f'ch1:{896+i}') for i in range(5)]
# Archive every source action; the first six match the shared army presentation.
ACTIONS = (0, 3, 5, 8, 10, 1, 2, 6, 9)
COMPANION_CUE_LIMIT = 20
COMPANION_TIMELINE_STRIDE = 2 + COMPANION_CUE_LIMIT * 2

def declared_frame_fallback(profile, clip, frame_index, error, clips):
    """Permit only a declared damaged source frame and a named intact original pose."""
    entry=next((row for row in profile.get('frame_fallbacks',[])
                if (row['action'],row['direction'],row['frame'])==(clip['action'],clip['direction'],frame_index)),None)
    if entry is None:return None
    assert clip['frames'][frame_index][0]==entry['graphic'] and str(error)==entry['error']
    source=clips[entry['source_action'],entry['source_direction']]
    assert 0<=entry['source_frame']<len(source['frames'])
    return source,entry['source_frame'],entry

def declared_source_blank(profile,cg,key,clip,frame_index):
    """Represent only a byte-verified, authored zero-size source sentinel as transparent."""
    _,pack,_=cg.actor(key)
    graphic,dx,dy,_=clip['frames'][frame_index]
    declaration=profile.get('blank_graphics',{}).get(pack,{}).get(str(graphic))
    if declaration is None:return None
    record=cg.graphic_record(pack,graphic)
    assert list(record[:7])==declaration['original'] and record[5:7]==(0,0)
    primary=cg.SOURCE/cg.GAME_PACKS[pack][1].replace('Info','').replace('info','')
    address,length=record[1:3];offset=0 if address in (-1,1) else abs(address)
    candidates=[primary.with_suffix('.bin2'),primary] if address<0 else [primary,primary.with_suffix('.bin2')]
    verified=False
    for path in candidates:
        if path.is_file() and offset+length<=path.stat().st_size:
            with path.open('rb') as stream:stream.seek(offset);payload=stream.read(length)
            if hashlib.sha256(payload).hexdigest()==declaration['sha256']:verified=True;break
    assert verified,(key,graphic,'Authored blank source bytes changed')
    x,y=record[3]+dx,record[4]+dy
    if clip['flags']&1:x=-x
    if clip['flags']&2:y=-y
    return Image.new('RGBA',(1,1)),x,y

def recover(source, actors=ACTORS, out=OUT, xl_ids=range(119195,119200), profiles=None, legacy_contacts=True, cue_limit=None, indexed_source=False):
    sys.path.insert(0, str(source / 'tools'))
    import cg_assets as cg
    import cg_sounds
    decoder_extensions=apply_source_stream_extensions(cg)
    if profiles is not None:
        for profile in profiles.values():
            for pack, corrections in profile.get('graphic_dimensions',{}).items():
                existing=cg.graphic_dimensions().setdefault(pack,{})
                assert all(ident not in existing or existing[ident]==row for ident,row in corrections.items())
                existing.update(corrections)
        cg.graphic_data.cache_clear()
    extra_actions = sorted({c['action'] for _, key in actors for c in cg.actor(profiles[key].get('motion_key',profiles[key].get('source_key',key)))[2]} - set(range(11))) if profiles is not None else []
    actions = ACTIONS + (4, 7) + tuple(extra_actions) if profiles is not None else ACTIONS
    cue_limit = cue_limit or ((15 if legacy_contacts else COMPANION_CUE_LIMIT) if profiles is not None else 13)
    assert cue_limit <= COMPANION_CUE_LIMIT
    unique, rows, frames, palettes, variants, timelines = {}, [], [], [], [], []
    sounds = set()
    portraits = Image.new('RGBA', (5*96, ((len(actors)+4)//5)*96))
    for skin, (ident, key) in enumerate(actors):
        if profiles is not None:print('RECOVER',out.name,ident,key,flush=True)
        form_legacy_contacts=profiles[key].get('legacy_contacts',legacy_contacts) if profiles is not None else legacy_contacts
        source_key=profiles[key].get('source_key',key) if profiles is not None else key
        actor, _, original = cg.actor(source_key)
        assert actor == ident
        portrait_idle=next(c for c in original if c['action']==0 and c['direction']==4)
        motion_key=profiles[key].get('motion_key',source_key) if profiles is not None else key
        if motion_key!=source_key:
            actor, _, original=cg.actor(motion_key)
            assert actor==ident
        declarations=profiles[key].get('action_fallbacks',{}) if profiles is not None else {}
        idle_fallbacks=profiles[key].get('idle_direction_fallbacks',{}) if profiles is not None else {}
        clips = effective_clips(original,declarations,idle_fallbacks) if declarations or idle_fallbacks else {(c['action'], c['direction']): c for c in original}
        assert all(c['action'] in actions for c in original)
        # Keep the chosen archive portrait when its stale motion references need a compatible source.
        image, _, oy = cg.frame_parts(source_key, portrait_idle['index'], 0)
        bounds = image.getbbox()
        # Match hound pixel density; shadows/aura must not shrink the body.
        resolution = 2 if ident in xl_ids else 1
        pixel_size = .0375/resolution
        ground_shift = 10*(resolution-1)
        if profiles is not None:ground_shift += profiles[key].get('ground_shift',0)
        preview = image.crop(bounds); preview.thumbnail((92, 92), Image.Resampling.NEAREST)
        portraits.paste(preview, (skin%5*96+(96-preview.width)//2, skin//5*96+96-preview.height))
        palette = {(0, 0, 0, 0): 0}
        cached, metadata, attacks = {}, [], []
        fallback_tokens,blank_tokens=set(),set()
        applied_fallbacks=[]
        for action in actions:
            for direction in range(8):
                clip = clips.get((action, direction))
                if clip is None:
                    assert action not in actions[:6] or action in profiles[key].get('missing_actions',[])
                    rows.append((0, 0, 1, pixel_size)); continue
                missing = set()
                source_audio=clip.get('fallback_source_audio',True)
                cues = cg_sounds.clip_cues(clip, missing=missing) if source_audio else []
                allowed_missing={265}|set(profiles[key].get('missing_audio',[])) if profiles is not None else set()
                assert not missing-allowed_missing, (ident,key,action,direction,missing)
                sounds.update(c['id'] for c in cues)
                if missing:
                    # Keep verified unavailable sound markers without inventing a sample or changing contact timing.
                    cues += [dict(id=f[3]%10000,frame=i,flag=f[3],atMs=i*clip['duration']/len(clip['frames']),missing_audio=True)
                             for i,f in enumerate(clip['frames']) if f[3]%10000 in missing]
                    cues.sort(key=lambda cue:cue['atMs'])
                if profiles is not None and source_audio and not clip.get('fallback_provenance'):
                    # 10000 is an original impact marker with no accompanying sound.
                    cues += [dict(id=0,frame=i,flag=f[3],atMs=i*clip['duration']/len(clip['frames']),silent=True)
                             for i,f in enumerate(clip['frames']) if f[3]==10000 or (form_legacy_contacts and f[3]==20000)]
                    cues.sort(key=lambda cue:cue['atMs'])
                cues.extend(dict(cue) for cue in clip.get('fallback_cues',[]))
                cues.sort(key=lambda cue:cue['atMs'])
                metadata.append(dict(action=action, direction=direction, source_index=clip['index'],
                                     duration_ms=clip['duration'], frames=len(clip['frames']), sounds=cues))
                if clip.get('fallback_provenance'):
                    metadata[-1].update(source_action=clip['source_action'],fallback_provenance=clip['fallback_provenance'])
                if action == 5:
                    if profiles is not None:
                        cues = [dict(cue, contact=(bool(cue.get('synthetic')) if clip.get('fallback_provenance') else
                                     cue['flag'] >= 10000 and (form_legacy_contacts or cue['flag'] < 20000))) for cue in cues]
                    assert 0 < len(cues) <= cue_limit, (ident,key,len(cues))
                    if profiles is not None:assert any(cue['contact'] for cue in cues),(ident,key,direction)
                    attacks.append(cues)
                    timelines.extend((clip['duration']*.03, len(cues)))
                    for cue in cues:
                        code=cue['id']+(10000 if cue['contact'] else 20000) if profiles is not None else cue['id']
                        timelines.extend((cue['atMs']*.03, code))
                    timelines.extend((0, 0)*(cue_limit-len(cues)))
                rows.append((len(frames), len(clip['frames']), clip['duration']/1000, pixel_size))
                for i, frame in enumerate(clip['frames']):
                    declaration=next((entry for entry in profiles[key].get('frame_fallbacks',[])
                                      if (entry['action'],entry['direction'],entry['frame'])==(action,direction,i)),None) if profiles is not None else None
                    fallback_target=(declaration['source_action'],declaration['source_direction'],declaration['source_frame']) if declaration else None
                    token = (frame[:3], clip['palette'], clip['flags'], clip['high'],fallback_target)
                    if token not in cached:
                        try:
                            if indexed_source:
                                cached[token], palette = index_source_frame(cg, motion_key, clip, i, palette, palettes, unique, ground_shift)
                            else:
                                image, x, y = cg.frame_parts(motion_key, clip['index'], i)
                                cached[token], palette = index_frame(image, x, y-ground_shift, palette, palettes, unique)
                        except ValueError as error:
                            detail=f'{ident} {key} action {action} direction {direction} frame {i}: {error}'
                            blank=declared_source_blank(profiles[key],cg,motion_key,clip,i) if profiles is not None else None
                            fallback=declared_frame_fallback(profiles[key],clip,i,error,clips) if profiles is not None else None
                            if blank is not None:
                                image,x,y=blank
                                cached[token],palette=index_frame(image,x,y-ground_shift,palette,palettes,unique)
                                blank_tokens.add(token)
                            elif fallback is not None:
                                source_clip,source_frame,declaration=fallback
                                if indexed_source:
                                    cached[token],palette=index_source_frame(cg,motion_key,source_clip,source_frame,palette,palettes,unique,ground_shift)
                                else:
                                    image,x,y=cg.frame_parts(motion_key,source_clip['index'],source_frame)
                                    cached[token],palette=index_frame(image,x,y-ground_shift,palette,palettes,unique)
                                fallback_tokens.add(token)
                                print('DECLARED_SOURCE_FRAME_FALLBACK',detail,source_clip['index'],source_frame,flush=True)
                            else:
                                if profiles is None or action in actions[:6]:raise ValueError(detail) from error
                                metadata[-1]['unavailable']=detail
                                rows[-1]=(len(frames),0,clip['duration']/1000,pixel_size)
                                print('UNAVAILABLE_ARCHIVAL_CLIP',detail,flush=True)
                                break
                    if token in fallback_tokens:
                        source_clip,source_frame,_=declared_frame_fallback(profiles[key],clip,i,ValueError(declaration['error']),clips)
                        applied=dict(declaration,source_graphic=source_clip['frames'][source_frame][0])
                        applied_fallbacks.append(applied)
                        metadata[-1].setdefault('frame_fallbacks',[]).append(applied)
                    if token in blank_tokens:metadata[-1].setdefault('authored_blank_frames',[]).append(i)
                    frames.append(cached[token])
        palettes.append(list(palette))
        variant=dict(id=ident, key=key, clips=metadata, attack_directions=attacks,
                     fall_duration=max(clips[10,d]['duration'] for d in range(8))/1000)
        if profiles is not None:variant.update(profiles[key])
        if applied_fallbacks:variant['applied_frame_fallbacks']=applied_fallbacks
        variants.append(variant)
    pages = write_atlas(out, unique, palettes, rows, frames, 2048, TABLE_WIDTH,grouped=profiles is not None)
    portraits.save(out/'portraits.png')
    sound_manifest=json.loads((source/'godot/assets/sounds/manifest.json').read_text())['sounds']
    audio=ROOT/'assets/audio/crossgate'/out.name;audio.mkdir(parents=True,exist_ok=True)
    recovered={}
    for sound in sorted(sounds):
        spec=sound_manifest[str(sound)];path=source/'godot/assets'/spec['file']
        with wave.open(str(path),'rb') as stream:
            assert hashlib.sha256(stream.readframes(stream.getnframes())).hexdigest()==spec['pcmSha256']
        dest=audio/path.name;dest.write_bytes(path.read_bytes())
        recovered[str(sound)]=dict(spec,goemon_file=str(dest.relative_to(ROOT)))
    data=dict(variants=variants,pages=pages,actions=actions,table_width=TABLE_WIDTH,
              clip_count=len(rows),frame_count=len(frames),timelines=timelines,sounds=recovered)
    data['source_stream_extensions']=[{key:value for key,value in extension.items() if key!='already_applied'} for extension in decoder_extensions]
    if profiles is not None:data['timeline_stride']=2+cue_limit*2
    from crossgate_pet_clocks import apply_source_clock_fixes
    apply_source_clock_fixes(data,cg,cg_sounds)
    (out/'motions.json').write_text(json.dumps(data,separators=(',',':'))+'\n')
    if profiles is None:
        recover_snow_hound_guard(cg)
        compose()
    print(f'{len(variants)} {out.name}; {sum(len(v["clips"]) for v in variants)} clips; {len(frames)} frame records; {pages} pages; {len(recovered)} sounds')

def recover_snow_hound_guard(cg):
    _, _, clips = cg.actor(SNOW_HOUND)
    guards = sorted((clip for clip in clips if clip['action'] == 9), key=lambda clip: clip['direction'])
    assert [clip['direction'] for clip in guards] == list(range(8))
    unique, frames, palettes = {}, [], []
    palette = {(0, 0, 0, 0): 0}
    for clip in guards:
        assert len(clip['frames']) == 1
        frame, palette = index_frame(*cg.frame_parts(SNOW_HOUND, clip['index'], 0), palette, palettes, unique)
        frames.append(frame)
    palettes.append(list(palette))
    pages = write_atlas(SNOW_HOUND_GUARD, unique, palettes, [], frames, 2048, TABLE_WIDTH)
    assert pages == 1

def compose():
    """Reference family atlas pages, preserving the stable hound/mantis skin order."""
    folders=[HOUNDS,OUT]
    for name in ['dragon_lizards','bees']:
        folder=OUT.parent/name
        if (folder/'motions.json').exists():folders.append(folder)
    registry=OUT.parent/'companions/catalog.json'
    if registry.exists():
        folders.extend(OUT.parent/'companions'/name for name in json.loads(registry.read_text())['families'])
    clips,frames,variants,timelines,paths,sounds,sources=[],[],[],[],[],{},{}
    palettes=[];palette_offset=0;skin_pages=[];snow_guards={}
    guards,casts,cast_timelines,cast_sources,guard_sources=[],[],[],[],[]
    shared_families=[];desired_keys=[]
    for folder in folders:
        data=json.loads((folder/'motions.json').read_text())
        desired_keys.extend(variant['key'] for variant in data['variants'])
        if data.get('shared_forms'):
            shared_families.append((folder,data))
            continue
        rows=list(struct.iter_unpack('<4f',(folder/'frames.bin').read_bytes()))
        source_palette=Image.open(folder/'palette.png').convert('RGBA')
        for skin in range(len(data['variants'])):
            used=set()
            actions=data.get('actions',ACTIONS[:6])
            for action in ACTIONS[:6]:
                # Some bosses have a one-frame sprint pose; reuse their authored walking loop in that slot.
                source_action=data['variants'][skin].get('run_action',3) if action==3 else action
                for direction in range(8):
                    row=rows[(skin*len(actions)+actions.index(source_action))*8+direction]
                    if action==8 and row[1]==0:
                        # A source with an empty hurt clip keeps its idle art under the shared hit flash.
                        row=rows[(skin*len(actions)+actions.index(0))*8+direction]
                    assert row[1]>0
                    clips.append((row[0]+len(frames)//2,*row[1:]))
                    for frame in range(int(row[0]),int(row[0]+row[1])):
                        used.add(int(rows[data['clip_count']+frame*2+1][2])+len(paths))
            variant=data['variants'][skin]
            cast_source=[]
            guard_source=[]
            for action,destination in [(9,guards),(6,casts)]:
                for direction in range(8):
                    row=rows[(skin*len(actions)+actions.index(action))*8+direction] if action in actions else None
                    clip=next((c for c in variant.get('clips',[]) if c['action']==action and c['direction']==direction and not c.get('unavailable')),None)
                    original=row is not None and row[1]>0 and clip is not None
                    if not original:
                        fallback=0 if action==9 else 5
                        row=rows[(skin*len(actions)+actions.index(fallback))*8+direction]
                    destination.append((row[0]+len(frames)//2,*row[1:]))
                    for frame in range(int(row[0]),int(row[0]+row[1])):
                        used.add(int(rows[data['clip_count']+frame*2+1][2])+len(paths))
                    if action==6:
                        timeline,provenance=casting_timeline(clip if original else None,data,skin,direction)
                        cast_timelines.extend(timeline)
                        cast_source.append(provenance)
                    else:
                        provenance='source action 9' if original else 'idle fallback: no usable prepared source action 9'
                        if original and row[2]<=0:
                            provenance='source static guard: zero-duration single frame' if row[1]==1 else 'held first guard frame fallback: source action 9 has frames but zero duration'
                        guard_source.append(provenance)
            cast_sources.append(cast_source)
            guard_sources.append(guard_source)
            key=variant['key']
            if key == 'original:2823':
                guard=[]
                for direction in range(8):
                    start,count,*_=rows[(skin*len(actions)+actions.index(9))*8+direction]
                    assert count==1
                    frame=int(start)
                    guard.append(frame+len(frames)//2)
                    used.add(int(rows[data['clip_count']+frame*2+1][2])+len(paths))
                snow_guards[len(variants)+skin]=guard
            skin_pages.append(sorted(used))
        for i in range(data['frame_count']):
            rect=rows[data['clip_count']+i*2];x,y,page,palette=rows[data['clip_count']+i*2+1]
            frames.extend((rect,(x,y,page+len(paths),palette+palette_offset)))
        paths.extend('res://'+str((folder/f'atlas-{i}.png').relative_to(ROOT)) for i in range(data['pages']))
        variants.extend(data['variants']);sounds.update(data['sounds'])
        stride=data.get('timeline_stride',28)
        assert stride<=COMPANION_TIMELINE_STRIDE
        for start in range(0,len(data['timelines']),stride):
            timelines.extend(data['timelines'][start:start+stride])
            timelines.extend([0]*(COMPANION_TIMELINE_STRIDE-stride))
        files=['motions.json','frames.bin','palette.png']+[f'atlas-{page}.png' for page in range(data['pages'])]
        if (folder/'portraits.png').exists():files.append('portraits.png')
        for name in files:
            file=folder/name;sources[str(file.relative_to(ROOT))]=hashlib.sha256(file.read_bytes()).hexdigest()
        palettes.append(source_palette);palette_offset+=source_palette.height
    hound_skin=next(i for i,variant in enumerate(variants) if variant['key']==SNOW_HOUND)
    guard_rows=list(struct.iter_unpack('<4f',(SNOW_HOUND_GUARD/'frames.bin').read_bytes()))
    snow_guards[hound_skin]=list(range(len(frames)//2,len(frames)//2+8))
    skin_pages[hound_skin].append(len(paths))
    for direction in range(8):
        rect,(x,y,page,palette)=guard_rows[direction*2:direction*2+2]
        frames.extend((rect,(x,y,page+len(paths),palette+palette_offset)))
    paths.append('res://'+str((SNOW_HOUND_GUARD/'atlas-0.png').relative_to(ROOT)))
    guard_palette=Image.open(SNOW_HOUND_GUARD/'palette.png').convert('RGBA')
    palettes.append(guard_palette);palette_offset+=guard_palette.height
    for file in (SNOW_HOUND_GUARD/'frames.bin',SNOW_HOUND_GUARD/'palette.png',SNOW_HOUND_GUARD/'atlas-0.png'):
        sources[str(file.relative_to(ROOT))]=hashlib.sha256(file.read_bytes()).hexdigest()
    supplementary_clips={}
    supplement=HOUNDS/'source_actions'
    if (supplement/'motions.json').exists():
        data=json.loads((supplement/'motions.json').read_text())
        rows=list(struct.iter_unpack('<4f',(supplement/'frames.bin').read_bytes()))
        frame_offset=len(frames)//2;page_offset=len(paths)
        indices={variant['key']:skin for skin,variant in enumerate(variants)}
        for source_skin,variant in enumerate(data['variants']):
            skin=indices[variant['key']]
            supplementary_clips[str(skin)]=variant['clips']
            for action,destination in [(9,guards),(6,casts)]:
                for direction in range(8):
                    row=rows[(source_skin*len(data['actions'])+data['actions'].index(action))*8+direction]
                    assert row[1]>0
                    destination[skin*8+direction]=(row[0]+frame_offset,*row[1:])
                    for frame in range(int(row[0]),int(row[0]+row[1])):
                        page=int(rows[data['clip_count']+frame*2+1][2])+page_offset
                        if page not in skin_pages[skin]:skin_pages[skin].append(page)
                    if action==6:
                        clip=next(c for c in variant['clips'] if c['action']==6 and c['direction']==direction)
                        timeline,provenance=casting_timeline(clip,data,source_skin,direction)
                        start=(skin*8+direction)*COMPANION_TIMELINE_STRIDE
                        cast_timelines[start:start+COMPANION_TIMELINE_STRIDE]=timeline
                        cast_sources[skin][direction]=provenance
                    else:guard_sources[skin][direction]='source action 9'
            skin_pages[skin].sort()
        for frame in range(data['frame_count']):
            rect=rows[data['clip_count']+frame*2];x,y,page,palette=rows[data['clip_count']+frame*2+1]
            frames.extend((rect,(x,y,page+page_offset,palette+palette_offset)))
        paths.extend('res://'+str((supplement/f'atlas-{i}.png').relative_to(ROOT)) for i in range(data['pages']))
        palette=Image.open(supplement/'palette.png').convert('RGBA')
        palettes.append(palette);palette_offset+=palette.height
        sounds.update(data['sounds'])
        for name in ['motions.json','frames.bin','palette.png']+[f'atlas-{i}.png' for i in range(data['pages'])]:
            file=supplement/name;sources[str(file.relative_to(ROOT))]=hashlib.sha256(file.read_bytes()).hexdigest()
    # Distinct, evidenced pet-number identities reuse every prepared source resource.
    # Append after supplements so even the earliest hounds retain their real cast/guard clips.
    indices={variant['key']:skin for skin,variant in enumerate(variants)}
    for folder,data in shared_families:
        for profile in data['variants']:
            assert profile['key'] not in indices
            base=indices[profile['base_form']]
            original=variants[base]
            for field in ('id','body','visual_scale','xl','ground_shift','portrait_path','portrait_cell'):
                if field in profile and field in original:assert profile[field]==original[field],(profile['key'],field)
            variants.append(dict(original,**profile))
            if 'clips' in original:variants[-1]['clips']=original['clips']
            indices[profile['key']]=len(variants)-1
            clips.extend(clips[base*48:(base+1)*48])
            guards.extend(guards[base*8:(base+1)*8]);casts.extend(casts[base*8:(base+1)*8])
            stride=8*COMPANION_TIMELINE_STRIDE
            timelines.extend(timelines[base*stride:(base+1)*stride])
            cast_timelines.extend(cast_timelines[base*stride:(base+1)*stride])
            skin_pages.append(skin_pages[base].copy())
            guard_sources.append(guard_sources[base].copy());cast_sources.append(cast_sources[base].copy())
            if base in snow_guards:snow_guards[len(variants)-1]=snow_guards[base].copy()
            if str(base) in supplementary_clips:supplementary_clips[str(len(variants)-1)]=supplementary_clips[str(base)]
        file=folder/'motions.json';sources[str(file.relative_to(ROOT))]=hashlib.sha256(file.read_bytes()).hexdigest()
    # Shared resources are resolved after physical sources, but selection slots
    # follow the authoritative family order, including future physical appends.
    assert len(desired_keys)==len(set(desired_keys))==len(variants)
    by_key={variant['key']:skin for skin,variant in enumerate(variants)}
    order=[by_key[key] for key in desired_keys]
    if order!=list(range(len(variants))):
        remap={old:new for new,old in enumerate(order)}
        def reordered(rows,width):
            return [row for skin in order for row in rows[skin*width:(skin+1)*width]]
        variants=[variants[skin] for skin in order]
        clips=reordered(clips,48);guards=reordered(guards,8);casts=reordered(casts,8)
        timelines=reordered(timelines,8*COMPANION_TIMELINE_STRIDE)
        cast_timelines=reordered(cast_timelines,8*COMPANION_TIMELINE_STRIDE)
        skin_pages=[skin_pages[skin] for skin in order]
        guard_sources=[guard_sources[skin] for skin in order];cast_sources=[cast_sources[skin] for skin in order]
        snow_guards={remap[skin]:rows for skin,rows in snow_guards.items()}
        supplementary_clips={str(remap[int(skin)]):rows for skin,rows in supplementary_clips.items()}
    exclusions=Path(__file__).with_name('crossgate_pet_origin_exclusions.json')
    if exclusions.exists():
        excluded=json.loads(exclusions.read_text())['forms']
        by_key={variant['key']:variant for variant in variants}
        for variant in variants:
            base=variant;seen=set()
            while base.get('base_form') in by_key:
                assert base['key'] not in seen,'Cyclic shared pet identity'
                seen.add(base['key']);base=by_key[base['base_form']]
            proof=excluded.get(base['key'])
            if proof:
                variant.update(user_excluded=True,origin_franchise='stone_age',
                    exclusion_reason=proof['reason'],exclusion_evidence=proof['evidence'])
    guard_clip_offset=len(clips)
    cast_clip_offset=guard_clip_offset+len(guards)
    runtime_clips=clips+guards+casts
    table=runtime_clips+frames
    table_width=TABLE_WIDTH
    while (len(table)+table_width-1)//table_width>16384:table_width*=2
    assert table_width<=16384
    table.extend([(0,0,0,0)]*(-len(table)%table_width))
    BANK.mkdir(parents=True,exist_ok=True)
    (BANK/'frames.bin').write_bytes(b''.join(struct.pack('<4f',*r) for r in table))
    palette=Image.new('RGBA',(256,palette_offset));offset=0
    for image in palettes:palette.paste(image,(0,offset));offset+=image.height
    palette_columns=8
    while (palette_offset+palette_columns-1)//palette_columns>16384:palette_columns*=2
    assert palette_columns<=64
    packed_palette=Image.new('RGBA',(256*palette_columns,(palette_offset+palette_columns-1)//palette_columns))
    for row in range(palette_offset):packed_palette.paste(palette.crop((0,row,256,row+1)),((row%palette_columns)*256,row//palette_columns))
    packed_palette.save(BANK/'palette.png')
    if (BANK/'motions.json').exists():
        previous_sounds=json.loads((BANK/'motions.json').read_text())['sounds']
        for ident,old in previous_sounds.items():
            if ident in sounds and old.get('pcmSha256')==sounds[ident].get('pcmSha256'):
                sounds[ident]=old
    combined=dict(variants=variants,atlas_paths=paths,pages=len(paths),table_width=table_width,
                  clip_count=len(runtime_clips),frame_count=len(frames)//2,actions=[0,3,5,8,10,1],
                  timelines=timelines,timeline_stride=COMPANION_TIMELINE_STRIDE,sounds=sounds,sources=sources,skin_pages=skin_pages,palette_rows=palette_offset,
                  snow_guards=snow_guards,guard_clip_offset=guard_clip_offset,cast_clip_offset=cast_clip_offset,
                  cast_timelines=cast_timelines,cast_sources=cast_sources,guard_sources=guard_sources,supplementary_clips=supplementary_clips)
    assert len(clips)==len(variants)*48 and len(timelines)==len(variants)*8*COMPANION_TIMELINE_STRIDE
    (BANK/'motions.json').write_text(json.dumps(combined,separators=(',',':'))+'\n')


def casting_timeline(clip,data,skin,direction):
    """Keep source cast speed; identify the absent server release explicitly."""
    if clip is None:
        stride=data.get('timeline_stride',28)
        start=(skin*8+direction)*stride
        timeline=data['timelines'][start:start+stride]
        profiles=data.get('variants',[])
        attack=next((c for c in profiles[skin].get('clips',[]) if c['action']==5 and c['direction']==direction),{}) if skin<len(profiles) else {}
        provenance=('Goemon combat adaptation from original action '+str(attack['source_action'])+'; no original cast action 6'
                    if attack.get('fallback_provenance') else 'attack fallback: no usable prepared source action 6')
        return timeline+[0]*(COMPANION_TIMELINE_STRIDE-stride),provenance
    if skin<len(data.get('variants',[])):
        from crossgate_pet_clocks import restore_source_cast_markers
        restore_source_cast_markers(clip,data['variants'][skin],direction)
    cues=[dict(cue,contact=10000<=cue['flag']<20000) for cue in clip['sounds']]
    provenance='source action 6 and source release marker'
    if not any(cue['contact'] for cue in cues):
        # shortcut: the client has no server release event; review against original battle footage.
        release=clip['duration_ms']*(clip['frames']-1)/clip['frames']
        marker=next((cue for cue in cues if abs(cue['atMs']-release)<1e-6),None)
        if marker is None:cues.append(dict(id=0,atMs=release,contact=True))
        else:marker['contact']=True
        provenance='provisional release on final source cast frame: server release unavailable'
    cues.sort(key=lambda cue:cue['atMs'])
    assert 0<len(cues)<=COMPANION_CUE_LIMIT,(skin,direction,len(cues))
    timeline=[clip['duration_ms']*.03,len(cues)]
    for cue in cues:timeline.extend((cue['atMs']*.03,cue['id']+(10000 if cue['contact'] else 20000)))
    timeline.extend([0]*(COMPANION_TIMELINE_STRIDE-len(timeline)))
    return timeline,provenance

if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__);parser.add_argument('source',type=Path)
    recover(parser.parse_args().source)
