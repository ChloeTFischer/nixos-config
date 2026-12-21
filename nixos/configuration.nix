# This is your system's configuration file.
# Use this to configure your system environment (it replaces /etc/nixos/configuration.nix)
{
  inputs,
  outputs,
  lib,
  config,
  pkgs,
  ...
}:
{
  # You can import other NixOS modules here
  imports = [
    ./desktop/default.nix
    inputs.claude-desktop.nixosModules.default
  ];

  nixpkgs = {
    # You can add overlays here
    overlays = [
      # Add overlays your own flake exports (from overlays and pkgs dir):
      outputs.overlays.additions
      outputs.overlays.modifications

      # You can also add overlays exported from other flakes:
      # neovim-nightly-overlay.overlays.default

      # Or define it inline, for example:
      # (final: prev: {
      #   hi = final.hello.overrideAttrs (oldAttrs: {
      #     patches = [ ./change-hello-to-hi.patch ];
      #   });
      # })
    ];
    # Configure your nixpkgs instance
    config = {
      allowUnfree = true;
    };
  };

  nix =
    let
      flakeInputs = lib.filterAttrs (_: lib.isType "flake") inputs;
    in
    {
      settings = {
        # Enable flakes and new 'nix' command
        experimental-features = [
          "nix-command"
          "flakes"
        ];
        # Opinionated: disable global registry
        flake-registry = "";
        # Workaround for https://github.com/NixOS/nix/issues/9574
        nix-path = config.nix.nixPath;
        # Hard-link identical files in the store
        auto-optimise-store = true;
        # Cap build parallelism. The defaults (max-jobs = auto, cores = 0)
        # let up to nproc derivations each run make -j$(nproc); one big C++
        # build like bambu-studio then spawns ~22 g++ processes and exhausts
        # RAM. 4 x 6 keeps a single heavy build at roughly 6-15 GB.
        max-jobs = lib.mkDefault 4;
        cores = lib.mkDefault 6;
        # Official NixOS CUDA binary cache (replaced cuda-maintainers.cachix.org)
        # so unfree CUDA packages like ollama-cuda and CUDA deps don't compile
        # from source. Kept via extra-* so cache.nixos.org stays first.
        extra-substituters = [
          "https://cache.nixos-cuda.org"
        ];
        extra-trusted-public-keys = [
          "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
        ];
      };
      # Builds yield CPU and disk to the desktop instead of competing with it.
      daemonCPUSchedPolicy = "batch";
      daemonIOSchedClass = "idle";
      # Opinionated: disable channels
      channel.enable = false;

      # Opinionated: make flake registry and nix path match flake inputs
      registry = lib.mapAttrs (_: flake: { inherit flake; }) flakeInputs;
      nixPath = lib.mapAttrsToList (n: _: "${n}=flake:${n}") flakeInputs;
      extraOptions = ''
        warn-dirty = false
      '';
    };

  # Hard memory ceiling for everything nix-daemon spawns (builds run in its
  # cgroup). Above MemoryHigh the kernel throttles and reclaims inside that
  # cgroup only; at MemoryMax + MemorySwapMax the build is OOM-killed and
  # fails cleanly instead of swapping the whole session into a freeze.
  # Percentages are of physical RAM, so hosts with less headroom can override
  # these defaults (see hosts/penglpc/configuration.nix).
  systemd.services.nix-daemon.serviceConfig = {
    MemoryHigh = lib.mkDefault "60%";
    MemoryMax = lib.mkDefault "75%";
    MemorySwapMax = lib.mkDefault "1G";
  };

  # Safety net for runaway memory usage outside nix-daemon (browsers, IDEs,
  # games). Kills a single offending process before swap thrashing freezes the
  # desktop, instead of systemd-oomd killing an entire user slice.
  services.earlyoom.enable = true;

  # Nix garbage collection. Runs `nh clean all` as root on a weekly timer, so
  # it prunes system generations as well as user/home-manager ones (a user-level
  # timer can only touch the latter).
  programs.nh = {
    enable = true;
    flake = "/home/pengl/Documents/nix-config";
    clean = {
      enable = true;
      extraArgs = "--keep 5 --keep-since 7d";
    };
  };

  # Remove stale indirect Nix GC roots living under /tmp whose mtime is older
  # than 14 days. systemd-tmpfiles's default `10d` rule checks atime, so weekly
  # `nh clean` scans keep /tmp GC root symlinks alive indefinitely.
  systemd.services.nh-clean.serviceConfig.ExecStartPre = lib.getExe (
    pkgs.writeShellApplication {
      name = "nh-clean-prune-tmp-gcroots";
      runtimeInputs = [ pkgs.coreutils ];
      text = ''
        max_age=$((14 * 86400))
        now=$(date +%s)
        gcroots_dir=/nix/var/nix/gcroots/auto

        [ -d "$gcroots_dir" ] || exit 0

        for link in "$gcroots_dir"/*; do
          [ -L "$link" ] || continue
          target=$(readlink -- "$link") || continue

          case "$target" in
            /tmp/*) ;;
            *) continue ;;
          esac

          [ -L "$target" ] || continue
          store_path=$(readlink -- "$target") || continue

          case "$store_path" in
            /nix/store/*) ;;
            *) continue ;;
          esac

          mtime=$(stat -c %Y -- "$target") || continue
          age=$((now - mtime))
          if [ "$age" -gt "$max_age" ]; then
            echo "Removing stale /tmp GC root ($((age / 86400))d old): $target -> $store_path"
            rm -f -- "$target" "$link"
          fi
        done
      '';
    }
  );

  # Systemd boot
  # boot.loader.systemd-boot.enable = true;
  # boot.loader.efi.canTouchEfiVariables = true;

  # Grub boot
  boot.loader = {
    efi = {
      canTouchEfiVariables = true;
    };

    timeout = 30; # time until autoload first profile

    grub = {
      enable = true;
      efiSupport = true;
      device = "nodev";
      #      theme = "/home/pengl/Documents/nix-config/themes/grub/CelesteGRUB1440p";
      useOSProber = false;
      # Host-specific "Windows" chainload entries (each machine's Windows ESP
      # has a different filesystem UUID) live in hosts/<host>/configuration.nix
      # and get concatenated onto this via boot.loader.grub.extraEntries.
      extraEntries = ''
        menuentry "UEFI Firmware Settings" {
          fwsetup
        }
      '';
    };
  };

  # Enable networking
  networking.networkmanager.enable = true;

  # Set your time zone.
  time.timeZone = "America/New_York";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_US.UTF-8";
    LC_IDENTIFICATION = "en_US.UTF-8";
    LC_MEASUREMENT = "en_US.UTF-8";
    LC_MONETARY = "en_US.UTF-8";
    LC_NAME = "en_US.UTF-8";
    LC_NUMERIC = "en_US.UTF-8";
    LC_PAPER = "en_US.UTF-8";
    LC_TELEPHONE = "en_US.UTF-8";
    LC_TIME = "en_US.UTF-8";
  };

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Allow passwordless sudo for wheel
  security.sudo.wheelNeedsPassword = false;
  # Allow passwordless sudo for nixos-rebuil
  # security.sudo.extraRules = [
  #   {
  #     users = [ "pengl" ];
  #     commands = [
  #       {
  #         command = "/run/current-system/sw/bin/nixos-rebuild";
  #         options = [ "NOPASSWD" ];
  #       }
  #     ];
  #   }
  # ];

  # Enable sound with pipewire.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # Use `pw-jack <app>` instead of `jack.enable = true` (deprecated due to global LD_LIBRARY_PATH)
    # If you want to use JACK applications, uncomment this
    #jack.enable = true;

    # use the example session manager (no others are packaged yet so this is enabled by default,
    # no need to redefine it in your config for now)
    #media-session.enable = true;
  };

  # The merged /run/opengl-driver bundle (mesa + nvidia-x11) has been missing
  # the vendor-neutral libglvnd EGL dispatcher, breaking any app that inits
  # OpenGL via EGL (e.g. wezterm's default front_end) with "libEGL.so.1: cannot
  # open shared object file" even though the vendor libEGL_mesa/libEGL_nvidia
  # libs are present. Force it into the bundle explicitly.
  hardware.graphics.extraPackages = [ pkgs.libglvnd ];

  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };

  # Install firefox.
  programs.firefox.enable = true;
  programs.zsh.enable = true;

  # Official Claude desktop app (Chat, Cowork micro-VM sandbox, Claude Code)
  programs.claude-desktop = {
    enable = true;
    cowork.kvmUsers = [ "pengl" ];
  };

  # Prevent Claude Code from deleting session transcripts older than 30 days
  # (minimum valid value is 1; 0 is rejected). Using managed-settings.json keeps
  # ~/.claude/settings.json writable for interactive changes.
  environment.etc."claude-code/managed-settings.json".text = builtins.toJSON {
    cleanupPeriodDays = 36500;
  };

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    #  wget
    git
    mangohud
    nvtop
    keyd
    # Audio tools moved to yoga-pro-9i-audio.nix module

    # Cornell VPN (Cisco AnyConnect protocol) -- CLI client only, no
    # service/daemon is enabled anywhere, so it never runs unless invoked
    # manually (see the `cuvpn` shell alias in home-manager/terminal/aliases.nix).
    openconnect
  ];

  # Virtualization

  virtualisation.docker.enable = true;

  # Enable VirtualBox host (installs GUI + kernel modules)
  # virtualisation.virtualbox.host.enable = true;

  # Optional: Oracle Extension Pack (USB2/3 etc.)
  # virtualisation.virtualbox.host.enableExtensionPack = true;

  # Let your user use VirtualBox
  # users.extraGroups.vboxusers.members = [ "pengl" ];

  users.users = {
    pengl = {
      # If you do, you can skip setting a root password by passing '--no-root-passwd' to nixos-install.
      # Be sure to change it (using passwd) after rebooting!
      initialPassword = "chbs";
      isNormalUser = true;
      openssh.authorizedKeys.keys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBq0eyCedZ/d613P51SifYZjPC6yfD2s5/a5onx/i9Co pengl@penglaptop"
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIB9FtTR8DDOJEySgnQpAm8hc0FVqLzkJqcgo7TDu9OM2 pengl@penglpc"
      ];
      shell = pkgs.zsh;
      extraGroups = [
        "wheel"
        "networkmanager"
        "docker"
      ];
    };
  };

  services.openssh = {
    enable = true;
    settings = {
      # Opinionated: forbid root login through SSH.
      PermitRootLogin = "no";
      # Opinionated: use keys only.
      # Remove if you want to SSH using passwords
      PasswordAuthentication = false;
    };
  };

  # Firewalls

  networking.firewall.enable = true;
  networking.firewall.allowedTCPPorts = [ 9000 ];
  # Ollama listens on 0.0.0.0 (see services.ollama.host) so the
  # pengltab-dashboard sync-backend Docker containers can reach it, but the
  # default-deny firewall still drops that traffic. Scoping this by interface
  # name (e.g. "docker0") doesn't hold up: `docker compose` gives each
  # project's network its own hash-named bridge (br-<hash>) that changes if
  # the network is ever recreated. Scope by source IP range instead --
  # 172.16.0.0/12 is Docker's whole default address-pool space, so this
  # covers any compose network without needing to track interface names.
  # LAN and Tailscale peers are outside this range, so they still can't reach
  # port 11434.
  networking.firewall.extraCommands = ''
    iptables -A nixos-fw -p tcp -s 172.16.0.0/12 --dport 11434 -j nixos-fw-accept
  '';

  #Needed for windsurf
  programs.nix-ld.enable = true;
  programs.nix-ld.libraries = [ ];

  #Keyboard
  services.keyd.enable = true;

  services.keyd.keyboards = {
    bluetooth = {
      ids = [ "*" ]; # Samsers keyboard
      settings = {
        main = {
          capslock = "end";
        };
        shift = {
          capslock = "home";
        };
        alt = {
          capslock = "pageup";
        };
        "alt+shift" = {
          capslock = "pagedown";
        };
        control = {
          capslock = "capslock";
        };
      };
    };
  };

  services.ollama = {
    enable = true;
    package = pkgs.ollama-cuda;

    # Default (127.0.0.1) means only processes on this host's loopback can
    # reach it -- a Docker container is a different network namespace, so it
    # can't, even via host.docker.internal. Binding all interfaces lets the
    # pengltab-dashboard sync-backend containers reach it; the host firewall
    # (networking.firewall.allowedTCPPorts, port 11434 not in it) still blocks
    # this from actual external hosts on the LAN/Tailscale.
    host = "0.0.0.0";

    # Declaratively pull the models opencode is configured to use
    # (home-manager/opencode.nix) so a fresh rebuild reproduces the whole
    # local-model setup with no manual `ollama pull` steps. Selected from a
    # 10-model benchmark (~/opencode-benchmark/RESULTS.md, 2026-08-20) --
    # see home-manager/opencode.nix for per-model strengths/weaknesses.
    # devstral:24b and command-r7b:7b were also benchmarked but didn't make
    # the cut (devstral too slow on this GPU's 8GB VRAM, command-r7b weak on
    # both tool-calling and chat quality) -- syncModels below removes them.
    loadModels = [
      "gpt-oss:20b"
      "llama3.1:8b"
      "qwen3:8b"
      "mistral-nemo:12b"
      "qwen2.5-coder:7b"
      "qwen3-coder:30b"
      "phi4:14b"
      "deepseek-r1:8b"
      "qwen2.5vl:7b" # vision model, for screenshot -> task extraction
    ];
    # Remove any models installed outside of loadModels so the machine
    # state always matches what's declared here.
    syncModels = true;
  };

  systemd.services.ollama.serviceConfig.DeviceAllow = [ "char-nvidia" ];

  systemd.services.ollama.after = [ "nvidia-persistenced.service" ];
  systemd.services.ollama.wants = [ "nvidia-persistenced.service" ];

  # Actual budget
  # services.actual = {
  #   enable = true;
  #   settings = {
  #     port = 5006;
  #     hostname = "0.0.0.0";
  #   };
  # };

  # Flatpak for unfree desktop apps that don't have official Hydra binary
  # cache builds (e.g. Bambu Studio, Lunar Client) so they don't compile from
  # source or stall rebuilds on slow upstream fetches.
  services.flatpak.enable = true;

  services.tailscale.enable = true;

  # https://nixos.wiki/wiki/FAQ/When_do_I_update_stateVersion
  system.stateVersion = "25.11";
}
