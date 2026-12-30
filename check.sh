#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
node --check "$ROOT/website/app.js"
node --check "$ROOT/website/sw.js"
python3 - "$ROOT" <<'PY'
import re, sys, pathlib
root=pathlib.Path(sys.argv[1])
html=(root/'website/index.html').read_text()
js=(root/'website/app.js').read_text()
ids=set(re.findall(r'id="([^"]+)"',html))
refs=set(re.findall(r"\$\('([^']+)'\)",js))
missing=refs-ids
if missing:
    raise SystemExit("Missing HTML IDs: "+", ".join(sorted(missing)))
print(f"OK: {len(ids)} unique HTML IDs; all {len(refs)} JS element references resolve.")
PY
echo "Static checks passed."
