#!/bin/sh
# Brings the package in step with the SolidPing image of the Dockerfile:
# upstreamVersion, the package version and a CHANGELOG entry. Run by the
# Renovate workflow after a SolidPing bump; harmless to run again.
#
# The package version follows its own semver: a new SolidPing minor (or
# major) bumps its minor, anything else bumps its patch.

set -eu
cd "$(dirname "$0")/.."

upstream=$(sed -n 's#^FROM ghcr.io/fclairamb/solidping:\([0-9][0-9.]*\).*#\1#p' Dockerfile)
[ -n "$upstream" ] || { echo "no SolidPing version in Dockerfile" >&2; exit 1; }

python3 - "$upstream" <<'PY'
import json
import sys

upstream = sys.argv[1]
path = "CloudronManifest.json"
with open(path, encoding="utf-8") as f:
    manifest = json.load(f)

previous = manifest["upstreamVersion"]
if previous == upstream:
    print(f"Already at SolidPing {upstream}")
    sys.exit(0)

major, minor, patch = (int(x) for x in manifest["version"].split("."))
if previous.split(".")[:2] != upstream.split(".")[:2]:
    version = f"{major}.{minor + 1}.0"
else:
    version = f"{major}.{minor}.{patch + 1}"

manifest["version"] = version
manifest["upstreamVersion"] = upstream
with open(path, "w", encoding="utf-8") as f:
    f.write(json.dumps(manifest, indent=2, ensure_ascii=False) + "\n")

with open("CHANGELOG", encoding="utf-8") as f:
    changelog = f.read()
entry = (
    f"[{version}]\n"
    f"* Update SolidPing to {upstream}\n"
    f"* SolidPing release notes: https://github.com/fclairamb/solidping/releases/tag/v{upstream}\n\n"
)
with open("CHANGELOG", "w", encoding="utf-8") as f:
    f.write(entry + changelog)

print(f"Package {version}, SolidPing {upstream}")
PY
