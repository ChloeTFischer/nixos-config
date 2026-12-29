# Home-manager config file
{
  inputs,
  outputs,
  lib,
  config,
  pkgs,
  ...
}:
let
  # seafile-applet's native GTK3 folder-chooser dialog needs gtk3's
  # org.gtk.Settings.FileChooser schema on XDG_DATA_DIRS -- missing schema =
  # fatal GLib abort, crashing the whole app. This wrapper re-adds it
  # immediately before exec, in a real shell, so it can't be clobbered by
  # whatever launched it (see the two .desktop entries below for why both are
  # needed).
  seafileAppletLaunch = pkgs.writeShellScript "seafile-applet-launch" ''
    export XDG_DATA_DIRS="${pkgs.gtk3}/share/gsettings-schemas/${pkgs.gtk3.name}:$XDG_DATA_DIRS"
    exec ${pkgs.seafile-client}/bin/seafile-applet
  '';
  seafileAppletDesktopEntry = ''
    [Desktop Entry]
    Name=Seafile
    Comment=Seafile desktop sync client
    TryExec=seafile-applet
    Exec=${seafileAppletLaunch}
    Icon=seafile
    Type=Application
    Categories=Network;FileTransfer;
  '';
in
{
  imports = [
    ./terminal/aliases.nix
    ./terminal/offlinechrome.nix
    ./terminal/pengl-zsh.nix
    ./launcher/ulauncher.nix
    ./desktop/default.nix
    ./pengltab-dashboard.nix
  ];

  nixpkgs = {
    overlays = [
      outputs.overlays.additions
      outputs.overlays.modifications
      inputs.claude-code-nix.overlays.default
      inputs.antigravity-nix.overlays.default
    ];
    config = {
      allowUnfree = true;

      permittedInsecurePackages = [
        "libsoup-2.74.3"
        "pnpm-10.29.2"
      ];
    };
  };

  news.display = "silent";

  home = {
    username = "pengl";
    homeDirectory = "/home/pengl";
  };

  # Add stuff for your user as you see fit:
  # programs.neovim.enable = true;
  home.packages = with pkgs; [
    google-chrome
    atac
    pandoc
    libreoffice # GTK build; libreoffice-qt fails upstream as of 2026-12-28 (PDF encryption test)
    gparted # disk partition changer
    # ventoy-full-qt # multi-iso disk creator
    nixos-generators # build nix iso from current config
    nix-search-cli # search nix packages
    qbittorrent-enhanced
    proton-vpn # GUI; leave its kill switch off, it can cut off Tailscale
    parabolic # video downloader
    # anki # flashcards -- broken build in nixpkgs as of 2026-11-07 (anki-26.09.4 aqt build tries to hit pypi.org in sandbox)
    diffutils # diff command
    audacity # audio editing
    qemu # vms
    lenovo-vantage
    clipboard-jh
    graphviz
    skim # file fuzzy finder
    fd # fast find, needed by the Ulauncher Find extension
    scenebuilder
    bruno
    freecad
    # bambu-studio # moved to Flatpak (com.bambulab.BambuStudio) -- unfree, so Hydra doesn't cache it and every bump compiles C++ from source
    fastfetch
    hyfetch

    # Media editing
    krita
    gimp3-with-plugins
    darktable
    imagemagick
    pdftk
    jellyfin-ffmpeg
    video-trimmer
    # footage # video editor -- broken build in nixpkgs as of 2026-12-28 (ashpd)

    # Media consumption
    spotify
    spotdl
    zathura # pdf viewer

    # Communication
    discord
    vencord
    vesktop
    mattermost-desktop
    slack
    zoom-us
    zapzap # (Whatsapp)

    # Coding
    sublime-merge # git gui
    diff-so-fancy # better git diffs in terminal
    gh
    vscode
    micro # cli text editor
    intellij-idea
    jetbrains-toolbox
    nixd # Nix LSP

    # C/C++
    clang-tools
    cmake
    gcc
    valgrind

    # OCaml
    opam
    ocaml
    ocamlPackages.findlib
    ocamlPackages.dune_3
    gnumake
    z3
    pkg-config
    cairo

    # Rocq
    rocq-core
    rocqPackages.vsrocq-language-server
    vscode-extensions.rocq-prover.vsrocq
    rocqPackages.stdlib

    # Python
    python3
    python313Packages.pillow
    pipx

    # Node
    nodejs_24

    # LaTeX
    texliveFull

    # Gaming
    prismlauncher
    # lunar-client # moved to Flatpak (com.lunarclient.LunarClient) -- unfree, so rebuilds fetch the AppImage directly from Lunar's CDN
    protonup-ng
    heroic
    steam-run

    # AI
    claude-code
    claude-monitor
    google-antigravity
    google-antigravity-ide
    google-antigravity-cli
    czkawka

    # Remote access
    wget
    parsec-bin
    # rustdesk-flutter # broken build in nixpkgs as of 2026-11-07 (missing libsodium pkg-config)

    # Hardware
    (btop.override {
      cudaSupport = true; # Enable NVIDIA GPU support
    })
    bluez # Bluetooth info
    (lib.lowPrio pkgs.mesa-demos) # GPU testing
    pciutils # (list PCI)
    libinput # Lists keyboard ids

    #Utilities/misc system
    zip
    unzip
    tree
    warp-terminal
    wezterm # Terminal
    ulauncher
    nerd-fonts.jetbrains-mono
    font-awesome
    qdirstat # disk space viewer
    trashy # command line trash
    undollar # Removes dollar signs when pasted
    hyfetch # system info in terminal

    # Dropbox
    maestral
    maestral-gui
    seafile-client
    gtk3 # (for seafile) provides org.gtk.Settings.FileChooser schema
    gsettings-desktop-schemas # (for seafile)
    libappindicator-gtk3
    libdbusmenu-gtk3

    # Goldman Sachs
    # citrix_workspace
  ];

  # Enable home-manager and git
  programs.home-manager.enable = true;

  # Launch the Seafile tray applet on login on every machine that has the seafile-client package.
  # The environment.d drop-in further below computes XDG_DATA_DIRS correctly,
  # but GNOME's own session startup overwrites it wholesale afterward
  # (confirmed via journalctl/systemctl --user show-environment on both
  # penglaptop and penglpc: the generator's output is right, the live
  # session's isn't), so anything relying on ambient session environment
  # loses the schema path by the time XDG autostart apps actually launch --
  # hence the wrapper script instead.
  xdg.configFile."autostart/com.seafile.seafile-applet.desktop".text = seafileAppletDesktopEntry;

  # Also override the regular applications entry (not just autostart) with
  # the same wrapped Exec, so launching Seafile from an app launcher (GNOME
  # Overview, rofi, etc. -- which read XDG_DATA_DIRS/applications, not
  # ~/.config/autostart) gets the schema fix too, instead of falling through
  # to seafile-client's own unwrapped share/applications/*.desktop and
  # crashing the same way.
  xdg.dataFile."applications/com.seafile.seafile-applet.desktop".text = seafileAppletDesktopEntry;

  # Open Proton VPN in the tray on login. It does not connect by itself: the
  # app only offers auto connect on paid plans.
  xdg.configFile."autostart/proton.vpn.app.gtk.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Proton VPN
    Icon=proton-vpn-logo
    Exec=${pkgs.proton-vpn}/bin/protonvpn-app --start-minimized
    Terminal=false
  '';

  #direnv
  programs.direnv = {
    enable = true;
    enableZshIntegration = true;
    nix-direnv.enable = true;
  };

  #SSH
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;

    settings."*" = {
      identitiesOnly = true;
    };

    settings."github.com" = {
      identityFile = "~/.ssh/id_ed25519";
    };

    settings."github.coecis.cornell.edu" = {
      identityFile = "~/.ssh/id_ed25519";
    };

    extraConfig = ''
      Include ~/.ssh/config.local
    '';
  };

  services.ssh-agent.enable = true;

  #Git
  programs.git = {
    enable = true;

    settings = {
      user = {
        name = "Chloe Fischer";
        email = "chloetfischer@gmail.com";
      };

      pull.rebase = false;
      init.defaultBranch = "main";

      core = {
        # The file watcher saves per-host state in .git/index, so both hosts kept
        # rewriting it and Seafile made conflict copies.
        fsmonitor = false;
        # Seafile's client misses files created by hard link (git's default for
        # new objects), so synced repos broke with "bad object HEAD" on the
        # other host. It does notice renames.
        createObject = "rename";
        # Synced files get different inodes and ctimes on each host. Ignoring those
        # stops git rewriting .git/index, which caused Seafile conflicts.
        checkStat = "minimal";
        trustctime = false;
        pager = "diff-so-fancy | less --tabs=4 -RF"; # Add this
      };

      push = {
        autoSetupRemote = true;
      };

      interactive = {
        diffFilter = "diff-so-fancy --patch";
      };

      color = {
        diff = "always";
        ui = "always";
      };

      "color \"diff\"" = {
        meta = "11";
        frag = "magenta bold";
        func = "146 bold";
        commit = "yellow bold";
        old = "red bold";
        new = "green bold";
        whitespace = "red reverse";
      };

      "color \"diff-highlight\"" = {
        oldNormal = "red bold";
        oldHighlight = "red bold 52";
        newNormal = "green bold";
        newHighlight = "green bold 22";
      };
    };
  };

  fonts.fontconfig.enable = true;

  # Terminal stuff
  programs.eza = {
    enable = true;
    icons = "auto";
  };

  programs.fzf = {
    enable = true;
    enableZshIntegration = true;
  };

  #Proton
  home.sessionVariables = {
    STEAM_EXTRA_COMPAT_TOOLS_PATHS = "\${HOME}/.steam/root/compatibilitytools.d";
  };

  # Best-effort only -- NOT what fixes seafile-applet's crash (see the wrapper
  # in the autostart .desktop entry above for that). Confirmed via
  # `systemctl --user show-environment` on both penglaptop and penglpc that
  # this generator output is correct in isolation, but GNOME's own session
  # startup overwrites XDG_DATA_DIRS wholesale afterward, so by the time
  # XDG-autostart apps actually launch, this addition is already gone. Left
  # in place in case some other, non-autostart use of gtk3's schema benefits
  # from it (e.g. a manually-launched shell), but don't rely on it alone.
  xdg.configFile."environment.d/50-seafile-gtk3-schema.conf".text = ''
    XDG_DATA_DIRS=${pkgs.gtk3}/share/gsettings-schemas/${pkgs.gtk3.name}:''${XDG_DATA_DIRS}
  '';

  home.sessionPath = [ "$HOME/.local/bin" ];

  # Nix garbage collection is handled system-wide by `programs.nh.clean` in
  # nixos/configuration.nix (`nh clean all` covers user profiles too).
  programs.nh.enable = true;

  # Nicely reload system units when changing configs
  systemd.user.startServices = "sd-switch";

  # https://nixos.wiki/wiki/FAQ/When_do_I_update_stateVersion
  home.stateVersion = "25.11";
}
