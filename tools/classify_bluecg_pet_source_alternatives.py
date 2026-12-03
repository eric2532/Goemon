"""Compare every pet-associated alternate source record before considering a new form."""
import argparse
from collections import Counter, defaultdict
import hashlib
import json
from pathlib import Path
import sys
from PIL import Image

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'build/Other Files/Asset Toolkit/Blue Cross Gate Pets'


def apply_native_selection(source, out):
    """Keep art differences, but do not invent an independently selectable ID."""
    path=out/'source-alternative-classification.json'
    result=json.loads(path.read_text())
    latest_path=out/'native-latest-layout-review.json'
    latest={row['key']:row for row in json.loads(latest_path.read_text())}if latest_path.exists()else{}
    proof_path=out/'source-native-id-selection-proof.json'
    proof=json.loads(proof_path.read_text())
    assert len(proof['archive_order'])==9
    order={pack:n for n,pack in enumerate(('original','ex','v3','puk2','puk3','joy','joy-ex','ch1'))}
    catalog=json.loads((source/'data/crossgate/catalog.json').read_text())['entries']
    selected={}
    for row in catalog:
        if row['pack'] not in order:continue
        rank=(order[row['pack']],int(row['key'].split(':')[1]))
        if row['id'] not in selected or rank>selected[row['id']][0]:selected[row['id']]=(rank,row['key'])
    for row in result['records']:
        row['art_comparison_classification']=row.get('art_comparison_classification',row['classification'])
        row['art_comparison_classification']={'independent_appearance_candidate':'sampled_idle_stream_differs',
            'independent_motion_candidate':'matching_idle_full_stream_differs'}.get(row['art_comparison_classification'],row['art_comparison_classification'])
        if row['art_comparison_classification']=='sampled_idle_stream_differs':
            row['reason']='Sampled idle RGBA/anchor streams differ. This alone cannot distinguish a phase/facing reorder, old archive layout, changed anchors or a distinct appearance; native selection and independent pet reference evidence are recorded separately.'
        row['native_selection_proof']=proof_path.name
        native=selected.get(row['id'],(None,None))[1]
        row['native_selected_key']=native
        row['native_selectable_independently']=row['key']==native
        if row['art_comparison_classification'] in ('exact_frame_stream_alias','exact_render_alias'):
            row['classification']=row['art_comparison_classification']
        elif native and row['key']!=native and row['key'].split(':')[0] in order:
            row['classification']='superseded_native_id_layout'
            row['selection_reason']='The native ID lookup overwrites this earlier archive/index row with '+native+'. Its art/motion differences are retained below; the inspected client has no independent ID selection for this old layout. This does not erase any separately identified pet reference.'
        elif row['key']in latest and latest[row['key']]['pixel_different_frames']==0:
            row['classification']='native_metadata_revision_same_art'
            row['selection_reason']='Every decoded original frame has identical cropped RGBA to the existing stable form. The latest native-selected row changes only anchors and/or cue flags, recorded explicitly; it is a metadata revision of the same artwork, not an additional visual form.'
            row['metadata_revision']=latest[row['key']]
        else:
            row['classification']='source_variant_identity_review_blocked'
            row['selection_reason']='Native archive overwrite does not establish that this distinct source layout is superseded. An exact form/reference or source selection parameter is still required.'
        if row.get('wardrobe_contract'):
            row['source_member_role']='player_weapon_or_stance_member'
    result['summary']['classifications']=dict(Counter(row['classification']for row in result['records']))
    result['summary']['art_comparison_classifications']=dict(Counter(row['art_comparison_classification']for row in result['records']))
    result['summary']['native_selection_proof']=proof_path.name
    result['summary']['scope']='All 625 raw records associated with confirmed pet IDs but outside pets.json. Full headers/frame streams are compared first; exact aliases are proved using complete streams/RGBA. Nonidentical samples are not called independent bodies: native duplicate-ID lookup determines superseded layouts, with differing art evidence and wardrobe member contracts retained. Exact external reference matches are evaluated separately.'
    path.write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n')
    print(json.dumps(result['summary'],ensure_ascii=False))


def digest(value):
    return hashlib.sha256(json.dumps(value,separators=(',',':')).encode()).hexdigest()


def signatures(pack,clips):
    rows=sorted(clips,key=lambda c:(c['action'],c['direction']))
    headers=[(c['action'],c['direction'],c['duration'],c['high'],c['palette'],c['flags'],len(c['frames']),[f[1:]for f in c['frames']])for c in rows]
    return dict(header_sha256=digest(headers),frame_stream_sha256=digest((pack,[(c['action'],c['direction'],c['duration'],c['high'],c['palette'],c['flags'],c['frames'])for c in rows])),
                actions=sorted({c['action']for c in clips}),palette_headers=sorted({(c['high'],c['palette'],c['flags'])for c in clips}),clips=len(clips),frames=sum(len(c['frames'])for c in clips))


