#!/usr/bin/env bash
# GAMP-ID: RTM-GUARD-NEBULA-FS-940-HDS-010-SDS-010-SMS-060-NIX-FILE-LOC-001
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
limit="${NIX_LOC_LIMIT:-250}"

mapfile -t oversized < <(
  cd "$repo_root"
  git ls-files -z '*.nix' \
    | xargs -0 -r wc -l \
    | awk -v limit="$limit" '
      $2 != "total" && $2 !~ /(^|\/)(tests?|fixtures)\// && $1 > limit {
        print $1 " " $2
      }' \
    | sort -nr
)

if ((${#oversized[@]} > 0)); then
  printf 'Nix files over %s lines outside tests/fixtures:\n' "$limit" >&2
  printf '%s\n' "${oversized[@]}" >&2
  exit 1
fi
