"""Add missing Codex hook commands without replacing unrelated registrations."""

import json
from pathlib import Path
import sys
import tempfile

target, source = map(Path, sys.argv[1:])
config = json.loads(target.read_text()) if target.exists() else {}
changed = False
for event, groups in json.loads(source.read_text())["hooks"].items():
    current = config.setdefault("hooks", {}).setdefault(event, [])
    for group in groups:
        for handler in group["hooks"]:
            if any(
                hook.get("command") == handler["command"]
                for entry in current
                for hook in entry["hooks"]
            ):
                continue
            current.append({**group, "hooks": [handler]})
            changed = True

if changed:
    with tempfile.NamedTemporaryFile(dir=target.parent, mode="w", delete=False) as file:
        json.dump(config, file, indent=2)
        file.write("\n")
    Path(file.name).replace(target)
