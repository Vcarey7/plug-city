"""Builds plug-city.yaml = upstream Qbox Stable recipe + Plug City tasks.

Update the upstream copy with:
  curl -fsSL https://raw.githubusercontent.com/Qbox-project/txAdminRecipe/main/qbox-stable.yaml -o recipe/upstream-qbox-stable.yaml
then run: python3 recipe/build.py
"""
import pathlib, re, yaml

here = pathlib.Path(__file__).parent
up = (here / "upstream-qbox-stable.yaml").read_text()
plug = (here / "plug-tasks.yaml").read_text()

header = """$engine: 3
$onesync: on
name: Plug City RP
version: 1.0.0
author: Digital Plug Co.
description: >-
  A ready-to-run roleplay city on the Qbox framework (ox inventory, target, phone, voice),
  with Plug City branding, first-join rules, /report for staff help and backup tools.
"""
body = up[up.index("tasks:"):]
out = header + "\n# Built by recipe/build.py from the Qbox Stable recipe (github.com/Qbox-project/txAdminRecipe) + Plug City tasks.\n" + body.rstrip() + "\n\n" + plug
doc = yaml.safe_load(out)  # fail loudly if the result isn't valid YAML
assert doc["tasks"][-1] == {"action": "remove_path", "path": "./tmp-plug"}
(here / "plug-city.yaml").write_text(out)
print(f"wrote plug-city.yaml with {len(doc['tasks'])} tasks")
