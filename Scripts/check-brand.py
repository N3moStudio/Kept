"""Verify reviewed names at line granularity, catalogs and package identity."""
import hashlib, json, plistlib, re, runpy, subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LEGACY = re.compile(r'tend[\W_]*elm|kad[oō]', re.I)
TAGLINE = "The promises you've kept. The habits you've built."


def tracked():
    return subprocess.check_output(['git','ls-files','-z'],cwd=ROOT).decode().split('\0')[:-1]


def scan(names):
    hits = {}
    for name in names:
        if name == 'Scripts/brand-exceptions.json':
            continue
        data = (ROOT / name).read_bytes()
        try:
            contents = data.decode('utf8')
        except UnicodeDecodeError:
            contents = ''
        lines = [line.strip() for line in contents.splitlines() if LEGACY.search(line)]
        if LEGACY.search(name):
            lines.append(name)
        if lines:
            hits[name] = [len(lines), hashlib.sha256('\n'.join(lines).encode()).hexdigest()]
    return hits


def main():
    if not __debug__:
        raise ValueError('Assertions must be enabled')
    files = tracked()
    expected = json.loads((ROOT/'Scripts/brand-exceptions.json').read_bytes())
    actual = scan(files)
    changed = sorted(f for f in set(expected) | set(actual) if expected.get(f) != actual.get(f))
    assert not changed, f'Unreviewed names or stale exceptions in {changed}'
    project = (ROOT/'Kept.xcodeproj/project.pbxproj').read_text()
    versions = runpy.run_path(str(ROOT/'Scripts/verify-personal-ipa.py'))['versions']()
    assert project.count('/* KeptCore in Frameworks */') >= 4
    assert project.count('Kept.app/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/Kept";') == 2
    assert 'KeptWidgetsExtension.appex in Embed Foundation Extensions' in project
    for f in ['Kept/Kept.entitlements', 'KeptWidgetsExtension.entitlements']:
        groups = plistlib.loads((ROOT/f).read_bytes())['com.apple.security.application-groups']
        assert groups == ['group.com.n3mostudio.tendelm']
    for f in files:
        if f.endswith(('Contents.json','.xcstrings','.storekit')):
            data = json.loads((ROOT/f).read_bytes())
            if f.endswith('Contents.json'):
                for entry in data.get('images',[]):
                    if 'filename' in entry:
                        assert (ROOT/f).with_name(entry['filename']).exists(), (f,entry)
        if f.endswith(('.plist','.entitlements')):
            plistlib.loads((ROOT/f).read_bytes())
    strings = json.loads((ROOT/'Kept/Resources/Localizable.xcstrings').read_bytes())['strings']
    welcome = TAGLINE.replace('. The', '.\nThe')
    assert strings[welcome]['localizations']['en']['stringUnit']['value'] == welcome
    assert strings[welcome]['localizations']['fr']['stringUnit']['value']
    assert welcome.replace('\n',r'\n') in (ROOT/'Kept/Views/Today/TodayView.swift').read_text()
    assert TAGLINE in (ROOT/'README.md').read_text(encoding='utf8')
    if 'site/build.py' in files:
        site = runpy.run_path(str(ROOT/'site/build.py'))
        assert '<h1>'+TAGLINE+'</h1>' in site['page']('en','index')
    print(json.dumps(dict(files=len(files), reviewed_paths=len(expected),
                          unreviewed=len(changed), versions=versions)))


if __name__ == '__main__':
    main()
