{
  config,
  lib,
  pkgs,
  ...
}:
{
  programs.zsh = {
    shellAliases = {
      # Shell
      ls = "eza --icons";
      rzsh = "exec zsh";
      count = "find . -type f | wc -l";

      #Jump
      jc = "cd ~/Config/nix";
      jh = "cd ~/Config/nix/home-manager";
      jd = "cd ~/Dropbox";
      j4414 = "jd; cd cs4414";
      j3110 = "jd; cd cs3110";
      j4110 = "jd; cd cs4110";
      jcuair = "cd ~/cuair";
      jcgb = "jcuair; cd gs-backend";
      jcgc = "jcuair; cd cs-backend";
      jcfb = "jcuair; cd gs-frontend";
      jcfc = "jcuair; cd cs-frontend";

      #Edit
      ec = "code ~/Config/nix/nixos/configuration.nix";
      ecd = "code ~/Config/nix";
      eh = "code ~/Config/nix/home-manager/home.nix";
      ea = "code ~/Config/nix/home-manager/terminal/aliases.nix";

      # Format all nix files
      nfmt = "nix fmt ~/Config/nix";

      #system
      hibernate = "sudo systemctl hibernate";
      bye = "shutdown -r now";
      fixaudio = "amixer -c 0 cset numid=3 on";
      redisplay = "sudo systemctl restart display-manager";
      reloadniri = "niri msg action load-config-file";
      syncniri = "(cd ~/Config/nix/home-manager/desktop/niri && python ./sync-from-gui.py)";

      #git
      gl = "git log --oneline";
      gld = "git log --oneline --decorate --graph --all";
      gs = "git status";

      #Steam(can't put these in launch options, aliases aren't working there)
      steam-nvidia = "DRI_PRIME=1 __NV_PRIME_RENDER_OFFLOAD=1 __GLX_VENDOR_LIBRARY_NAME=nvidia %command%";
      msteam-nvidia = "mangohud DRI_PRIME=1 __NV_PRIME_RENDER_OFFLOAD=1 __GLX_VENDOR_LIBRARY_NAME=nvidia %command%";

      #ssh
      sshc = "ssh ptf34@ugclinux.cs.cornell.edu";
      sshcy = "ssh -Y ptf34@ugclinux.cs.cornell.edu";

      #only runs when you type it; Ctrl-C disconnects, or use cuvpndown
      #from another terminal)
      cuvpn = "sudo openconnect --protocol=anyconnect --useragent=AnyConnect cuvpn.cuvpn.cornell.edu";
      cuvpndown = "sudo pkill -INT -x openconnect";

      #local dev
      ldev = "cp ${toString ./bareflake.nix} ./flake.nix && echo 'source_up\nuse flake' > .envrc && git add . && direnv allow";

      #apps
      parabolic = "org.nickvision.tubeconverter";
    };

    initContent = ''
      # Nix only sees files git knows about, so register new ones. Edits don't
      # need staging, and skipping that avoids Seafile conflicts in .git/index.
      _nixnew() {
        git ls-files -z --others --exclude-standard | xargs -0 -r git add --intent-to-add --
      }

      # Dynamic NixOS rebuild
      rs() {
        (cd ~/Config/nix && nix fmt ./ && _nixnew) && nh os switch "$@"
      }

      # Dynamic home-manager rebuild
      rh() {
        (cd ~/Config/nix && nix fmt ./ && _nixnew) && nh home switch "$@"
      }

      # Rebuild both
      ra() {
        rs && rh
      }

      # Block sleep until Ctrl-C, or for a set time: awake | awake 30m | awake 1h 30m
      awake() {
        if [[ $# -eq 0 ]]; then
          echo "Blocking sleep until Ctrl-C"
          systemd-inhibit --what=sleep:idle:handle-lid-switch --who=awake --why="awake" sleep infinity
        else
          echo "Blocking sleep for $*"
          systemd-inhibit --what=sleep:idle:handle-lid-switch --who=awake --why="awake" sleep "$@"
        fi
      }

      # List saved ssh host aliases (from ~/.ssh/config and its Includes, wildcards skipped)
      sshlist() {
        awk 'tolower($1) == "host" { for (i = 2; i <= NF; i++) if ($i !~ /[*?!]/) print $i }' \
          ~/.ssh/config ~/.ssh/config.local 2>/dev/null | sort -u
      }

      # Search shell history
      hg() {
        history | grep "$@"
      }

      # Git helper functions
      gac() { gaa && gcmsg "$1"; }
      gacp() { gaa && gcmsg "$1" && gp; }

      # Silent cd
      cds() {
      cd "$@" > /dev/null 2>&1
      }

      # Loud cd
      cde() {
        if builtin cd "$@"; then
          ls
        fi
      }

      # Make a directory (and any parents) and cd into it
      mkcd() {
        [[ -z "$1" ]] && { echo "Usage: mkcd <dir>" >&2; return 2; }
        mkdir -p -- "$1" && builtin cd -- "$1"
      }

      # Run in background silently
      rbg() {
        eval "$*" &> /dev/null & 
      }

      # Launch IntelliJ detached so it survives closing the terminal: idea <path>
      idea() {
        setsid -f intellij-idea "$@" > /dev/null 2>&1
      }

      # Find a file
      ffind() {
          [[ -z "$1" ]] && { echo "Usage: ffind <partial-filename> [dir]" >&2; return 2; }
          local file="$1"
          local dir="''${2:-.}"
          local match
          match=$(find "$dir" -type f -iname "*$file*" -print -quit 2>/dev/null)
          [[ -z "$match" ]] && { echo "No match" >&2; return 1; }
          printf '%s\n' "$match"
      }

      # Temporarily repoint ~/Downloads elsewhere, then revert to ~/Unsorted.
      # Revert is a transient systemd timer, so it survives closing the shell.
      DOWNLOADS_HOME="Unsorted"

      dlto() {
        local link="$HOME/Downloads"
        local dest="$1"
        local dur="''${2:-5min}"
        [[ -z "$dest" ]] && {
          echo "Usage: dlto <dir> [duration]   e.g. dlto ~/Dropbox/cs4414 10min" >&2
          return 2
        }
        if [[ -e "$link" && ! -L "$link" ]]; then
          echo "dlto: $link is a real directory, not a symlink - refusing to touch it" >&2
          return 1
        fi
        mkdir -p "$dest" || return 1
        systemctl --user stop dlto-revert.timer 2>/dev/null
        systemctl --user reset-failed dlto-revert.timer dlto-revert.service 2>/dev/null
        ln -sfn "''${dest:A}" "$link" || return 1
        if systemd-run --user --quiet --collect --unit=dlto-revert --on-active="$dur" \
             ln -sfn "$HOME/$DOWNLOADS_HOME" "$link"; then
          echo "~/Downloads -> ''${dest:A}   (reverts to ~/$DOWNLOADS_HOME in $dur)"
        else
          echo "dlto: could not schedule the revert, putting it back now" >&2
          dlback
          return 1
        fi
      }

      # Revert ~/Downloads immediately and cancel any pending revert.
      dlback() {
        systemctl --user stop dlto-revert.timer 2>/dev/null
        systemctl --user reset-failed dlto-revert.timer dlto-revert.service 2>/dev/null
        ln -sfn "$HOME/$DOWNLOADS_HOME" "$HOME/Downloads"
        echo "~/Downloads -> $(readlink -f "$HOME/Downloads")"
      }
    '';
  };
}
