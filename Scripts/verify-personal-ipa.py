"""Inspect the unsigned personal IPA using only Python's standard library."""
import hashlib
import re
import json
import plistlib
import struct
import sys
import zipfile
from pathlib import Path


def versions():
    project = (Path(__file__).resolve().parents[1] / "Kept.xcodeproj/project.pbxproj").read_text()
    def one(key):
        values = re.findall(r"^\s*" + key + r" = ([\d.]+);", project, re.M)
        if len(values) < 2 or len(set(values)) != 1:
            raise ValueError(f"Missing or inconsistent {key}: {values}")
        return values[0]
    return one("MARKETING_VERSION"), one("CURRENT_PROJECT_VERSION"), one("IPHONEOS_DEPLOYMENT_TARGET")


def inspect(path: Path) -> dict:
    if not __debug__:
        raise RuntimeError("Run without -O so validation is enabled")
    version, build, target = versions()
    assert path.name == f"Kept-{version}-build-{build}.ipa"
    with zipfile.ZipFile(path) as archive:
        assert archive.testzip() is None, "Corrupt ZIP entry"
        names = archive.namelist()
        root = "Payload/Kept.app/"
        assert {n.split('/')[1] for n in names if n.startswith('Payload/') and n != 'Payload/'} == {"Kept.app"}
        info = plistlib.loads(archive.read(root + "Info.plist"))
        assert info["CFBundleIdentifier"] == "com.n3mostudio.tendelm"
        assert info["CFBundleDisplayName"] == "Kept"
        assert info["CFBundleShortVersionString"] == version
        assert info["CFBundleVersion"] == build
        assert info["CFBundleSupportedPlatforms"] == ["iPhoneOS"]
        assert set(info["UIDeviceFamily"]) == {1, 2}
        assert all(n.startswith("Payload/") for n in names)
        assert not any(".xctest/" in n or "embedded.mobileprovision" in n or "_CodeSignature/" in n
                       or "\\" in n or "UITest" in n for n in names)
        assert not any((entry.external_attr >> 16) & 0o170000 == 0o120000 for entry in archive.infolist())
        assert root + "Assets.car" in names
        notices = archive.read(root + "OpenSourceNotices.txt").decode("utf-8")
        assert "Sébastien Castiel" in notices and "Jakub Antalik" in notices
        bundles = [root] + [n[:-len("Info.plist")] for n in names
                          if n.startswith(root + "PlugIns/") and n.endswith(".appex/Info.plist")]
        assert len(bundles) == 2, "Expected one widget extension"
        assert bundles[1] == root + "PlugIns/KeptWidgetsExtension.appex/"
        assert len(names) == len(set(names))
        assert not any(".." in Path(n).parts or n.startswith("/") or n.lower().endswith(
            (".p12", ".p8", ".pem", ".sqlite", ".storekit", ".env", ".xcresult")) for n in names)
        assert "Based on Kept by N3mo Studio" in notices and notices.count("Permission is hereby granted") >= 2
        binaries = []
        for bundle in bundles:
            metadata = plistlib.loads(archive.read(bundle + "Info.plist"))
            assert metadata["CFBundleExecutable"] == ("Kept" if bundle == root else "KeptWidgetsExtension")
            assert metadata["CFBundleDisplayName"] == "Kept"
            assert metadata["MinimumOSVersion"] == target
            if bundle != root:
                assert metadata["NSExtension"]["NSExtensionPointIdentifier"] == "com.apple.widgetkit-extension"
            executable = archive.read(bundle + metadata["CFBundleExecutable"])
            magic, cpu = struct.unpack_from("<II", executable)
            assert magic == 0xFEEDFACF and cpu == 0x0100000C, "Expected arm64 Mach-O"
            commands = struct.unpack_from("<I", executable, 16)[0]
            offset = 32
            platforms = []
            encrypted = False
            for _ in range(commands):
                command, size = struct.unpack_from("<II", executable, offset)
                assert size >= 8 and offset + size <= len(executable)
                if command == 0x32:  # LC_BUILD_VERSION: 2 is device iOS; 7 is simulator.
                    platforms.append(struct.unpack_from("<I", executable, offset + 8)[0])
                if command == 0x2C:  # LC_ENCRYPTION_INFO_64
                    encrypted |= struct.unpack_from("<I", executable, offset + 16)[0] != 0
                offset += size
            assert platforms == [2] and not encrypted
            if bundle != root:
                assert metadata["CFBundleIdentifier"] == "com.n3mostudio.tendelm.TendelmWidgets"
                assert metadata["CFBundleShortVersionString"] == info["CFBundleShortVersionString"], "Widget version differs from app"
                assert metadata["CFBundleVersion"] == info["CFBundleVersion"], "Widget build differs from app"
            binaries.append({"bundle_id": metadata["CFBundleIdentifier"], "architecture": "arm64", "platform": "iOS device", "encrypted": encrypted})
        with path.open("rb") as source:
            hasher = hashlib.sha256()
            for chunk in iter(lambda: source.read(1 << 20), b""):
                hasher.update(chunk)
            digest = hasher.hexdigest()
        return {"file": str(path.resolve()), "bytes": path.stat().st_size,
                "sha256": digest,
                "version": info["CFBundleShortVersionString"], "build": info["CFBundleVersion"],
                "minimum_os": info["MinimumOSVersion"], "binaries": binaries,
                "provisioning": "No profile; personal signing required", "zip_integrity": "passed"}


if __name__ == "__main__":
    print(json.dumps(inspect(Path(sys.argv[1])), indent=2))
