"""Stage/publish the independently proved silent original cast-marker metadata repair."""
import argparse
import hashlib
import json
from pathlib import Path

from recover_crossgate_mantises import casting_timeline,ROOT
from crossgate_pet_clocks import source_cast_fixes

REPORT=ROOT/'build/Other Files/Asset Toolkit/Blue Cross Gate Pets'
BANK=ROOT/'assets/characters/crossgate/guard_pets/motions.json'
STAGED=REPORT/'final-2532-source-cast-markers.staged.json'
RECEIPT=REPORT/'final-2532-source-cast-marker-publication.json'


def prepare():
    original=BANK.read_bytes();data=json.loads(original)
    before=json.loads(original)
    audit=json.loads((REPORT/'final-2532-raw-original-cast-marker-audit.json').read_text())
    expected={(row['key'],row['direction']) for row in audit['mismatches']}
    assert len(data['variants'])==2532 and len(expected)==2912
    unchanged={key:hashlib.sha256(json.dumps(value,separators=(',',':')).encode()).hexdigest()
               for key,value in data.items() if key not in ('variants','supplementary_clips','cast_timelines','cast_sources','sources')}
    changed=[];fixes=source_cast_fixes()
    for skin,variant in enumerate(data['variants']):
        key=variant.get('motion_key',variant.get('source_key',variant.get('base_form',variant['key'])))
        if key not in fixes:continue
        clips=data.get('supplementary_clips',{}).get(str(skin),variant.get('clips',[]))
        for direction in range(8):
            clip=next(c for c in clips if c['action']==6 and c['direction']==direction and not c.get('unavailable'))
            at=(skin*8+direction)*42;old=data['cast_timelines'][at:at+42]
            row,provenance=casting_timeline(clip,data,skin,direction)
            if old!=row:
                assert (variant['key'],direction) in expected
                data['cast_timelines'][at:at+42]=row
                old_provenance=data['cast_sources'][skin][direction]
                data['cast_sources'][skin][direction]=provenance
                changed.append(dict(skin=skin,key=variant['key'],motion_key=key,direction=direction,
                    old_clock=old,new_clock=row,old_provenance=old_provenance,new_provenance=provenance))
    assert {(row['key'],row['direction']) for row in changed}==expected
    def check_metadata(old,new):
        assert {key:value for key,value in old.items() if key!='clips'}=={key:value for key,value in new.items() if key!='clips'}
        for a,z in zip(old.get('clips',[]),new.get('clips',[])):
            if a['action']!=6:assert a==z;continue
            assert {key:value for key,value in a.items() if key!='sounds'}=={key:value for key,value in z.items() if key not in ('sounds','source_clock_correction')}
            assert all(cue in z['sounds'] for cue in a['sounds'])
            assert all(cue in a['sounds'] or (cue['flag']==10000 and cue['id']==0 and cue.get('source_clock_restored')) for cue in z['sounds'])
    for old,new in zip(before['variants'],data['variants']):check_metadata(old,new)
    for key,old in before.get('supplementary_clips',{}).items():
        check_metadata(dict(clips=old),dict(clips=data['supplementary_clips'][key]))
    for key,digest in unchanged.items():
        assert hashlib.sha256(json.dumps(data[key],separators=(',',':')).encode()).hexdigest()==digest,key
    pins={name:hashlib.sha256((ROOT/name).read_bytes()).hexdigest() for name in (
        'tools/crossgate_pet_source_cast_fixes.json','tools/crossgate_pet_clocks.py','tools/recover_crossgate_mantises.py')}
    for key,value in before['sources'].items():assert data['sources'][key]==value
    data['sources'].update(pins)
    data['source_cast_marker_restoration']=dict(files=pins,proof='final-2532-raw-original-cast-marker-audit.json',
        source_rows=1872,selected_direction_rows=2912,physical_forms=234)
    staged=(json.dumps(data,separators=(',',':'))+'\n').encode();STAGED.write_bytes(staged)
    receipt=dict(forms=2532,changed_cast_direction_rows=len(changed),changed_selected_forms=len({r['key'] for r in changed}),
        physical_source_keys=len(fixes),source_before_sha256=hashlib.sha256(original).hexdigest(),
        staged_sha256=hashlib.sha256(staged).hexdigest(),staged_file=str(STAGED.relative_to(ROOT)),
        unchanged_top_level_fields=list(unchanged),changes=changed,published=False,
        preservation='Only original silent cast cues, cast_timelines and cast_sources metadata changed. Every atlas, palette, frame row, normal attack clock, sound mapping, body, scale and stable selection slot stays byte-identical.')
    RECEIPT.write_text(json.dumps(receipt,ensure_ascii=False,indent=2)+'\n')
    return receipt


def main():
    parser=argparse.ArgumentParser(description=__doc__);parser.add_argument('--publish',action='store_true');args=parser.parse_args()
    receipt=json.loads(RECEIPT.read_text()) if args.publish else prepare()
    if args.publish:
        assert not receipt['published']
        assert hashlib.sha256(BANK.read_bytes()).hexdigest()==receipt['source_before_sha256'],'Current bank changed after staging'
        assert hashlib.sha256(STAGED.read_bytes()).hexdigest()==receipt['staged_sha256'],'Staged metadata changed'
        STAGED.replace(BANK)
        receipt['published']=True;RECEIPT.write_text(json.dumps(receipt,ensure_ascii=False,indent=2)+'\n')
    print(json.dumps({key:value for key,value in receipt.items() if key not in ('changes','unchanged_top_level_fields')},ensure_ascii=False,indent=2))


if __name__=='__main__':main()
