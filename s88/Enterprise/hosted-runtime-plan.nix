{ lib }:

{ nebulaRuntimePlan
, cpmData
, hostName
,
}:

let
  attrsOrEmpty = value: if builtins.isAttrs value then value else { };

  # Collect all runtimeTargets from CPM data and find which enterprise::site pairs
  # have targets placed on this host
  selectedSiteKeys =
    lib.unique (
      lib.filter
        (key: key != null)
        (
          lib.concatLists (
            lib.mapAttrsToList
              (enterpriseName: enterpriseSites:
                lib.concatLists (
                  lib.mapAttrsToList
                    (siteName: siteData:
                      let
                        targets = attrsOrEmpty (siteData.runtimeTargets or null);
                      in
                      lib.mapAttrsToList
                        (_targetName: target:
                          if ((target.placement or { }).host or null) == hostName then
                            "${enterpriseName}::${siteName}"
                          else
                            null
                        )
                        targets
                    )
                    (attrsOrEmpty enterpriseSites)
                )
              )
              (attrsOrEmpty cpmData)
          )
        )
    );

  # Node ownership is a target fact, not a site fact. Overlay membership is
  # overlay-global: a member may belong to another site and appear in this site's
  # overlay only as a peer. A site that has one target on this host does not make
  # every member of that site local, so select the node names this host's
  # runtime targets place here and leave peer members to the peer configuration.
  ownedNodeKeys =
    lib.unique (
      lib.concatLists (
        lib.mapAttrsToList
          (enterpriseName: enterpriseSites:
            lib.concatLists (
              lib.mapAttrsToList
                (siteName: siteData:
                  lib.mapAttrsToList
                    (_targetName: target:
                      let
                        logicalNode = target.logicalNode or { };
                      in
                      if
                        ((target.placement or { }).host or null) == hostName
                        && builtins.isString (logicalNode.name or null)
                      then
                        "${enterpriseName}::${siteName}::${logicalNode.name}"
                      else
                        null
                    )
                    (attrsOrEmpty (siteData.runtimeTargets or null))
                )
                (attrsOrEmpty enterpriseSites)
            )
          )
          (attrsOrEmpty cpmData)
      )
    );

  isSelectedRuntimeNode =
    nodeName: node:
    builtins.elem "${node.enterpriseName or null}::${node.siteName or null}::${nodeName}" ownedNodeKeys;
in
nebulaRuntimePlan
  // {
  nodes = lib.filterAttrs isSelectedRuntimeNode (nebulaRuntimePlan.nodes or { });
  overlays =
    lib.filterAttrs
      (_overlayId: overlay: builtins.elem "${overlay.enterpriseName or null}::${overlay.siteName or null}" selectedSiteKeys)
      (nebulaRuntimePlan.overlays or { });
}
