"""Package the current native build. Requires successful build_current.ps1 first."""
from pathlib import Path
import hashlib, html, json, re, shutil, subprocess, zipfile

ROOT=Path(__file__).resolve().parents[1]
RELEASE=ROOT/'releases/current'
VERIFY=ROOT/'verification/build'
ENGINE=ROOT/'toolchain/godot-4.7.2/Godot_v4.7.2-stable_win64_console.exe'

def read(p):return json.loads(p.read_text(encoding='utf-8-sig'))
def digest(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def write(p,d):p.parent.mkdir(parents=True,exist_ok=True);p.write_text(json.dumps(d,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')

def main():
    project=(ROOT/'game/project.godot').read_text(encoding='utf-8')
    version=re.search(r'^config/version="([^"]+)"',project,re.M).group(1)
    report=read(VERIFY/'export-verification.json')
    assert report['version']==version and report['status']=='exported-native-startup-passed'
    assert report['nativeSmoke']['performed'] and report['nativeSmoke']['exitCode']==0
    assert not report['nativeSmoke']['timedOut'] and not report['nativeSmoke']['errorsFound']
    assert report['sourceFiles'], 'Build must record its complete production source set'
    live_source={p.relative_to(ROOT).as_posix() for p in (ROOT/'game').rglob('*') if p.is_file() and not any(x in p.relative_to(ROOT/'game').parts for x in ['.godot','tests','fixtures']) and p.suffix not in ['.uid','.import','.md']}
    assert live_source=={x['path'] for x in report['sourceFiles']}, 'Production source files added or removed since export'
    for row in report['sourceFiles']:
        assert digest(ROOT/row['path'])==row['sha256'],'Source changed since export: '+row['path']
    for row in report['files']:
        assert digest(RELEASE/row['file'])==row['sha256'],'EXE or PCK changed since startup validation'
    # Independent of archived releases or one-time Python documentation generators.
    assert (ROOT/'CREDITS.txt').is_file()
    assert (ROOT/'licenses').is_dir()
    shutil.copy2(ROOT/'CREDITS.txt',RELEASE/'CREDITS.txt')
    shutil.copytree(ROOT/'licenses',RELEASE/'licenses',dirs_exist_ok=True)
    # Player packages carry only the player guide. Rights evidence and internal
    # reports stay in the project; never distribute account records or host paths.
    (RELEASE/'docs').mkdir(exist_ok=True)
    for name in ['PLAYER_GUIDE.md','PLAYER_GUIDE.html']:
        assert (ROOT/'docs'/name).is_file(), 'Render the current player guide first'
        shutil.copy2(ROOT/'docs'/name,RELEASE/'docs'/name)
    for name in ['Godot-MIT.txt','Godot-third-party.txt','OFL-NotoSansCJK.txt','OFL-JetBrainsMono.txt','OFL-MaShanZheng.txt']:
        assert (RELEASE/'licenses'/name).is_file(),name
    metadata_path=VERIFY/'runtime-metadata.json'
    proc=subprocess.run([str(ENGINE),'--headless','--path',str(ROOT/'game'),'--script',str(ROOT/'tools/export_metadata.gd'),'--',str(metadata_path)],capture_output=True,encoding='utf-8',errors='replace',timeout=60)
    assert proc.returncode==0 and 'SCRIPT ERROR:' not in proc.stderr,proc.stderr
    metadata=read(metadata_path)
    assert metadata['version']==version and metadata['engineSha256']==digest(ROOT/'game/core/tn_engine.gd')
    body=f'# 东方凑十录 {version}\n\n免费东方Project二次创作游戏，六关正篇与练习模式。\n\n双击TouhouNumbers.exe，保持TouhouNumbers.pck在同一目录。\n\nEsc暂停，长按Ctrl快进对白，F11切换全屏；设置自动保存。操作说明见docs/PLAYER_GUIDE.html，作品及许可说明见CREDITS.txt与licenses。\n'
    (RELEASE/'README.md').write_text(body,encoding='utf-8')
    links=''
    for name,label in [('PLAYER_GUIDE.html','游玩说明')]:
        if (RELEASE/'docs'/name).exists():links+=f'<p><a href="docs/{name}">{label}</a></p>'
    page='<!doctype html><meta charset="utf-8"><title>东方凑十录</title><style>body{max-width:900px;margin:60px auto;background:#131923;color:#eee;font:20px system-ui;line-height:1.8}a{color:#eccd87}</style>'
    page+=f'<h1>东方凑十录 {html.escape(version)}</h1><p>运行同目录 TouhouNumbers.exe，保留 TouhouNumbers.pck。</p>'+links
    (RELEASE/'开始阅读.html').write_text(page,encoding='utf-8')
    allowed={'TouhouNumbers.exe','TouhouNumbers.pck','CREDITS.txt','README.md','开始阅读.html','FILES.sha256.json','docs/PLAYER_GUIDE.md','docs/PLAYER_GUIDE.html'}
    allowed.update('licenses/'+p.relative_to(ROOT/'licenses').as_posix() for p in (ROOT/'licenses').rglob('*') if p.is_file())
    excluded=[]
    release_root=RELEASE.resolve()
    archive_root=(VERIFY/'excluded-player-package').resolve()
    assert release_root.is_relative_to(ROOT.resolve()) and archive_root.is_relative_to(ROOT.resolve())
    for p in sorted(RELEASE.rglob('*')):
        if not p.is_file():continue
        relative=p.relative_to(RELEASE).as_posix()
        if relative in allowed:continue
        # Move individual obsolete output files to internal verification storage;
        # no recursive delete and no source/evidence directory can be a target.
        assert p.resolve().is_relative_to(release_root)
        target=archive_root/relative
        assert target.resolve().is_relative_to(archive_root)
        target.parent.mkdir(parents=True,exist_ok=True)
        if target.exists():
            target=target.with_name(target.stem+'-'+digest(p)[:12]+target.suffix)
        shutil.move(str(p),str(target))
        excluded.append(relative)
    files=[]
    for p in sorted(RELEASE.rglob('*')):
        if p.is_file() and p.name!='FILES.sha256.json':files.append({'path':p.relative_to(RELEASE).as_posix(),'bytes':p.stat().st_size,'sha256':digest(p)})
    write(RELEASE/'FILES.sha256.json',{'version':version,'files':files,'selfExcluded':True})
    archive=ROOT/'releases/current-Windows-x64.zip'
    with zipfile.ZipFile(archive,'w',zipfile.ZIP_DEFLATED,compresslevel=6) as z:
        for p in sorted(RELEASE.rglob('*')):
            if p.is_file():z.write(p,Path('TouhouNumbers')/p.relative_to(RELEASE))
    with zipfile.ZipFile(archive) as z:
        assert z.testzip() is None
        for row in files:assert hashlib.sha256(z.read('TouhouNumbers/'+row['path'])).hexdigest()==row['sha256']
    assert {p.relative_to(RELEASE).as_posix() for p in RELEASE.rglob('*') if p.is_file()}==allowed, 'Player package file allowlist mismatch'
    result={'version':version,'passed':True,'file':archive.relative_to(ROOT).as_posix(),'bytes':archive.stat().st_size,'sha256':digest(archive),'nativeStartupPassed':True,'allFilesReadBackAndHashed':True,'playerPackageAllowlistPassed':True,'excludedInternalFiles':excluded,'metadata':metadata}
    write(VERIFY/'package.json',result)
    print(json.dumps(result,ensure_ascii=False,indent=2))

if __name__=='__main__':main()
