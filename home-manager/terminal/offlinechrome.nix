{ pkgs, ... }:
let
  # Claude's Chrome runs on its own hidden X display, so when the Claude
  # extension raises its window it cannot take focus from the real desktop.
  # The display keeps drawing whether or not anyone is viewing it.
  # `ccstart` starts it, `ccview` (or `cc`) shows it, `ccstop` quits it.
  # Closing the viewer leaves Chrome running; quitting Chrome closes the display.
  common = ''
    set -u
    display=":57"
    run="''${XDG_RUNTIME_DIR:?}/offlinechrome"
    socket="$run/vnc.sock"
    auth="$run/xauthority"
    profile="$HOME/.config/offlinechrome"

    # Chrome's profile lock is a symlink to <host>-<pid>
    chrome_running() {
      local lock
      lock=$(readlink "$profile/SingletonLock" 2>/dev/null) || return 1
      kill -0 "''${lock##*-}" 2>/dev/null
    }
    screen_running() {
      [ -S "$socket" ] && XAUTHORITY="$auth" ${pkgs.xset}/bin/xset -display "$display" q >/dev/null 2>&1
    }
  '';

  session = pkgs.writeShellScript "offlinechrome-session" ''
    ${common}
    # Only this user can reach the display (cookie) or the viewer socket (0600)
    umask 077
    mkdir -p "$run"
    rm -f "$socket" "$auth"
    cookie=$(od -An -N16 -tx1 /dev/urandom | tr -d ' \n')
    touch "$auth"
    ${pkgs.xauth}/bin/xauth -q -f "$auth" add "$display" . "$cookie"

    ${pkgs.tigervnc}/bin/Xvnc "$display" -auth "$auth" -geometry 1920x1000 -depth 24 \
      -SecurityTypes None -rfbport -1 -rfbunixpath "$socket" -rfbunixmode 0600 \
      -AcceptSetDesktopSize=0 &
    server=$!
    trap 'kill "$server" 2>/dev/null; wait "$server"; rm -f "$socket" "$auth"' EXIT

    export DISPLAY="$display" XAUTHORITY="$auth" GDK_BACKEND=x11
    unset WAYLAND_DISPLAY
    for _ in $(seq 50); do
      screen_running && break
      sleep 0.1
    done

    ${pkgs.openbox}/bin/openbox &
    google-chrome-stable --user-data-dir="$profile" --ozone-platform=x11 \
      --disable-backgrounding-occluded-windows --no-first-run --start-maximized
  '';

  ccstart = pkgs.writeShellScriptBin "ccstart" ''
    ${common}
    if screen_running; then
      echo "Already running. Use ccview to see it."
      exit 0
    fi
    if chrome_running; then
      echo "Claude's Chrome is open on the normal desktop. Close that window, then run this again." >&2
      exit 1
    fi
    ${pkgs.util-linux}/bin/setsid -f ${session} >/dev/null 2>&1 </dev/null
    for _ in $(seq 100); do
      if screen_running && chrome_running; then
        echo "Running in the background. Use ccview to see it."
        exit 0
      fi
      sleep 0.1
    done
    echo "It did not start within 10 seconds." >&2
    exit 1
  '';

  ccview = pkgs.writeShellScriptBin "ccview" ''
    ${common}
    if ! screen_running; then
      echo "Claude's Chrome is not running. Start it with ccstart." >&2
      exit 1
    fi
    ${pkgs.util-linux}/bin/setsid -f ${pkgs.tigervnc}/bin/vncviewer -Shared=1 -RemoteResize=0 -Maximize=1 \
      "$socket" >/dev/null 2>&1 </dev/null
  '';

  ccstop = pkgs.writeShellScriptBin "ccstop" ''
    ${common}
    if ! chrome_running; then
      echo "Claude's Chrome is not running."
      exit 0
    fi
    # Ask Chrome to quit normally; the hidden display closes itself afterwards
    lock=$(readlink "$profile/SingletonLock")
    kill "''${lock##*-}"
    for _ in $(seq 100); do
      if ! chrome_running && [ ! -e "$socket" ]; then
        echo "Stopped."
        exit 0
      fi
      sleep 0.1
    done
    echo "It is still running after 10 seconds. Look at it with ccview." >&2
    exit 1
  '';
in
{
  home.packages = [
    ccstart
    ccview
    ccstop
  ];

  # `cc` is also gcc's compiler command, so a package by that name would clash
  # with gcc. This only exists in zsh, and `cc` with arguments still compiles.
  programs.zsh.initContent = ''
    cc() {
      if [[ $# -eq 0 ]]; then
        ccview
      else
        command cc "$@"
      fi
    }
  '';
}
