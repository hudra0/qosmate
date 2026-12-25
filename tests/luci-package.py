#!/usr/bin/env python3
"""Check the staged or installed luci-app-qosmate package."""

import json
import os
import re
import sys
from pathlib import Path


root = Path(sys.argv[1])
views = root / "www/luci-static/resources/view"
menu = json.loads((root / "usr/share/luci/menu.d/luci-app-qosmate.json").read_text())
for entry in menu.values():
    action = entry["action"]
    if action["type"] == "view":
        assert (views / (action["path"] + ".js")).is_file(), action["path"]

acl = json.loads((root / "usr/share/rpcd/acl.d/luci-app-qosmate.json").read_text())["luci-app-qosmate"]
for name in ("luci.qosmate", "luci.qosmate_stats"):
    helper = root / "usr/libexec/rpcd" / name
    assert helper.is_file() and os.access(helper, os.X_OK), helper
    for method in acl["read"]["ubus"][name]:
        assert method in helper.read_text(), method

# The package recipe marks the frontend as packaged, which keeps the script updater away from it.
settings = (views / "qosmate/settings.js").read_text()
assert re.search(r"^const UI_VERSION = '[0-9][^']*-r[0-9]+';", settings, re.M)
assert "const UI_UPD_CHANNEL = 'package';" in settings
# The views start a packaged backend with activate, which the ACL has to allow.
assert "'activate'" in settings
command = "/etc/init.d/qosmate" + (" service_detached activate" if "'service_detached'" in settings else "")
assert any("exec" in acl[scope]["file"].get(command, []) for scope in ("read", "write"))
