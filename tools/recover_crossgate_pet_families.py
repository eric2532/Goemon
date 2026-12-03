"""Recover reviewed companion families with the existing lossless pet packer."""
import argparse
import json
import shutil
from pathlib import Path

from recover_crossgate_mantises import ROOT, recover, compose

CONFIG = Path(__file__).with_name('crossgate_pet_families.json')
OUT = ROOT / 'assets/characters/crossgate/companions'
STAGING = ROOT / 'build/Other Files/Asset Toolkit/Cross Gate Pet Expansion/Staging'


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source',type=Path)
    parser.add_argument('--family')
    parser.add_argument('--compose',action='store_true')
    args=parser.parse_args()
    config=json.loads(CONFIG.read_text())
    if args.compose:
        assert all((OUT/f['folder']/'motions.json').exists() for f in config['families'])
        profiles=[{k:v[k] for k in ('body','visual_scale')} for f in config['families'] for v in f['variants']]
        (OUT/'catalog.json').write_text(json.dumps(dict(families=[f['folder'] for f in config['families']],profiles=profiles,unresolved=config['unresolved']),ensure_ascii=False,indent=2)+'\n')
        compose()
        scales=OUT.parent/'pet_world_scales.json'
        registry=json.loads(scales.read_text()) if scales.exists() else dict(default_status='provisional',
            default_world_scale=1.0,basis='Preserved authored proportions; original world scale unverified.',forms={},enemy_forms={})
        registry.setdefault('enemy_role_scale',1.0)
        registry.setdefault('forms',{})
        for variant in json.loads((OUT.parent/'guard_pets/motions.json').read_text())['variants']:
            basis=variant.get('scale_basis','Preserved authored Goemon size; original world scale unverified.')
            base=variant.get('base_form',variant.get('source_key',variant['key']))
            registry['forms'].setdefault(base,dict(world_scale=1.0,status='provisional',basis=basis))
            if base!=variant['key']:
                registry['forms'].setdefault(variant['key'],dict(base_form=base,status='provisional',
                    basis='Confirmed pet-number variant shares original art form and its adjustable world scale.'))
        scales.write_text(json.dumps(registry,ensure_ascii=False,indent=2)+'\n')
        return
    families=[f for f in config['families'] if args.family is None or f['folder']==args.family]
    assert families,'Unknown family'
    for family in families:
        rows=family['variants']
        if family.get('shared_forms'):
            folder=OUT/family['folder'];folder.mkdir(parents=True,exist_ok=True)
            (folder/'motions.json').write_text(json.dumps(dict(shared_forms=True,variants=rows),ensure_ascii=False,indent=2)+'\n')
            print('VERIFIED_SHARED_IDENTITIES',family['folder'],len(rows),flush=True)
            continue
        profiles={v['key']:{k:v[k] for k in ('label','category','effect','xl','visual_scale','body')} for v in rows}
        for v in rows:
            for field in ('run_action','motion_key','ground_shift','graphic_dimensions','missing_audio',
                          'missing_actions','source_confirmation','source_evidence','source_gaps',
                          'archival_gaps','scale_status','scale_basis','idle_body_samples','scale_review_flags',
                          'source_ground_shift','ground_fit_status','source_group','source_pet_data','behavior_basis','source_records','frame_fallbacks','legacy_contacts','source_alias_proof','source_key','pet_number','pet_profile','blank_graphics',
                          'action_fallbacks','idle_direction_fallbacks','original_noncombat_pet','source_missing_gameplay_actions','playability_status'):
                if field in v:profiles[v['key']][field]=v[field]
        for cell,v in enumerate(rows):profiles[v['key']].update(portrait_path=f'res://assets/characters/crossgate/companions/{family["folder"]}/portraits.png',portrait_cell=cell)
        staged=STAGING/family['folder']
        recover(args.source,[(v['id'],v['key']) for v in rows],staged,
                {v['id'] for v in rows if v['xl']},profiles,
                legacy_contacts=family.get('legacy_contacts',True),cue_limit=family.get('cue_limit'),indexed_source=family.get('indexed_source',False))
        pages=json.loads((staged/'motions.json').read_text())['pages']
        for folder in [staged,OUT/family['folder']]:
            for old in folder.glob('atlas-*.png'):
                if int(old.stem.split('-')[-1])>=pages:
                    old.unlink();old.with_suffix('.png.import').unlink(missing_ok=True)
        # Publish only a fully decoded family; a missing frame never becomes a guessed replacement.
        shutil.copytree(staged,OUT/family['folder'],dirs_exist_ok=True)
        print('VERIFIED_FAMILY',family['folder'],len(rows),flush=True)


if __name__=='__main__':main()
