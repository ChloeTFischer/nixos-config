{
  inputs,
  lib,
  pkgs,
  ...
}:
let
  # skwd-wall takes desktop colours from the wallpaper unless told not to. It
  # saves its own settings in this file, so only these keys are set. Animated
  # wallpapers start out pausing while a window is focused; its settings can
  # change that.
  skwdDefaults = pkgs.writeShellApplication {
    name = "skwd-wall-defaults";
    runtimeInputs = with pkgs; [
      coreutils
      jq
    ];
    text = ''
      config="''${XDG_CONFIG_HOME:-$HOME/.config}/skwd-wall-v2/config.json"
      mkdir -p "$(dirname "$config")"
      [ -s "$config" ] || echo '{}' > "$config"
      jq '.theme.policy = "off" | .playback = {focused: true} + .playback' \
        "$config" > "$config.new"
      mv "$config.new" "$config"
    '';
  };
in
{
  imports = [ inputs.skwd-wall.nixosModules.default ];

  # Draws the wallpaper in Umbriel. Noctalia's own is off in noctalia.toml.
  services.skwd-deck = {
    enable = true;
    # Downloads Wallpaper Engine scenes through the running Steam client, from
    # an account that owns Wallpaper Engine.
    extraPackages = [
      inputs.skwd-wall.packages.${pkgs.stdenv.hostPlatform.system}.skwd-deck-steamworks
    ];
  };

  # Bound to Umbriel's target, like Noctalia (./umbriel.nix). The default also
  # starts it in GNOME, which it doesn't support.
  systemd.user.services.skwd-walld = {
    wantedBy = lib.mkForce [ "umbriel-session.target" ];
    after = lib.mkForce [ "umbriel-session.target" ];
    partOf = lib.mkForce [ "umbriel-session.target" ];
    # Its unit has no shell, which the hooks it runs after a change need.
    path = with pkgs; [
      bash
      yt-dlp
      ffmpeg
    ];
    serviceConfig.ExecStartPre = lib.getExe skwdDefaults;
  };
}
