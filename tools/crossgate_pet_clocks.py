"""Repair only independently proved legacy impact-clock gaps, without touching art."""
import json
from functools import lru_cache
from pathlib import Path

FIXES=Path(__file__).with_name('crossgate_pet_source_clock_fixes.json')
STRIDE=42


@lru_cache(maxsize=1)
def source_cast_fixes():
    path=Path(__file__).with_name('crossgate_pet_source_cast_fixes.json')
    return {row['key']:row for row in json.loads(path.read_text())['forms']} if path.exists() else {}


def restore_source_cast_markers(clip,variant,direction,fixes=None):
    """Add only independently pinned original silent cast markers, without retiming art/audio."""
    key=variant.get('motion_key',variant.get('source_key',variant.get('base_form',variant.get('key'))))
    correction=(source_cast_fixes() if fixes is None else fixes).get(key)
    if correction is None:return
    source=correction['directions'][direction]
    assert source['direction']==direction
    assert variant['id']==correction['id']
    for field in ('source_index','duration_ms','frames'):
        assert clip[field]==source[field],(variant['key'],direction,field,'Pinned original cast clip changed')
    for marker in source['silent_contact_markers']:
        assert marker['flag']==10000 and 0<=marker['frame']<clip['frames']
        assert abs(marker['atMs']-marker['frame']*clip['duration_ms']/clip['frames'])<1e-6
        existing=next((cue for cue in clip['sounds'] if cue['flag']==10000 and abs(cue['atMs']-marker['atMs'])<1e-6),None)
        if existing is None:
            clip['sounds'].append(dict(marker,id=0,silent=True,source_clock_restored=True))
    clip['sounds'].sort(key=lambda cue:cue['atMs'])
    clip['source_clock_correction']='Original silent cast markers restored; see crossgate_pet_source_cast_fixes.json.'


def apply_source_clock_fixes(data,cg,cg_sounds):
    fixes={row['key']:row for row in json.loads(FIXES.read_text())['forms']} if FIXES.exists() else {}
    selected=[variant for variant in data['variants'] if variant['key'] in fixes]
    if not selected:return
    old_stride=data.get('timeline_stride',28)
    timelines=[]
    for skin,variant in enumerate(data['variants']):
        correction=fixes.get(variant['key'])
        if correction:
            key=variant.get('motion_key',variant['key'])
            ident,_,source=cg.actor(key)
            assert ident==variant['id']==correction['id'] and key==correction['motion_key']
            clips={(clip['action'],clip['direction']):clip for clip in source}
            attacks=[]
        for direction in range(8):
            if correction:
                clip=clips[5,direction];missing=set()
                cues=cg_sounds.clip_cues(clip,missing=missing)
                cues += [dict(id=frame[3]%10000,frame=i,flag=frame[3],
                              atMs=i*clip['duration']/len(clip['frames']),missing_audio=True)
                         for i,frame in enumerate(clip['frames']) if frame[3]%10000 in missing]
                cues += [dict(id=0,frame=i,flag=10000,atMs=i*clip['duration']/len(clip['frames']),silent=True)
                         for i,frame in enumerate(clip['frames']) if frame[3]==10000]
                cues.sort(key=lambda cue:cue['atMs'])
                assert all(cue['id'] in {q['id'] for q in variant['attack_directions'][direction]} or cue['id']==0 for cue in cues)
                attacks.append([dict(cue,contact=10000<=cue['flag']<20000) for cue in cues])
                assert any(cue['contact'] for cue in attacks[-1]) and len(cues)<=20
                row=[clip['duration']*.03,len(cues)]
                for cue in attacks[-1]:row.extend((cue['atMs']*.03,cue['id']+(10000 if cue['contact'] else 20000)))
                for metadata in variant.get('clips',[]):
                    if (metadata['action'],metadata['direction'])==(5,direction):metadata['sounds']=cues
            else:
                start=(skin*8+direction)*old_stride
                row=data['timelines'][start:start+old_stride]
            timelines.extend(row+[0]*(STRIDE-len(row)))
        if correction:
            variant['attack_directions']=attacks
            if 'attack' in variant:variant['attack']=attacks[4]
            variant['source_clock_correction']='Explicit source 10000..19999 impact flags; prior sound-only/legacy impacts corrected. See crossgate_pet_source_clock_fixes.json.'
    data['timelines']=timelines
    data['timeline_stride']=STRIDE
    data['source_clock_fixes']=[variant['key'] for variant in selected]
