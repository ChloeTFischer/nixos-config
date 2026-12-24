# `run <name>` and `stop <name>`: start and stop things on demand.
#
#   run aa | run autoapply       start the Autoapply page and open it
#   stop aa | stop autoapply     stop it (refuses mid-draft/fill; --force overrides)
#   run p | run photo            start Immich, wait until it answers
#   run p --overnight            same, but skip the next 3 AM automatic stop
#   stop p | stop photo          stop Immich and free its memory
#
# To add another, add an entry to `targets`: the names it answers to, and the
# bash to run for each command. "$@" holds whatever was typed after the name.
# These are real programs, not zsh aliases, so `ssh penglpc run p` works too.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  immichPort = toString config.services.immich.port;

  targets = [
    {
      names = [
        "aa"
        "autoapply"
      ];
      # Claude sessions also use the unit name autoapply-web; keep them the same.
      # The unit gets PATH and the display variables (which Fill needs to open a
      # browser) from the systemd user session.
      run = ''
        dir="$HOME/Jobs/applications/autoapply"
        url=http://127.0.0.1:8765
        if curl -s -o /dev/null "$url"; then
          echo "Already running: $url"
        else
          systemd-run --user --quiet --collect --unit=autoapply-web \
            -p WorkingDirectory="$dir" \
            -p StandardOutput=append:"$dir/logs/web.log" \
            -p StandardError=append:"$dir/logs/web.log" \
            "$(command -v python3)" aa.py web --no-open --port 8765
          for _ in $(seq 60); do
            curl -s -o /dev/null "$url" && break
            sleep 0.5
          done
          if ! curl -s -o /dev/null "$url"; then
            echo "Autoapply did not answer in 30 seconds. See: $dir/logs/web.log" >&2
            exit 1
          fi
          echo "Ready: $url"
        fi
        if [ -n "''${WAYLAND_DISPLAY:-}''${DISPLAY:-}" ]; then
          setsid -f xdg-open "$url" >/dev/null 2>&1
        fi
      '';
      stop = ''
        if ! systemctl --user --quiet is-active autoapply-web; then
          if curl -s -o /dev/null http://127.0.0.1:8765; then
            echo "Autoapply was started by hand. Press Ctrl-C in its terminal." >&2
            exit 1
          fi
          echo "Autoapply is not running."
          exit 0
        fi
        # Drafts and fills are child processes of the page, so they would die too.
        cgroup=$(systemctl --user show -P ControlGroup autoapply-web)
        if [ "$(wc -l < "/sys/fs/cgroup$cgroup/cgroup.procs")" -gt 1 ] && [ "''${1:-}" != "--force" ]; then
          echo "A draft or fill is still running, and stopping would kill it." >&2
          echo "To stop anyway: stop aa --force" >&2
          exit 1
        fi
        systemctl --user stop autoapply-web
        echo "Autoapply stopped."
      '';
    }
    {
      names = [
        "p"
        "photo"
      ];
      # photos.target and its permissions are set up in photos.nix.
      run = ''
        if [ "''${1:-}" = "--overnight" ]; then
          touch /run/photos/keep-running
        fi
        systemctl --no-ask-password start photos.target
        echo "Starting Immich..."
        for _ in $(seq 90); do
          if curl -fs http://localhost:${immichPort}/api/server/ping >/dev/null; then
            echo "Ready: http://penglpc:${immichPort}"
            exit 0
          fi
          sleep 2
        done
        echo "Immich did not answer in 3 minutes. See: journalctl -u immich-server" >&2
        exit 1
      '';
      stop = ''
        rm -f /run/photos/keep-running
        systemctl --no-ask-password stop photos.target
        echo "Immich stopped."
      '';
    }
  ];

  mkCommand =
    verb:
    pkgs.writeShellApplication {
      name = verb;
      runtimeInputs = [
        config.systemd.package
        pkgs.curl
        pkgs.util-linux
        pkgs.xdg-utils
      ];
      text = ''
        name="''${1:-}"
        if [ $# -gt 0 ]; then shift; fi
        case "$name" in
        ${lib.concatMapStrings (t: ''
          ${lib.concatStringsSep " | " t.names})
          ${t.${verb}}
          ;;
        '') targets}
        *)
          echo "Usage: ${verb} <name>, where <name> is one of:" >&2
          ${lib.concatMapStrings (t: ''
            echo "  ${lib.concatStringsSep ", " t.names}" >&2
          '') targets}
          exit 2
          ;;
        esac
      '';
    };
in
{
  environment.systemPackages = [
    (mkCommand "run")
    (mkCommand "stop")
  ];
}
