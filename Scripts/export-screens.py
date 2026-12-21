"""Collect named XCTest screenshots and keep repeated names from separate tests."""
import json
from pathlib import Path
import re
import shutil

root = Path("captures")
dest = Path("preview")
dest.mkdir(exist_ok=True)
for item in json.loads((root / "manifest.json").read_text()):
    for attachment in item.get("attachments", []):
        path = root / attachment["exportedFileName"]
        name = attachment.get("suggestedHumanReadableName", "")
        if path.suffix.lower() not in {".png", ".jpg", ".jpeg"} or path.resolve().parent != root.resolve():
            continue
        label = re.split(r"[_ ]|\.(?:png|jpg|jpeg)$", name)[0]
        if not re.fullmatch(r"[a-zA-Z0-9-]{1,90}", label):
            continue
        target = dest / (label + path.suffix)
        index = 1
        while target.exists():
            index += 1
            target = dest / f"{label}-{index}{path.suffix}"
        shutil.copyfile(path, target)
        print(target)
