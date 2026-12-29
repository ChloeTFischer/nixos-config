{
  config,
  lib,
  pkgs,
  ...
}:
{
  home.packages = with pkgs; [
    gnomeExtensions.appindicator
    gnomeExtensions.color-picker
    gnomeExtensions.window-calls
    # Drops WezTerm down with Super+V (see dconf below). The patch makes a tap of
    # Super alone hide it too; the overview still opens.
    (gnomeExtensions.quake-terminal.overrideAttrs {
      postPatch = ''
        substituteInPlace extension.js \
          --replace-fail \
            'this._appSystem = Shell.AppSystem.get_default();' \
            'this._appSystem = Shell.AppSystem.get_default();
            global.display.connectObject("overlay-key", () => {
              const window = this._quakeMode?.terminalWindow;
              if (window && !window.is_hidden())
                this._quakeMode._hideTerminalWithAnimationBottomUp();
            }, this);' \
          --replace-fail \
            'Main.wm.removeKeybinding("terminal-shortcut");' \
            'Main.wm.removeKeybinding("terminal-shortcut");
            global.display.disconnectObject(this);'
      '';
    })
    wmctrl
  ];
  # The drop-down gets its own app ID and process, so the extension can't grab a
  # normal WezTerm window, and Ctrl+Q in one doesn't close the other.
  xdg.desktopEntries.wezterm-dropdown = {
    name = "WezTerm Drop-down";
    exec = "${pkgs.wezterm}/bin/wezterm --config \"window_decorations='NONE'\" start --always-new-process --class wezterm-dropdown";
    icon = "org.wezfurlong.wezterm";
    noDisplay = true;
    settings.StartupWMClass = "wezterm-dropdown";
  };
  dconf.settings = {
    "org/gnome/shell" = {
      disable-user-extensions = false;
      # window-calls (needed by the Ulauncher window switcher) lags behind new
      # GNOME Shell versions and is otherwise marked OUT OF DATE and not loaded.
      disable-extension-version-validation = true;
      enabled-extensions = [
        "touchx@neuromorph"
        "appindicatorsupport@rgcjonas.gmail.com"
        "window-calls@domandoman.xyz"
        "quake-terminal@diegodario88.github.io"
      ];
    };
    "org/gnome/shell/extensions/quake-terminal" = {
      terminal-id = "wezterm-dropdown.desktop";
      terminal-shortcut = [ "<Super>v" ];
      # Same as ddterm's defaults.
      vertical-size = 60;
      render-on-current-monitor = true;
    };
    # Super+V is the drop-down terminal, so notifications keep only Super+M.
    "org/gnome/shell/keybindings".toggle-message-tray = [ "<Super>m" ];
    "org/gnome/desktop/wm/keybindings" = {
      switch-to-workspace-left = [ "<Control><Super>Left" ];
      switch-to-workspace-right = [ "<Control><Super>Right" ];
      switch-to-workspace-up = [ "<Control><Super>Up" ];
      switch-to-workspace-down = [ "<Control><Super>Down" ];
      move-to-workspace-left = [ "<Control><Super><Shift>Left" ];
      move-to-workspace-right = [ "<Control><Super><Shift>Right" ];
      move-to-workspace-up = [ "<Control><Super><Shift>Up" ];
      move-to-workspace-down = [ "<Control><Super><Shift>Down" ];
      switch-input-source = [ ];
      switch-input-source-backward = [ ];
    };

    "org/gnome/settings-daemon/plugins/media-keys" = {
      custom-keybindings = lib.hm.gvariant.mkArray lib.hm.gvariant.type.string [
        "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom0/"
        "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom1/"
      ];
    };

    "org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom0" = {
      name = "Open WezTerm";
      command = "${pkgs.wezterm}/bin/wezterm";
      binding = "<Super><Shift>1";
    };

    "org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom1" = {
      name = "Open Ulauncher";
      command = "ulauncher-toggle";
      binding = "<Super>r";
    };
  };
}
