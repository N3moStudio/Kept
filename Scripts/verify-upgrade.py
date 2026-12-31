"""Install over the published simulator build and compare a real, isolated v7 store.

This uses only the debug UI-test containers on a fresh GitHub-hosted simulator.
Never run it against a user's device. It does not validate device provisioning.
"""
import hashlib
import json
import plistlib
import re
import sqlite3
import secrets
import subprocess
import sys
import time
from pathlib import Path

OLD = "704ed1dec3e684b6dc2b3a4eaff0f0e103d9e9cf"
WORK = Path(sys.argv[1])
UDID = sys.argv[2]
CANDIDATE = Path(sys.argv[3])
BUNDLE = plistlib.loads((CANDIDATE / "Info.plist").read_bytes())["CFBundleIdentifier"]


def run(*args):
    return subprocess.check_output(args, text=True).strip()


def sim(action, *args):
    return run("xcrun", "simctl", action, UDID, *args)


def location():
    data = Path(sim("get_app_container", BUNDLE, "data")).resolve()
    return data


def launch(*args, store=None):
    pid = sim("launch", BUNDLE, "-uiTestRun", "-uiTestDevMode", "0",
              "-uiTestDevModeConfirmed", "1", *args).rsplit(": ", 1)[-1]
    if not pid.isdigit():
        raise RuntimeError("No simulator app PID")
    if store:
        start = time.monotonic()
        last = ''
        ready = False
        while time.monotonic() - start < 120:
            try:
                with sqlite3.connect(store.as_uri() + "?mode=ro", uri=True, timeout=0.5) as db:
                    habit = {r[1] for r in db.execute("PRAGMA table_info(ZHABITRECORD)")}
                    tracker = {r[1] for r in db.execute("PRAGMA table_info(ZTIMESINCERECORD)")}
                    ready = {"ZTIMERSESSIONDATA", "ZOPTIONSDATA"} <= habit and {"ZICON","ZARCHIVEDAT"} <= tracker
                    state = (len(habit),len(tracker),ready)
            except sqlite3.Error as err:
                state = str(err)
            if last != state:
                print(f"Schema check at {time.monotonic()-start:.1f}s: {state}", flush=True)
                last = state
            if ready:
                break
            time.sleep(1)
        if not ready:
            raise RuntimeError("Store did not reach v11 in two minutes")
    time.sleep(15)
    sim("terminate", BUNDLE)


def digest(file, require_v11=False):
    if not file.is_file():
        raise RuntimeError("Missing synthetic database")
    result = {}
    with sqlite3.connect(file.as_uri() + "?mode=ro", uri=True) as db:
        tables = [name for (name,) in db.execute("SELECT name FROM sqlite_master WHERE type='table'")
                  if re.fullmatch(r"Z[A-Z0-9]+RECORD", name)]
        for table in sorted(tables):
            fields = [row[1] for row in db.execute(f'PRAGMA table_info("{table}")')]
            if table == 'ZHABITRECORD' and require_v11:
                assert {'ZTIMERSESSIONDATA','ZOPTIONSDATA'}.issubset(fields), 'Store did not migrate to v9'
            columns = [k for k in fields if k not in ('Z_PK','Z_ENT','Z_OPT','ZTIMERSESSIONDATA','ZOPTIONSDATA')]
            if table == 'ZTIMESINCERECORD' and require_v11:
                assert 'ZICON' in fields, 'Store did not migrate to v11'
                columns.remove('ZICON')
                columns.remove('ZARCHIVEDAT')
            assert columns and all(re.fullmatch(r'[A-Z0-9_]+', c) for c in columns)
            rows = db.execute(f'SELECT {",".join(sorted(columns))} FROM "{table}"').fetchall()
            result[table] = dict(count=len(rows), hash=hashlib.sha256(
                repr(sorted(map(repr, rows))).encode()).hexdigest())
    for key in ('ZHABITRECORD','ZCOMPLETIONRECORD','ZTIMESINCERECORD',
                'ZTIMESINCERESETRECORD','ZRECENTLYDELETEDRECORD'):
        assert result[key]['count'] > 0, f'Missing seed for {key}'
    return result


def main():
    assert __debug__
    checkout = WORK / "published"
    run("git", "worktree", "add", "--detach", str(checkout), OLD)
    project, = checkout.glob("*.xcodeproj")
    build = WORK / 'old-derived'
    subprocess.run(["xcodebuild","-quiet","build","-project",str(project),"-scheme",project.stem,
                    "-configuration","Debug","-destination",f"platform=iOS Simulator,id={UDID}",
                    "-derivedDataPath",str(build)], check=True, cwd=checkout)
    old_app = build / f"Build/Products/Debug-iphonesimulator/{project.stem}.app"
    assert plistlib.loads((old_app/'Info.plist').read_bytes())['CFBundleIdentifier'] == BUNDLE
    sim("install", str(old_app))
    launch("-uiTestResetState", "-uiTestSeedProduction", "-uiTestSeedTimeSince",
           "-uiTestSeedRecentlyDeleted", "-uiTestHabitTheme", "autumn")
    # An update can assign new absolute URLs to retained containers. Prove
    # both original stores survived with markers unique to this simulator run.
    def roots():
        app = location()
        group = Path(sim("get_app_container", BUNDLE, "group."+BUNDLE)).resolve()
        assert app.is_dir() and group.is_dir() and app != group
        return app / "Library/Application Support", group / "Library/Application Support"

    app_support, directory = roots()
    markers = (secrets.token_bytes(32), secrets.token_bytes(32))
    marker = "kept-upgrade-proof"
    for path, token in zip((app_support, directory), markers):
        path.mkdir(exist_ok=True, parents=True)
        with (path / marker).open("xb") as fp:
            fp.write(token)

    def retained_store():
        app_path, group_path = roots()
        for path, token in zip((app_path, group_path), markers):
            assert (path / marker).read_bytes() == token, "Container contents have changed"
        return group_path / "KeptUITest.sqlite"

    source = directory / f"{project.stem}UITest.sqlite"
    previous = digest(source)
    # Only the UI-test filename changed. Copy a consistent SQLite snapshot
    # into the renamed test namespace, leaving the source DB intact.
    with sqlite3.connect(source) as src:
        for target in (WORK/"before.sqlite", directory/"KeptUITest.sqlite"):
            assert not target.exists()
            with sqlite3.connect(target) as dst:
                src.backup(dst)
    sim("install", str(CANDIDATE))
    assert digest(retained_store()) == previous, "Store changed before first launch"
    for stage in ('upgrade', 'restart'):
        launch(store=retained_store())
        updated = digest(retained_store(), require_v11=True)
        print(json.dumps({"stage":stage, "records":updated}))
        assert previous == updated, f"Record mismatch on {stage}"
    print("Verified simulator containers and v7-to-v11 synthetic store. No device signature claim.")


if __name__ == "__main__":
    main()
