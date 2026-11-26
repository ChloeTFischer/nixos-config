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
  # FileChooser to xdg-desktop-portal-gtk, which draws its own GTK dialog and
  # is already part of the GNOME portal set.
  #
  # Don't route it to xdg-desktop-portal-kde instead: on startup it registers
  # with the host portal (org.freedesktop.portal.Registry) while
  # xdg-desktop-portal is blocked creating its proxy, so the two deadlock until
  # a 25s D-Bus timeout and the FileChooser interface is dropped entirely. That
  # stall chains into GNOME Shell's Screencast service and froze the desktop
  # for ~90s at login.
  xdg.portal.config.gnome = {
    # This lands in /etc/xdg/xdg-desktop-portal/gnome-portals.conf and fully
    # replaces gnome-session's copy in share/, so its Secret line is carried
    # over. A ~/.config/xdg-desktop-portal/gnome-portals.conf would override
    # this one in turn -- don't leave one lying around.
    default = [
      "gnome"
      "gtk"
    ];
    "org.freedesktop.impl.portal.FileChooser" = [ "gtk" ];
    "org.freedesktop.impl.portal.Secret" = [
      "oo7-portal"
      "gnome-keyring"
    ];
  };

  # Do NOT set GTK_USE_PORTAL=1 (GTK3) or GDK_DEBUG=portals (GTK4) session-wide.
  # Besides file choosers they make GTK read its settings through
  # org.freedesktop.portal.Settings, and that includes the portal backends
  # themselves (xdg-desktop-portal-gtk is GTK3, -gnome is GTK4): each blocks on
  # xdg-desktop-portal while it blocks on them, the same login freeze as above.
  # Scope either to a single app's launcher if ever needed.
}
