{ lib, pkgs, ... }:
let
  # Login screen theme. To switch, put any name from this list here and rebuild:
  #
  #   bioshock-infinite, clockwork/neo-orbital, clockwork/orbital,
  #   clockwork/tape, dog-samurai, enfield, field, forest, Genshin,
  #   girl-coffee, girl-pillow, last-of-us, man-bicycle, material-you,
  #   material-you-dark, minecraft, nier-automata, ninesols, ninja_gaiden,
  #   nothing, osu, osumania, paper-mario, pixel-coffee, pixel-cyberpunk,
  #   pixel-dusk-city, pixel-emerald, pixel-hollowknight, pixel-munchlax,
  #   pixel-night-city, pixel-rainyroom, pixel-sakura, pixel-skyscrapers,
  #   pixel-waterfall, R1999_1, R1999_2, skyrim, star-rail, sword, terraria,
  #   windows_7, winter, women-umbrella, wuwa
  #
  # Previews: https://github.com/Darkkal44/qylock#gallery
  theme = "pixel-hollowknight";
in
{
  # Qylock's themes run on SDDM, which replaces GDM. GNOME can only lock its
  # screen through GDM, so Super+L and the idle lock do nothing in GNOME.
  # Umbriel locks through Noctalia and is unaffected.
  services.displayManager.sddm = {
    enable = true;
    wayland = {
      enable = true;
      compositor = "kwin";
    };
    inherit theme;
    # QML modules the themes import.
    extraPackages = with pkgs.qt6; [
      qt5compat
      qtmultimedia
      qtsvg
    ];
    settings = {
      # KWin ignores the theme unless a size is set too.
      Theme = {
        CursorTheme = "Adwaita";
        CursorSize = 24;
      };
      General.GreeterEnvironment = lib.concatStringsSep "," [
        # The NixOS module's own default for kwin, which this list replaces.
        "QT_WAYLAND_SHELL_INTEGRATION=layer-shell"
        # Decode background videos on the CPU: on penglpc every frame decoded
        # by the GPU failed to display.
        "QT_FFMPEG_DECODING_HW_DEVICE_TYPES=none"
        # Where KWin finds the mouse pointer.
        "XCURSOR_PATH=/run/current-system/sw/share/icons"
      ];
    };
  };

  # Preselected when SDDM has no last session to go back to.
  services.displayManager.defaultSession = "umbriel";

  environment.systemPackages = [ (pkgs.qylock.override { inherit theme; }) ];
}
