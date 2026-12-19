"""Check that current assets, source audio and static code dependencies are self-contained."""
from pathlib import Path
import argparse, hashlib, json, re

ROOT = Path(__file__).resolve().parents[1]
GAME = ROOT / 'game'

def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--runtime-only', action='store_true', help='Check public checkout without private audio masters')
    args = parser.parse_args()
    failures = []
    manifest = json.loads((GAME / 'data/assets-manifest.json').read_text(encoding='utf-8'))
    assets = [x for x in manifest['assets'] if x['status'] in ('ready', 'temporary')]
    masters = [] if args.runtime_only else json.loads((ROOT / 'source/audio-masters.json').read_text(encoding='utf-8'))
    for row in assets + masters:
        path = (GAME if row in assets else ROOT) / row['file']
        if not path.is_file():
            failures.append('Missing asset: ' + str(path))
        elif row.get('sha256') and digest(path) != row['sha256']:
            failures.append('Asset hash mismatch: ' + str(path))
    dependencies = 0
    for path in GAME.rglob('*.gd'):
        if '.godot' in path.parts:
            continue
        code = path.read_text(encoding='utf-8-sig')
        for match in re.finditer(r'(?:\bpreload\s*\(|\bload\s*\(|\bextends\s+)["\']([^"\']+)["\']', code):
            value = match[1]
            if value.startswith('user://'):
                continue
            target = GAME / value[6:] if value.startswith('res://') else path.parent / value
            dependencies += 1
            if not target.is_file():
                failures.append('Missing static dependency: ' + str(path.relative_to(ROOT)) + ' -> ' + value)
    for path in (GAME / 'core').glob('legacy_*'):
        failures.append('Historical migration directory in current tree: ' + path.name)
    content = json.loads((ROOT / 'docs/current-content.json').read_text(encoding='utf-8'))
    expected = {'mainFingerprint':'51b3ebc899dab5cc7d5bd6e4c00c06766c3a33da90bbb41fe8d421008131306a', 'extraFingerprint':'5d6f483df15bf3077538ebae1ede0aa986092c8e6ffabd60a9de944d3659800b'}
    for key, value in expected.items():
        if content[key] != value:
            failures.append('Rule fingerprint changed: ' + key)
    result = {'passed':not failures, 'runtimeAssets':len(assets), 'audioMasters':len(masters), 'audioMastersChecked':not args.runtime_only, 'staticDependencies':dependencies, 'failures':failures}
    output = ROOT / 'verification/project.json'
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(json.dumps(result, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    print(json.dumps(result, ensure_ascii=False, indent=2))
    return 0 if not failures else 1

if __name__ == '__main__':
    raise SystemExit(main())
