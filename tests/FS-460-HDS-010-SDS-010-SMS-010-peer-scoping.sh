#!/usr/bin/env bash
# GAMP-ID: FS-460-HDS-010-SDS-010-SMS-010
# GAMP-SCOPE: software-module-test
#
# Overlay membership is overlay-global: a site may list a member owned by a
# different site. For the renderer of host H that member is a peer -- a box that
# lives elsewhere -- and it is out of scope. The renderer maps containers only
# for members it owns; a member owned elsewhere is peer configuration.
#
# Seeded negative (FS-460-HDS-010-SDS-010-SMS-010, negative case 2):
#   site acme/lab, rendered on s-router-nixos, owns `lab-lighthouse` (canonical
#   runtime target + runtimeNodes entry) and references `peer-node02`, which it
#   does not own. The module must produce one container (`lab-lighthouse`) and
#   no container for the peer, without failing.
#
# Measured defect this encodes (network-labs CI run 47409968749):
#   error: network-renderer-nebula: missing hostile-node01 runtime target on
#          s-router-clab
# Today the renderer selects the whole site by "does any target sit on H", then
# resolves every member to a container, so a peer is reported as a broken local
# box. This test fails on that behaviour and passes when scoping is by owner.
set -euo pipefail

repo_root="${SMS_TEST_REPO_ROOT:-$(git -C "$(dirname "${BASH_SOURCE[0]}")" rev-parse --show-toplevel)}"

nix eval --impure --no-warn-dirty --json --expr '
let
  flake = builtins.getFlake (toString '"$repo_root"');
  system = builtins.currentSystem;
  api = flake.libBySystem.${system}.renderer;
  pkgs = import flake.inputs.nixpkgs { inherit system; };
  lib = pkgs.lib;
  controlPlane.control_plane_model.data.acme.lab = {
    runtimeTargets.lab-lighthouse = {
      placement.host = "s-router-nixos";
      logicalNode = { enterprise = "acme"; site = "lab"; name = "lab-lighthouse"; };
      containers = [ { name = "default"; container = "lab-lighthouse"; } ];
    };
    overlays.nebula-layer-entry = {
      provider = "nebula";
      nodes = {
        lab-lighthouse = { addr4 = "100.96.90.1/24"; addr6 = "fd42:dead:90::1/64"; };
        # Owned by another site of the same model; this site only references it.
        peer-node02 = { addr4 = "100.96.90.3/24"; addr6 = "fd42:dead:90::3/64"; };
      };
      nebula.lighthouse = {
        node = "lab-lighthouse";
        endpoint = "198.51.100.90";
        endpoint6 = "2001:db8:90::90";
        port = 4242;
      };
      runtimeNodes.lab-lighthouse = {
        service = {
          name = "nebula-layer-entry";
          interface = "nebula1";
          listenHost = "100.96.90.1";
          port = 4242;
          mtu = 1300;
        };
        groups = [ "lighthouse" ];
        relay.amRelay = true;
      };
    };
  };
  module = api.hostModule {
    inherit controlPlane;
    cpmData = controlPlane.control_plane_model.data;
    hostName = "s-router-nixos";
  };
  out = module { config = { }; inherit lib pkgs; };
in {
  containers = builtins.attrNames out.containers;
}' > /tmp/peer-scoping.json

echo "rendered containers: $(cat /tmp/peer-scoping.json)"
jq -e '.containers == [ "lab-lighthouse" ]' /tmp/peer-scoping.json >/dev/null || {
  echo "FAIL: expected exactly the owned member to materialize; peer-node02 is a peer, not a local container"
  exit 1
}
echo "PASS: member owned by another site is peer configuration, not a container"
