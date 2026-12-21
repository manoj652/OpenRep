#!/usr/bin/env bash
# Optional: bundle the MoveKit exercise catalog inside the app so it works offline from first launch.
# Without this, the app downloads the catalog on first launch and caches it.
# Data: MoveKit Open Exercise Database, CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/).
set -euo pipefail
cd "$(dirname "$0")/.."
URL="https://movekit-dev.github.io/exercise-database/data/exercises.json"
OUT="OpenRep/Resources/exercises.json"
TMP="$(mktemp)"
trap 'rm -f "$TMP"' EXIT
curl --fail --silent --show-error --location "$URL" -o "$TMP"
# Sanity check: must be JSON with an "exercises" array.
python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); n=len(d["exercises"]); assert n>0; print(f"{n} exercises")' "$TMP"
mv "$TMP" "$OUT"
trap - EXIT
echo "Saved $OUT"
