#!/usr/bin/env bash
# fetch_release_assets.sh — download the large files kept in the `large-files-v1` GitHub release
# (listed in release-manifest.tsv) to their original paths (gitignored on main), checking each SHA-256.
#   scripts/fetch_release_assets.sh            all files (about 47 MB)
#   scripts/fetch_release_assets.sh <pattern>  only paths matching a grep -E pattern, e.g. IC2S2
set -euo pipefail
cd "$(dirname "$0")/.."
base=https://github.com/ActiveInferenceInstitute/Active_InferAnts/releases/download/large-files-v1
tail -n +2 release-manifest.tsv | grep -E -- "${1:-.}" | while IFS=$'\t' read -r asset bytes sha path; do
  if [ -f "$path" ] && echo "$sha  $path" | sha256sum -c --status; then continue; fi
  mkdir -p "$(dirname "$path")"
  curl -fsSL --retry 3 -o "$path.part" "$base/$asset"
  echo "$sha  $path.part" | sha256sum -c --status || { echo "checksum mismatch: $asset" >&2; rm -f "$path.part"; exit 1; }
  mv "$path.part" "$path"; echo "fetched $path"
done
