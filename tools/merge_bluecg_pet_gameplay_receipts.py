"""Attach successful per-form native damage receipts without inferring FX coverage."""
import argparse
import hashlib
import json
from pathlib import Path
import re

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'build/Other Files/Asset Toolkit/Blue Cross Gate Pets'


def main(log,cast_log=None,normal_clock_log=None):
    text=log.read_text()
    matches=re.findall(r'BLUECG_PET_COMBAT_RESULT forms=(\d+) checks=(\d+) failures=(\d+)',text)
    assert matches and 'SCRIPT ERROR'not in text and 'Parse Error'not in text,'Missing terminal result or script error'
    forms,checks,failures=map(int,matches[-1])
    assert forms==checks and failures==0,'Incomplete or failed per-form damage sweep'
    variants=json.loads((ROOT/'assets/characters/crossgate/guard_pets/motions.json').read_text())['variants']
    assert forms==len(variants),'Receipt must be pinned before another bank composition changes its form count'
    ledger_path=OUT/'verification.json';ledger=json.loads(ledger_path.read_text())
    digest=hashlib.sha256(log.read_bytes()).hexdigest()
    for variant in variants:
        row=ledger.setdefault(variant['key'],{})
        row['attack_contacts']=True
        row.setdefault('evidence',{})['attack_contacts']='combat-roster.log: actual native allied ordinary damage per skin against a durable fixture enemy. This is not a per-mode FX or BeastMaster assertion.'
        row['normal_damage_receipt_sha256']=digest
        row['original_behavior_verified']=False
    for kind,extra_log,proof_name,result_marker in [
        ('native_cast_clock',cast_log,'native-cast-verification.json','BLUECG_PET_CAST_RESULT'),
        ('native_normal_clock',normal_clock_log,'normal-attack-clock-verification.json','BLUECG_PET_ROSTER_RESULT')]:
        if extra_log is None:continue
        contents=extra_log.read_text()
        assert 'SCRIPT ERROR'not in contents and 'Parse Error'not in contents
        results=re.findall(result_marker+r' forms=(\d+).*? failures=(\d+)',contents)
        assert results and tuple(map(int,results[-1]))==(len(variants),0),'Incomplete/failed clock result'
        proof_path=OUT/proof_name;clock=json.loads(proof_path.read_text())
        assert set(clock['forms'])=={variant['key']for variant in variants}
        receipt_digest=hashlib.sha256(extra_log.read_bytes()).hexdigest()
        proof_digest=hashlib.sha256(proof_path.read_bytes()).hexdigest()
        for variant in variants:
            observation=clock['forms'][variant['key']]
            assert observation[kind]and len(observation['directions'])==8 and all(direction['passed']for direction in observation['directions'])
            row=ledger.setdefault(variant['key'],{});row[kind]=True
            row.setdefault('evidence',{})[kind]=str(extra_log.name)+': all8prepared directional clocks passed; exact original/adapted provenance is recorded in the roster. Cast release/audio/duration or normal audio/duration/contact-step windows are tested; per-form FX/BeastMaster is not inferred.'
            row[kind+'_receipt_sha256']=receipt_digest
            row[kind+'_proof_sha256']=proof_digest
            if kind=='native_cast_clock':row['all_original_source_cast_release_markers']=observation['all_original_source_release_markers']
            row['original_behavior_verified']=False
    proof=dict(forms=forms,checks=checks,failures=failures,log=str(log.resolve()),log_sha256=digest,
        fixture='tests/forest-shrine/bluecg_pet_combat_roster_test.gd',
        keys_in_test_order=[variant['key']for variant in variants],
        scope='One actual native allied normal-damage assertion for every skin in the exact catalog. Mode controls/effects and original server behavior remain separately recorded.')
    (OUT/'normal-damage-verification.json').write_text(json.dumps(proof,ensure_ascii=False,indent=2)+'\n')
    ledger_path.write_text(json.dumps(ledger,ensure_ascii=False,indent=2)+'\n')
    print(json.dumps(dict(forms=forms,checks=checks,failures=failures)))


if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--combat-log',type=Path,default=OUT/'combat-roster.log')
    parser.add_argument('--cast-log',type=Path)
    parser.add_argument('--normal-clock-log',type=Path)
    args=parser.parse_args()
    main(args.combat_log,args.cast_log,args.normal_clock_log)
