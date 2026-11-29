#!/usr/bin/env bash
# GAMP-ID: RTM-GUARD-NEBULA-FS-310-HDS-030-SDS-010-SMS-110-FAIL-CLOSED-VERDICTS-001
# GAMP-SCOPE: construction-test
#
# Fail-closed verdicts in the nebula renderer.
#
# Nebula has no nftables surface, so the verdict risk here is which relation
# actions the renderer treats as permissive. The rule is the same one the nft
# renderers follow: a verdict is either explicitly permissive or it is not.
#
# `public-ingress-services.nix` selected relations with
# `(relation.action or null) == "allow"`, so a contract that spelled the same
# verdict "accept" produced no public-ingress service in nebula while the nixos
# and containerlab renderers accepted it. Both spellings now count, and nothing
# else does: an absent or unknown action selects nothing.
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source_file="${repo_root}/s88/Enterprise/public-ingress-services.nix"

fail() {
  echo "FAIL nebula-fail-closed-verdicts: $*" >&2
  exit 1
}

[[ -f "${source_file}" ]] || fail "expected ${source_file}"

# The predicate must accept both permissive spellings ...
grep -q '== "allow" || (relation.action or null) == "accept"' "${source_file}" \
  || fail "the public-ingress predicate does not accept both 'allow' and 'accept'"

# ... and must not treat an absent action as permissive.
if grep -qE 'action[[:space:]]*(or|else)[[:space:]]*"allow"' "${source_file}"; then
  fail "an absent relation action defaults to allow"
fi
grep -q '(relation.action or null) == "allow"' "${source_file}" \
  || fail "expected an explicit comparison against null for absent actions"

# No chain or ACL may default to accept anywhere in the emission sources.
if grep -rn --include='*.nix' -E 'type filter hook (forward|input).*policy accept' "${repo_root}/s88" >/dev/null 2>&1; then
  fail "a forward/input filter chain defaults to accept"
fi

echo "PASS nebula-fail-closed-verdicts: both permissive spellings count, absent/unknown actions select nothing"
