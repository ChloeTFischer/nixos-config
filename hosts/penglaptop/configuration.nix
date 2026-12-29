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
    # ./howdy.nix # face unlock, turned off
  ];

  networking.hostName = "penglaptop";

  # Compressed swap in RAM (zstd, up to 50% of RAM, priority 5), used before
  # the disk swap partition in hardware-configuration.nix (priority -2).
  zramSwap.enable = true;

  # Windows dual-boot: chainload from this machine's own Windows ESP.
  # mkBefore lists it right after NixOS; the class picks the theme picture.
  boot.loader.grub.extraEntries = lib.mkBefore ''
    menuentry "Windows" --class windows {
      insmod part_gpt
      insmod fat
      insmod chain
      search --no-floppy --fs-uuid --set=root 2CC2-1CB5
      chainloader /EFI/Microsoft/Boot/bootmgfw.efi
    }
  '';

  # Matrix boot menu: penglpc's pictures with a layout for this 3200x2000 screen.
  boot.loader.grub = {
    theme = pkgs.runCommand "matrix-grub-theme" { } ''
      mkdir $out
      cp -r ${../penglpc/grub-theme}/{icons,select_*.png} ${./grub-theme}/* $out/
    '';
    gfxmodeEfi = "3200x2000,auto";
  };

  # NVIDIA specific configuration for penglaptop
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.nvidia = {
    modesetting.enable = true;
    open = false;
    # Pinned to the 535 branch, and not merely a stale pin: as of
    # 2026-12-08 no released NVIDIA branch fixes either ACPI-notify bug
    # below, and the newer branches are where the freeze is reported.
    # 535.x is Ada Lovelace-compatible (RTX 4060 Mobile) and, empirically,
    # stable here.
    #
    # Two separate upstream bugs share the kacpi_notify workqueue:
    #
    #  1. The freeze. rm_acpi_notify -- the handler for the GPU's own ACPI
    #     device -- is not reentrant (a single nvidia_stack_t is shared per
    #     notifier), while kernel 6.8 began running ACPI notify handlers in
    #     parallel. The upstream report on 580.178.04 shows two CPUs
    #     faulting 0.16s apart, then a hard LOCKUP on both, an RCU stall,
    #     and a hung machine. This is the one that bit us.
    #
    #  2. Battery drain, not a crash. rm_acpi_nvpcf_notify ->
    #     os_ref_dynamic_power -> __pm_runtime_resume takes a dynamic-power
    #     reference for *every* notification, waking a D3cold dGPU for
    #     ~20-22s each time. Firmware sends them in bursts -- on this
    #     laptop family (Yoga Pro 9 16IMH9, RTX 4060 AD107M) via _QA0, and
    #     reportedly only in the *balanced* power profile. Worth recalling
    #     if battery life ever looks inexplicably bad.
    #
    # Our own 595.84 trace named rm_acpi_nvpcf_notify -> _nv055179rm, i.e.
    # bug 2's handler, but the symptom was bug 1's. Both run on the same
    # workqueue, so the likeliest reading is a reentrancy crash that
    # happened to capture the NVPCF frame.
    #
    # Why the obvious upgrades are not upgrades:
    #  - legacy_580 (580.196.07): 580.178.04 is exactly where the lockup is
    #    reported. Newer is not safer here.
    #  - production (595.112.07): its release notes mention no NVPCF fix,
    #    and bug 2 is reported across 595.x.
    #
    # Fix status: an NVIDIA engineer acknowledged bug 2 on PR #1299 -- "We
    # have a solution incorporated in the driver and will be included in a
    # future release", internal bug 4084236 -- naming no version, and as of
    # 2026-12-08 reporters still hit it on 620.85.02 and say the handler is
    # unchanged in 621.73.03. Nothing upstream ties 4084236 to bug 1.
    # NVreg_DynamicPowerManagement=0x02 does NOT help (a reporter on
    # 615.78.08 still saw a fixed ~23s resume cycle on AC and battery).
    # PRs #1299, #1466 and #1531 are unmerged community patches.
    #
    # Before switching, check: whether a release note or bug 4084236
    # mentions NVPCF; whether #1299 or an NVIDIA equivalent has landed;
    # and whether rm_acpi_notify gained locking for the parallel-handler
    # case. Then test on battery, since this exact model appears in the
    # affected reports.
    #
    # The cost of staying: ollama's CUDA path requires driver 550 or newer,
    # so it logs "NVIDIA driver too old", ignores the 4060 entirely, and
    # runs every model on the CPU at ~2 tok/s. Laptop-side inference
    # therefore belongs on penglpc's GPU or a cloud model -- which is what
    # pengltab's per-device AI service is set up to choose between, see
    # sync-backend/README.md in that repo.
    #
    # https://github.com/NVIDIA/open-gpu-kernel-modules/pull/1299
    # https://github.com/NVIDIA/open-gpu-kernel-modules/issues/1300
    # https://forums.developer.nvidia.com/t/385856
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
