{
  pkgs,
  ...
}:
{
  services.displayManager.gdm.enable = true;
  services.desktopManager.gnome.enable = true;

  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  environment.systemPackages = with pkgs; [
    gnome-tweaks
  ];

  # Dolphin is the file manager (home-manager/desktop/dolphin.nix). Drop
  # Nautilus entirely rather than just demoting it: both packages ship a D-Bus
  # service claiming org.freedesktop.FileManager1 -- the name "show in file
  # manager" actions resolve through -- and which one wins is decided by
  # XDG_DATA_DIRS order, not by mimeapps.list. Removing it is the only way to
  # make that deterministic.
  environment.gnome.excludePackages = with pkgs; [
    nautilus
    sushi # Nautilus's spacebar-preview extension
  ];

  # File pickers. xdg-desktop-portal-gnome (51) delegates FileChooser to
  # Nautilus over D-Bus, so with Nautilus excluded every picker request fails
  # ("Delegated FileChooser call failed: The name is not activatable"). Route
  # FileChooser to the KDE backend instead -- the same KIO dialog Dolphin uses.
  xdg.portal = {
    extraPortals = [ pkgs.kdePackages.xdg-desktop-portal-kde ];
    # This lands in /etc/xdg/xdg-desktop-portal/gnome-portals.conf and fully
    # replaces gnome-session's copy in share/, so its Secret line is carried
    # over. A ~/.config/xdg-desktop-portal/gnome-portals.conf would override
    # this one in turn -- don't leave one lying around.
    config.gnome = {
      default = [
        "gnome"
        "gtk"
      ];
      "org.freedesktop.impl.portal.FileChooser" = [ "kde" ];
      "org.freedesktop.impl.portal.Secret" = [
        "oo7-portal"
        "gnome-keyring"
      ];
    };
  };

  # Make GTK3 apps go through the portal instead of drawing GTK's own
  # in-process chooser.
  #
  # Do NOT add GDK_DEBUG=portals here for GTK4. Session-wide it also hits the
  # portal backends themselves (xdg-desktop-portal-gnome is GTK4): they block
  # on org.freedesktop.portal.Desktop while xdg-desktop-portal blocks on them,
  # a deadlock broken only by 25s D-Bus timeouts. GNOME Shell's startup waits
  # on the Screencast service caught in that chain, which froze the desktop
  # for ~90s at login. Scope it to a single app's launcher if ever needed.
  environment.sessionVariables.GTK_USE_PORTAL = "1";
}
