{ inputs, ... }:
{
  imports = [
    inputs.niri-flake.homeModules.niri
    inputs.daylog.homeModules.default
    ./mime.nix
    ./user-dirs.nix
    ./firefox.nix
    ./qt.nix
    ./dolphin.nix
    ./gnome/gnome.nix
    # ./niri
    # ./hyprland.nix
  ];

  # Disable niri-flake's config generation since we're using our own
  programs.niri.config = null;
}
