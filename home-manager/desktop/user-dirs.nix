{ config, ... }:
let
  home = config.home.homeDirectory;
  media = "${home}/Media";
in
{
  xdg.userDirs = {
    enable = true;
    setSessionVariables = false;
    desktop = home;
    download = "${home}/Downloads"; # symlink to ~/Unsorted usually, see dlto in aliases.nix
    publicShare = home;
    music = "${media}/Music";
    pictures = "${media}/Pictures";
    videos = "${media}/Videos";
  };

  # Replace the existing hand-written files
  xdg.configFile."user-dirs.dirs".force = true;
}
