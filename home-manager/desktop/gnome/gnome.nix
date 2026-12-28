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
    # Drop-down terminal, toggled with Super+T (see dconf below). The added line
    # makes a tap of Super alone hide it too; the overview still opens.
    (gnomeExtensions.ddterm.overrideAttrs {
      postPatch = ''
        substituteInPlace ddterm/shell/extension.js --replace-fail \
          "function bind_keys(settings, app_control, rollback) {" \
          "function bind_keys(settings, app_control, rollback) {
            global.display.connectObject('overlay-key', () => app_control.hide().catch(logError), app_control); rollback.push(() => global.display.disconnectObject(app_control));"
      '';
    })
    wmctrl
  ];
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
        "ddterm@amezin.github.com"
      ];
    };
    # Replaces ddterm's default F12, which collides with browser devtools.
    "com/github/amezin/ddterm" = {
      ddterm-toggle-hotkey = [ "<Super>t" ];

      # Appearance mirroring home-manager/terminal/wezterm.lua (Tokyo Night,
      # JetBrainsMono Nerd Font 12, opaque background, top tab bar, steady block
      # cursor). Not mirrorable: per-tab custom colors (only theme-variant).
      theme-variant = "dark";
      use-theme-colors = false;
      foreground-color = "#c0caf5";
      background-color = "#1a1b26";
      cursor-colors-set = true;
      cursor-background-color = "#c0caf5";
      cursor-foreground-color = "#1a1b26";
      highlight-colors-set = true;
      highlight-background-color = "#283457";
      highlight-foreground-color = "#c0caf5";
      palette = [
        "#15161e"
        "#f7768e"
        "#9ece6a"
        "#e0af68"
        "#7aa2f7"
        "#bb9af7"
        "#7dcfff"
        "#a9b1d6"
        "#414868"
        "#f7768e"
        "#9ece6a"
        "#e0af68"
        "#7aa2f7"
        "#bb9af7"
        "#7dcfff"
        "#c0caf5"
      ];
      transparent-background = false;
      background-opacity = 1.0;

      use-system-font = false;
      custom-font = "JetBrainsMono Nerd Font Regular 12";

      tab-policy = "always";
      tab-position = "top";

      cursor-shape = "block";
      cursor-blink-mode = "off";

      # In-terminal shortcuts mirroring home-manager/terminal/wezterm.lua (plus
      # the wezterm defaults that config doesn't override, e.g. Ctrl+Shift+C/V).
      # Not mirrorable: wezterm's SendKey remaps, Ctrl+A copy-scrollback,
      # right-click paste, Ctrl+N/Ctrl+Q (ddterm has a single window).
      shortcut-terminal-copy = [
        "<Alt>c"
        "<Ctrl><Shift>c"
        "Copy"
      ];
      shortcut-terminal-paste = [
        "<Ctrl>v"
        "<Ctrl><Shift>v"
        "Paste"
      ];

      shortcut-win-new-tab = [
        "<Ctrl>t"
        "<Ctrl><Shift>t"
      ];
      shortcut-page-close = [
        "<Ctrl>w"
        "<Ctrl><Shift>w"
      ];
      shortcut-next-tab = [
        "<Ctrl>Tab"
        "<Ctrl>Page_Down"
      ];
      shortcut-prev-tab = [
        "<Ctrl><Shift>Tab"
        "<Ctrl><Shift>ISO_Left_Tab"
        "<Ctrl>Page_Up"
      ];
      # Ctrl+N like wezterm; ddterm's Alt+N defaults would eat readline's
      # digit-argument. Ctrl+0 stays font reset, as in wezterm.
      shortcut-switch-to-tab-1 = [ "<Ctrl>1" ];
      shortcut-switch-to-tab-2 = [ "<Ctrl>2" ];
      shortcut-switch-to-tab-3 = [ "<Ctrl>3" ];
      shortcut-switch-to-tab-4 = [ "<Ctrl>4" ];
      shortcut-switch-to-tab-5 = [ "<Ctrl>5" ];
      shortcut-switch-to-tab-6 = [ "<Ctrl>6" ];
      shortcut-switch-to-tab-7 = [ "<Ctrl>7" ];
      shortcut-switch-to-tab-8 = [ "<Ctrl>8" ];
      shortcut-switch-to-tab-9 = [ "<Ctrl>9" ];
      shortcut-switch-to-tab-10 = lib.hm.gvariant.mkEmptyArray lib.hm.gvariant.type.string;

      # ddterm names splits by the divider: "vertical-split" puts panes side by
      # side (wezterm SplitHorizontal), "horizontal-split" stacks them.
      shortcut-split-vertical = [
        "<Ctrl><Alt>h"
        "<Ctrl><Alt>l"
      ];
      shortcut-split-horizontal = [
        "<Ctrl><Alt>j"
        "<Ctrl><Alt>k"
      ];
      # ddterm allows at most two panes, so every direction means "the other one".
      shortcut-focus-other-pane = [
        "<Ctrl><Shift>h"
        "<Ctrl><Shift>j"
        "<Ctrl><Shift>k"
        "<Ctrl><Shift>l"
      ];
      # inc moves the divider right/down.
      shortcut-split-position-dec = [
        "<Ctrl><Alt>Left"
        "<Ctrl><Alt>Up"
      ];
      shortcut-split-position-inc = [
        "<Ctrl><Alt>Right"
        "<Ctrl><Alt>Down"
      ];
      # Ctrl+Shift+H went to pane focus above.
      shortcut-find-prev = [ "<Ctrl><Alt><Shift>g" ];

      shortcut-font-scale-increase = [
        "<Ctrl>equal"
        "<Ctrl>plus"
      ];
    };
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
