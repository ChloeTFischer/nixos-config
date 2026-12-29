{ ... }:
{
  # Adds an "Umbriel" entry to the login screen's session menu, next to GNOME.
  programs.umbriel.enable = true;

  # Bound to Umbriel's own target. The default, graphical-session.target, is
  # also reached by GNOME and would start Noctalia there too.
  programs.noctalia = {
    enable = true;
    systemd = {
      enable = true;
      target = "umbriel-session.target";
    };
  };

  # The packaged umbriel-portals.conf has no Secret backend. GNOME's own portal
  # config (./gnome.nix) is separate and stays as it is.
  xdg.portal.config.umbriel = {
    default = [
      "umbriel"
      "gtk"
    ];
    "org.freedesktop.impl.portal.FileChooser" = [ "gtk" ];
    "org.freedesktop.impl.portal.Secret" = [
      "oo7-portal"
      "gnome-keyring"
    ];
  };
}
