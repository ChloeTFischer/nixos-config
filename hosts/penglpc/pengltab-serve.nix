# Private HTTPS for the pengltab dashboard, reachable only over Tailscale.
#
# iOS needs a secure origin for the phone app's offline storage, so
# `tailscale serve` puts Tailscale's own certificate in front of the three
# local ports. This is serve, not funnel: nothing is exposed to the internet.
# The plain addresses used by the PC and laptop keep working as before.
#
#   https://<this host>.<tailnet>.ts.net        dashboard and phone page (4173)
#   https://<this host>.<tailnet>.ts.net:8443   sync API (3100)
#   https://<this host>.<tailnet>.ts.net:8444   PowerSync (8080)
{ config, lib, ... }:
let
  tailscale = lib.getExe config.services.tailscale.package;
  ports = {
    "443" = 4173;
    "8443" = 3100;
    "8444" = 8080;
  };
in
{
  systemd.services.pengltab-serve = {
    description = "Serve pengltab over HTTPS on the tailnet";
    after = [ "tailscaled.service" ];
    requires = [ "tailscaled.service" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      # tailscaled can be up before it is connected.
      Restart = "on-failure";
      RestartSec = 10;
    };
    # `serve` fails outright until the backend is running, and a first failure
    # here fails the whole nixos-rebuild activation even if a retry recovers.
    script = ''
      ${tailscale} wait --timeout=30s
    ''
    + lib.concatStrings (
      lib.mapAttrsToList (https: local: ''
        ${tailscale} serve --bg --yes --https=${https} http://127.0.0.1:${toString local}
      '') ports
    );
    preStop = lib.concatStrings (
      lib.mapAttrsToList (https: _: ''
        ${tailscale} serve --yes --https=${https} off || true
      '') ports
    );
  };
}
