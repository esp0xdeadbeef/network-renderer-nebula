# THE CONSUMED-PATH DECLARATION FOR network-renderer-nebula.
#
# FS-172-HDS-020-SDS-010-SMS-010: "every canonical JSON pointer a repository reads
# is declared, and every declared pointer is actually read". The audit is
# `tests/FS-172-HDS-020-SDS-010-SMS-010-boundary-manifest.sh`; it fails while this
# list is empty.
#
# AUTHOR IT FROM THE FS ROWS THIS REPOSITORY IMPLEMENTS, NOT FROM WHAT THE CODE
# READS. A declaration copied out of the source describes the current
# implementation, which is what the audit exists to constrain; adding a path to
# silence the audit is a lie about the boundary (FS-172-HDS-020-SDS-010-SMS-010 §Module Responsibilities).
#
# Entries are EXACT dotted pointers with the FS row that grants each one, e.g.
#
#   { pointer = "canonicalInterfaces.identity.name"; fs = "FS-310-HDS-040-SDS-010-SMS-100"; }
#
# A wildcard, a bracket, a prefix or a bare section name fails as BOUNDARY_CONTRACT_WIDENED.
#
# FS-310-HDS-040-SDS-010 names the canonical collections this renderer may read:
# Nebula reads RuntimeTargets and Sites. The producer publishes one site record's
# complete facts -- including its overlay membership and runtime targets -- under
# `canonicalSites.sites[].facts`; the renderer maps those named facts and reads no
# other canonical collection.
[
  {
    pointer = "canonicalSites.sites";
    fs = "FS-310-HDS-040-SDS-010-SMS-100";
    why = "the published site records; the renderer plans from the sites the bundle carries and never selects or names one itself";
  }
  {
    pointer = "canonicalSites.sites.facts";
    fs = "FS-310-HDS-040-SDS-010-SMS-100";
    why = "each site record's complete published facts; the renderer maps the named overlay and target fields below and re-derives none of them";
  }
  {
    pointer = "canonicalSites.sites.facts.overlays";
    fs = "FS-460-HDS-010-SDS-010-SMS-010";
    why = "the canonical overlay records: overlay membership, terminateOn, per-node addresses, lighthouse bootstrap and provider runtime-node facts";
  }
  {
    pointer = "canonicalSites.sites.facts.runtimeTargets";
    fs = "FS-310-HDS-040-SDS-010-SMS-100";
    why = "the published runtime-target records: placement host, logical node and containers decide which overlay member this host owns";
  }
]
