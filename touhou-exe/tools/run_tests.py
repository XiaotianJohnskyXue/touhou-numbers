"""Portable current regression suite. Python 3.10+ standard library only."""
from pathlib import Path
import argparse, datetime, json, re, subprocess, sys, time

ROOT=Path(__file__).resolve().parents[1]
GAME=ROOT/'game'
ENGINE=ROOT/'toolchain/godot-4.7.2/Godot_v4.7.2-stable_win64_console.exe'
SUITES={
 'behavior-trace':'tests/core/test_behavior_trace.gd',
 'core-contracts':'tests/core/test_core_contract_p305.gd',
 'app-contracts':'tests/app/test_app_contracts_p305.gd',
 'display-settings':'tests/ui/test_display_settings_p306.gd',
 'visual-contracts':'tests/vfx/test_presentation_geometry_p305.gd',
 'initial-pools':'tests/core/test_initial_pools_p303.gd',
 'current-save':'tests/integration/test_save_current.gd',
 'records':'tests/core/test_run_records_p29.gd',
 'routes':'tests/ui/test_routes_p303.gd',
 'modals':'tests/ui/test_modal_p303.gd',
 'atomic':'tests/integration/test_atomic_json_p303.gd',
 'session-cache':'tests/vfx/test_session_reset_p303.gd',
 'story':'tests/integration/test_story_p301.gd',
 'practice-flow':'tests/integration/test_practice_flow_p301.gd',
 'practice-main':'tests/ui/test_practice_main_p301.gd',
 'pause-dialogue':'tests/ui/test_pause_dialogue_p29.gd',
 'shutdown':'tests/ui/test_shutdown_p305.gd',
 'client':'tests/ui/test_client_p301.gd',
 'main':'tests/ui/test_main_p301.gd',
 'regression':'tests/ui/test_regression_p301.gd',
 'presentation':'tests/ui/test_presentation_p301.gd',
 'music':'tests/integration/test_music_p302.gd',
}
OPTIONAL_SUITES={'performance':'tests/ui/test_runtime_performance.gd','visual-runtime':'tests/ui/test_visual_runtime_p305.gd'}

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('suites',nargs='*',help='Optional suite names: '+', '.join({**SUITES,**OPTIONAL_SUITES}))
    parser.add_argument('--gpu',action='store_true',help='Use actual rendering; headless by default')
    parser.add_argument('--screenshots',action='store_true')
    parser.add_argument('--godot',type=Path,default=ENGINE,help='Path to Godot 4.7.2 console executable')
    args=parser.parse_args()
    engine=args.godot.expanduser().resolve()
    if not engine.is_file():parser.error('Godot executable not found; pass --godot or follow docs/BUILDING.md')
    chosen=args.suites or list(SUITES)
    all_suites={**SUITES,**OPTIONAL_SUITES}
    unknown=set(chosen)-set(all_suites)
    if unknown:parser.error('Unknown suites: '+', '.join(sorted(unknown)))
    if set(chosen)&set(OPTIONAL_SUITES) and not args.gpu:parser.error('performance and visual-runtime require --gpu')
    run_id=datetime.datetime.now().strftime('%Y%m%d-%H%M%S-%f')
    base=ROOT/'verification/tests'/run_id
    base.mkdir(parents=True,exist_ok=False)
    (ROOT/'verification/tests/support').mkdir(parents=True,exist_ok=True)
    # A clean source checkout intentionally omits the generated editor cache.
    if not (GAME/'.godot/imported').is_dir():
        cmd=[str(engine),'--headless','--path',str(GAME),'--editor','--import','--log-file',str(base/'import-runtime.log')]
        imported=subprocess.run(cmd,capture_output=True,encoding='utf-8',errors='replace',timeout=300)
        log=imported.stdout+'\n'+imported.stderr
        (base/'import-console.log').write_text(log,encoding='utf-8')
        if imported.returncode!=0 or re.search(r'(?m)^(SCRIPT ERROR|ERROR):',log):
            print(log[-4000:]);return 1
        print('Clean project resource import passed.',flush=True)
    rows=[]
    for name in chosen:
        folder=base/name;folder.mkdir()
        for sub in ['main','regression','render']:(folder/sub).mkdir()
        original=GAME/all_suites[name]
        if not original.is_file():
            raise FileNotFoundError(f'Missing required suite: {original}')
        source=original.read_text(encoding='utf-8')
        # Redirect this suite's defaults; inherited helpers only use support on failure.
        source=source.replace('res://../verification/tests/support','res://../'+folder.relative_to(ROOT).as_posix())
        wrapper=folder/'entry.gd';wrapper.write_text(source,encoding='utf-8')
        user=[str(folder/'report.json'),'--integration-test','--out='+str(folder)]
        if args.screenshots:user.append('--screenshots')
        if name=='modals':user=['--report='+str(folder/'report.json')]
        elif name=='atomic':user=[str(folder)]
        elif name=='session-cache':user=['res://',str(folder/'report.json')]
        cmd=[str(engine),'--path',str(GAME),'--log-file',str(folder/'runtime.log'),'--script',str(wrapper),'--',*user]
        if not args.gpu:cmd.insert(1,'--headless')
        before=time.monotonic()
        try:
            result=subprocess.run(cmd,capture_output=True,encoding='utf-8',errors='replace',timeout=300)
            log=result.stdout+'\n'+result.stderr;code=result.returncode
        except subprocess.TimeoutExpired as e:
            log=str(e);code=-1
        (folder/'console.log').write_text(log,encoding='utf-8')
        ok=code==0 and not re.search(r'(?m)^(SCRIPT ERROR|ERROR):',log)
        reports=[]
        for file in folder.rglob('*.json'):
            data=json.loads(file.read_text(encoding='utf-8-sig'))
            if isinstance(data,dict) and 'failures' in data:
                ok=ok and not data['failures'] and data.get('passed',True)
                count=data.get('checks',0);count=len(count) if isinstance(count,list) else count
                reports.append({'file':file.relative_to(ROOT).as_posix(),'checks':count,'failures':data['failures']})
        ok=ok and bool(reports) # A silent exit is not evidence that the assertions ran.
        row={'suite':name,'passed':ok,'seconds':round(time.monotonic()-before,2),'exitCode':code,'reports':reports}
        rows.append(row)
        print(json.dumps(row,ensure_ascii=False),flush=True)
        report={'passed':all(x['passed'] for x in rows),'complete':len(rows)==len(chosen),'requested':chosen,'gpu':args.gpu,'rows':rows}
        for target in [base/'summary.json',ROOT/'verification/tests/latest.json']:
            target.write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
        if not ok:
            print(log[-4000:]);return 1
    return 0

if __name__=='__main__':sys.exit(main())