def classify(source,out,sample_only=False):
    sys.path.insert(0,str(source/'tools'));import cg_assets as cg
    roster=json.loads((out/'raw-pet-id-crossjoin.json').read_text())['records']
    alternatives=[row for row in roster if row['outside_selected_roster']]
    bank=json.loads((ROOT/'assets/characters/crossgate/guard_pets/motions.json').read_text())
    by_id=defaultdict(list)
    for variant in bank['variants']:by_id[variant['id']].append(variant['key'])
    contracts={}
    wardrobe=json.loads((source/'godot/assets/exploration/skins.json').read_text())
    for appearance in wardrobe['skins']:
        for member in appearance['members']:
            for key in member['sources']:
                contracts[key]=dict(appearance_id=appearance['id'],appearance_key=appearance['key'],member_id=member['id'],canonical_key=member['key'],weapon_or_stance=member['label'],sources=member['sources'])
    native_cache={};render_cache={};frame_cache={}
    def native(key):
        if key not in native_cache:
            ident,pack,clips=cg.actor(key);native_cache[key]=(ident,pack,clips,signatures(pack,clips))
        return native_cache[key]
    def frame(key,clip,number):
        ident,pack,_,_=native(key);f=clip['frames'][number]
        token=(ident,pack,clip['high'],clip['palette'],clip['flags'],tuple(f[:3]))
        if token not in frame_cache:
            image,x,y=cg.frame_parts(key,clip['index'],number);bounds=image.getbbox()
            if bounds:image=image.crop(bounds);x+=bounds[0];y+=bounds[1]
            else:return ('transparent',)
            canonical=Image.new('RGBA',image.size);canonical.alpha_composite(image)
            frame_cache[token]=(image.width,image.height,x,y,hashlib.sha256(canonical.tobytes()).hexdigest())
        return frame_cache[token]
    def idle(key):
        _,_,clips,_=native(key);rows=[]
        for clip in sorted((c for c in clips if c['action']==0),key=lambda c:c['direction']):
            for number in sorted({0,len(clip['frames'])//3,len(clip['frames'])*2//3}):
                if clip['frames']:rows.append((clip['direction'],number,frame(key,clip,number)))
        return digest(rows),rows
    def rendered(key):
        if key not in render_cache:
            _,_,clips,_=native(key)
            render_cache[key]=digest([(c['action'],c['direction'],c['duration'],[(f[3],frame(key,c,n))for n,f in enumerate(c['frames'])])for c in sorted(clips,key=lambda c:(c['action'],c['direction']))])
        return render_cache[key]
    results=[]
    for n,row in enumerate(alternatives):
        key=row['key'];record=dict(id=row['id'],key=key,classification='review_candidate',comparison_candidates=row['selected_source_keys'],current_saved_form=key in by_id[row['id']])
        try:
            ident,pack,clips,sig=native(key);record['source_fingerprint']=sig
            candidates=list(dict.fromkeys(row['selected_source_keys']+by_id[row['id']]))
            candidates=[other for other in candidates if other!=key]
            record['comparisons']=[]
            for other in candidates:
                _,_,_,other_sig=native(other)
                comparison=dict(key=other,fingerprint=other_sig,same_header_timing=sig['header_sha256']==other_sig['header_sha256'],same_frame_stream=sig['frame_stream_sha256']==other_sig['frame_stream_sha256'])
                record['comparisons'].append(comparison)
                if comparison['same_frame_stream']:
                    record.update(classification='exact_frame_stream_alias',alias_of=other,proof='Same pack, every action/direction/duration/palette header and every graphic ID/frame offset/event flag match.')
                    break
            record['wardrobe_contract']=contracts.get(key)
            if record['classification']=='review_candidate' and not sample_only:
                own_idle,idle_rows=idle(key);record['idle_sample_fingerprint']=own_idle
                same_idle=[]
                for other in candidates:
                    other_idle,_=idle(other)
                    if own_idle==other_idle:same_idle.append(other)
                if not same_idle:
                    record.update(classification='independent_appearance_candidate',reason='Original grounded-idle RGBA/anchor samples differ from every selected/current form with this ID. ID reuse alone does not prove this is a pet variant; exact source-key identity/reference mapping remains to be reviewed.')
                else:
                    own_render=rendered(key)
                    for other in same_idle:
                        if own_render==rendered(other):
                            record.update(classification='exact_render_alias',alias_of=other,render_sha256=own_render,proof='Every original action, direction, frame RGBA, anchor, duration and event flag matches; graphic record IDs may differ.')
                            break
                    if record['classification']=='review_candidate':
                        record.update(classification='independent_motion_candidate',reason='Idle samples match an existing form but at least one full source animation/RGBA/anchor/timing stream differs. Preserve the distinct source motion; archive version versus gameplay-form identity remains unresolved.',matching_idle_keys=same_idle)
            if record.get('wardrobe_contract'):
                record['contract_proof_file']=str((source/'godot/assets/exploration/skins.json').resolve())
                if record['classification']in('independent_appearance_candidate','independent_motion_candidate'):
                    record['reason']+=' The attached client wardrobe member identifies its weapon/stance, not tameability or a distinct pet identity.'
        except (ValueError,OSError,IndexError,AssertionError)as error:
            record.update(classification='source_comparison_blocked',reason=str(error))
        results.append(record)
        if n%50==0:print('ALTERNATE_COMPARE',n,'/',len(alternatives),dict(Counter(r['classification']for r in results)),flush=True)
    result=dict(summary=dict(records=len(results),classifications=dict(Counter(r['classification']for r in results)),sample_only=sample_only,
        source_catalog_sha256=hashlib.sha256((source/'data/crossgate/catalog.json').read_bytes()).hexdigest(),wardrobe_sha256=hashlib.sha256((source/'godot/assets/exploration/skins.json').read_bytes()).hexdigest(),
        scope='All625 raw records associated with confirmed pet IDs but outside pets.json. Exact aliases are proven from complete source streams. Independent appearances/motions are retained as explicit candidates rather than dismissed by reused ID.'),records=results)
    (out/('source-alternative-metadata.json'if sample_only else'source-alternative-classification.json')).write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n')
    print(json.dumps(result['summary']),flush=True)


if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__);parser.add_argument('--source',type=Path,default=ROOT.parent/'Magic Power');parser.add_argument('--out',type=Path,default=OUT);parser.add_argument('--metadata-only',action='store_true');parser.add_argument('--classify-native',action='store_true');args=parser.parse_args()
    if args.classify_native:apply_native_selection(args.source,args.out)
    else:classify(args.source,args.out,args.metadata_only)
