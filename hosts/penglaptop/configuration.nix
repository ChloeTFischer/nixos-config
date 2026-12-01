{
  inputs,
  outputs,
  lib,
  config,
  pkgs,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix
    ../../modules/hardware/yoga-pro-9i-audio-fix.nix
    ./howdy.nix
  ];

  networking.hostName = "penglaptop";

  # Compressed swap in RAM (zstd, up to 50% of RAM, priority 5), used before
  # the disk swap partition in hardware-configuration.nix (priority -2).
  zramSwap.enable = true;

  # Windows dual-boot: chainload from this machine's own Windows ESP.
  boot.loader.grub.extraEntries = ''
    menuentry "Windows" {
      insmod part_gpt
      insmod fat
      insmod chain
      search --no-floppy --fs-uuid --set=root 2CC2-1CB5
      chainloader /EFI/Microsoft/Boot/bootmgfw.efi
    }
  '';

  # NVIDIA specific configuration for penglaptop
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.nvidia = {
    modesetting.enable = true;
    open = false;
    # Pinned to the 535 branch: 595.84 (the current "stable"/"production"
    # branch) crashes reproducibly in rm_acpi_nvpcf_notify -> _nv055179rm
    # (NVPCF ACPI power-notify handler), causing full-system freezes.
    # 535.x is Ada Lovelace-compatible (RTX 4060 Mobile) and much more
    # battle-tested. Revisit once upstream fixes the NVPCF crash.
    package = config.boot.kernelPackages.nvidiaPackages.legacy_535;
    prime = {
      offload = {
        enable = true;
        enableOffloadCmd = true;
      };
      intelBusId = "PCI:0:2:0";
      nvidiaBusId = "PCI:1:0:0";
    };
  };

  # The NVIDIA 535 driver registers a phantom backlight (nvidia_0) for the dGPU,
  # which drives no panel here (eDP-1 is on the Intel iGPU -> intel_backlight).
  # systemd-backlight fails on it with EINVAL dozens of times per boot, and
  # sometimes its write hangs in the driver for the full 90s start timeout; when
  # that lands during login, GNOME Shell's main thread is stuck behind it (gray,
  # frozen desktop until systemd kills the helper). Every freeze from 2026-11-17
  # on matched such a hang starting 1.6-3s after login. Nothing uses nvidia_0,
  # and 535 has no module option to drop it, so mask the helper for it.
  systemd.services."systemd-backlight@backlight:nvidia_0".enable = false;

  # Steam configuration
  programs.steam = {
    enable = true;
    remotePlay.openFirewall = true;
    dedicatedServer.openFirewall = true;
    localNetworkGameTransfers.openFirewall = true;
    package = pkgs.steam.override {
      extraPkgs =
        pkgs: with pkgs; [
          libXcursor
          libXi
          libXinerama
          libXScrnSaver
          libpng
          libpulseaudio
          libvorbis
          stdenv.cc.cc.lib
          libkrb5
          keyutils
        ];
    };
  };
  programs.steam.gamescopeSession.enable = true;
  programs.gamemode.enable = true;

  environment.systemPackages = with pkgs; [
  ];
}
