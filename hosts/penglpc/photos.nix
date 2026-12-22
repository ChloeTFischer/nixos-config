# iPhone photo library on SecondaryHD, viewed with Immich over Tailscale.
#
#   photos-start               start Immich, wait until it answers
#   photos-start --overnight   same, but skip the next 3 AM automatic stop
#   photos-stop                stop Immich and free its memory
#
# The photos are plain files on an exFAT drive shared with Windows. Immich
# only indexes them; its database and previews live on the SSD.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  drive = "/mnt/secondaryhd";
  sftpRoot = "/srv/photosync";
  port = 2283;

  photos-start = pkgs.writeShellApplication {
    name = "photos-start";
    runtimeInputs = [
      pkgs.curl
      config.systemd.package
    ];
    text = ''
      if [ "''${1:-}" = "--overnight" ]; then
        touch /run/photos/keep-running
      fi
      systemctl --no-ask-password start photos.target
      echo "Starting Immich..."
      for _ in $(seq 90); do
        if curl -fs http://localhost:${toString port}/api/server/ping >/dev/null; then
          echo "Ready: http://penglpc:${toString port}"
          exit 0
        fi
        sleep 2
      done
      echo "Immich did not answer in 3 minutes. See: journalctl -u immich-server" >&2
      exit 1
    '';
  };

  photos-stop = pkgs.writeShellApplication {
    name = "photos-stop";
    runtimeInputs = [ config.systemd.package ];
    text = ''
      rm -f /run/photos/keep-running
      systemctl --no-ask-password stop photos.target
      echo "Immich stopped."
    '';
  };
in
{
  # --- Drive ----------------------------------------------------------------
  # exFAT has no Unix permissions, so ownership is set for the whole mount:
  # pengl owns everything, and the photos group (Immich, PhotoSync) can write.
  # nofail: still boot if the drive is missing.
  users.groups.photos.gid = 1500;

  fileSystems.${drive} = {
    device = "/dev/disk/by-uuid/3CD8-1A45";
    fsType = "exfat";
    options = [
      "nofail"
      "nosuid"
      "nodev"
      "uid=1000"
      "gid=1500"
      "fmask=0113"
      "dmask=0002"
    ];
  };

  # Only creates missing folders, and only when the drive is really mounted.
  systemd.services.photo-folders = {
    description = "Create the photo folders on SecondaryHD";
    wantedBy = [ "multi-user.target" ];
    unitConfig.RequiresMountsFor = [ drive ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      mkdir -p "${drive}/Photos/iPhone" "${drive}/Photos/To iPhone" "${drive}/Photo Archive"
    '';
  };

  # --- Immich, on demand ----------------------------------------------------
  services.immich = {
    enable = true;
    inherit port;
    host = ""; # all interfaces; the firewall only opens it on Tailscale
    # Setting anything here makes Immich's admin settings page read-only.
    settings = {
      # Pick up new files every 15 minutes while running.
      library.scan = {
        enabled = true;
        cronExpression = "*/15 * * * *";
      };
      # The default nightly backup would rarely run on demand.
      backup.database = {
        enabled = true;
        cronExpression = "0 * * * *";
        keepLastAmount = 5;
      };
    };
  };
  users.users.immich.extraGroups = [ "photos" ];

  networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ port ];

  # Nothing below starts at boot; photos.target starts and stops all of it.
  # PostgreSQL is only used by Immich on this host.
  systemd.targets.photos = {
    description = "Immich photo viewer (on demand)";
    requires = [
      "postgresql.target"
      "redis-immich.service"
      "immich-server.service"
    ];
    wants = [ "immich-machine-learning.service" ];
  };
  systemd.targets.postgresql.wantedBy = lib.mkForce [ ];
  # On the service, not the target: a target's partOf also orders it after
  # photos.target, which would be a cycle.
  systemd.services.postgresql.partOf = [ "photos.target" ];
  systemd.services.redis-immich = {
    wantedBy = lib.mkForce [ ];
    partOf = [ "photos.target" ];
  };
  systemd.services.immich-machine-learning = {
    wantedBy = lib.mkForce [ ];
    partOf = [ "photos.target" ];
  };
  systemd.services.immich-server = {
    wantedBy = lib.mkForce [ ];
    partOf = [ "photos.target" ];
    after = [ "redis-immich.service" ];
    # Without the drive, a scan would see every photo as deleted.
    unitConfig.RequiresMountsFor = [ drive ];
  };

  # Cap for Immich and its search models together.
  systemd.slices.system-immich.sliceConfig = {
    MemoryHigh = "4G";
    MemoryMax = "6G";
  };

  environment.systemPackages = [
    photos-start
    photos-stop
  ];

  # Let pengl start and stop only this target without a password (also over ssh).
  security.polkit.extraConfig = ''
    polkit.addRule(function(action, subject) {
      if (action.id == "org.freedesktop.systemd1.manage-units" &&
          action.lookup("unit") == "photos.target" &&
          (action.lookup("verb") == "start" || action.lookup("verb") == "stop") &&
          subject.user == "pengl") {
        return polkit.Result.YES;
      }
    });
  '';

  # Stop at 3 AM unless photos-start --overnight asked to skip that night.
  systemd.services.photos-autostop = {
    description = "Stop Immich overnight";
    serviceConfig.Type = "oneshot";
    script = ''
      if [ -e /run/photos/keep-running ]; then
        rm -f /run/photos/keep-running
      else
        ${lib.getExe' config.systemd.package "systemctl"} stop photos.target
      fi
    '';
  };
  systemd.timers.photos-autostop = {
    wantedBy = [ "timers.target" ];
    timerConfig.OnCalendar = "03:00";
  };

  # --- PhotoSync (iPhone) ---------------------------------------------------
  # SFTP-only login that can see nothing but the Photos folder. sshd requires
  # the chroot itself to be owned by root, hence the bind mount inside it.
  systemd.tmpfiles.rules = [
    "d /run/photos 0755 pengl users -"
    "d ${sftpRoot} 0755 root root -"
  ];

  fileSystems."${sftpRoot}/Photos" = {
    device = "${drive}/Photos";
    fsType = "none";
    options = [
      "bind"
      "nofail"
      "x-systemd.requires=photo-folders.service"
      "x-systemd.after=photo-folders.service"
    ];
  };

  users.users.photosync = {
    isSystemUser = true;
    group = "photos";
    home = sftpRoot;
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHXJohBBF5nFUdc5Hup+3LoRzgbKZuGiDixGnP6DN+5h iphone photosync"
    ];
  };

  # Watermelon Backup's SSH library only offers the plain hmac-sha2-256 name and
  # gives up without a match, even though its AES-GCM cipher never uses it.
  # The first three are the NixOS defaults.
  services.openssh.settings.Macs = [
    "hmac-sha2-512-etm@openssh.com"
    "hmac-sha2-256-etm@openssh.com"
    "umac-128-etm@openssh.com"
    "hmac-sha2-256"
  ];

  services.openssh.extraConfig = ''
    Match User photosync
      ChrootDirectory ${sftpRoot}
      ForceCommand internal-sftp -u 0002
      AllowTcpForwarding no
      AllowAgentForwarding no
      X11Forwarding no
      PermitTTY no
    Match all
  '';
}
