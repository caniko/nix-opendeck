"""Check the standalone Home Manager module without hardware or third-party plugins."""

import json
import sys
from pathlib import Path

module = json.loads(Path(sys.argv[1]).read_text())
assert module["defaultPackage"]
assert module["mutable"] and not module["pluginMutable"]
assert module["executableMutable"] and module["executable"]
assert {
    "opendeck/settings.json",
    "opendeck/settings/example.sdPlugin.json",
    "opendeck/profiles/sd-TEST/Desk.json",
    "opendeck/profiles/sd-TEST.json",
    "opendeck/plugins/example.sdPlugin/manifest.json",
    "opendeck/plugins/example.sdPlugin/bin/example",
} == set(module["targets"])
assert json.loads(Path(module["selection"]).read_text()) == {"selected_profile": "Desk"}
assert json.loads(Path(module["settings"]).read_text()) == {"statistics": False}
assert json.loads(Path(module["pluginSettings"]).read_text()) == {"port": 1234}
assert module["service"]["Service"]["ExecStart"] == [module["expectedExecStart"]]
assert module["service"]["Install"]["WantedBy"] == ["graphical-session.target"]
assert module["service"]["Unit"]["PartOf"] == ["graphical-session.target"]
assert not module["disabledTargets"] and not module["disabledService"]
assert not module["manualService"]
assert not module["failures"], module["failures"]
for case, rejected in module["invalid"].items():
    assert rejected, f"{case} was accepted"
print("OpenDeck Home Manager contract: PASS")
