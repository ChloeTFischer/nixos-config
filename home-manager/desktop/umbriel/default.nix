{ config, pkgs, ... }:
{
  # Upstream's starting config, included by umbriel.toml.
  xdg.configFile."umbriel/default.toml".source = "${pkgs.umbriel}/share/umbriel/config.toml";

  # Linked straight to the flake folder, so saving the file applies it.
  xdg.configFile."umbriel/config.toml".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/Config/nix/home-manager/desktop/umbriel/umbriel.toml";

  # Linked the same way. Check edits with `noctalia config validate`.
  xdg.configFile."noctalia/config.toml".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/Config/nix/home-manager/desktop/umbriel/noctalia.toml";

  # The service is in nixos/desktop/umbriel.nix; do not turn on systemd.enable
  # here, it would also start Noctalia in GNOME.
  programs.noctalia.enable = true;
}
