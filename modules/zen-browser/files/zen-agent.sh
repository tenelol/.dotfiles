#!/usr/bin/env bash
# Let agents drive the everyday Zen profile over Marionette, only on demand:
# Marionette sets navigator.webdriver and marks the window as remote-controlled,
# so Zen normally runs without it and this script restarts it in and out of
# that mode. The session is restored across each restart.
set -euo pipefail

port="${ZEN_AGENT_PORT:-2828}"
# ZEN_AGENT_PROFILE points the script at a throwaway profile for tests; by
# default it acts on the Zen that the desktop runs with its default profile.
test_profile="${ZEN_AGENT_PROFILE:-}"

usage() {
  cat <<'EOF'
usage: zen-agent <command>

  start    restart Zen with Marionette, restoring the session
  stop     restart Zen without Marionette, restoring the session
  status   print whether Zen runs and whether Marionette listens
  python   run python with selenium and the zen_agent module, e.g.
           zen-agent python - <<'PY'
           from zen_agent import connect
           d = connect()          # a new tab in the running Zen
           d.get("https://example.com"); print(d.title)
           d.close()              # close only the tab connect() opened
           PY
EOF
}

profile_dir() {
  if [ -n "$test_profile" ]; then
    printf '%s\n' "$test_profile"
    return
  fi
  local path
  path=$(awk -F= '
    /^\[/ { p = ""; d = 0 }
    $1 == "Path" { p = $2 }
    $1 == "Default" && $2 == "1" { d = 1 }
    d && p != "" { print p; exit }
  ' "$HOME/.zen/profiles.ini")
  [ -n "$path" ] || {
    echo "zen-agent: no default profile in ~/.zen/profiles.ini" >&2
    exit 1
  }
  case "$path" in
  /*) printf '%s\n' "$path" ;;
  *) printf '%s\n' "$HOME/.zen/$path" ;;
  esac
}

main_pid() {
  local pid cmdline
  for pid in $(pgrep -u "$(id -u)" -x '.zen-beta-wrapp' || true); do
    cmdline=$(tr '\0' ' ' <"/proc/$pid/cmdline" 2>/dev/null) || continue
    if [ -n "$test_profile" ]; then
      [[ "$cmdline" == *"--profile $test_profile "* ]] || continue
    else
      [[ "$cmdline" != *"--profile "* ]] || continue
    fi
    echo "$pid"
    return
  done
}

listening() {
  (exec 3<>"/dev/tcp/127.0.0.1/$port") 2>/dev/null
}

quit_zen() {
  local pid
  pid=$(main_pid)
  [ -n "$pid" ] || return 0
  # SIGTERM makes Firefox quit as from the menu, writing the session first.
  kill -TERM "$pid"
  for _ in $(seq 60); do
    kill -0 "$pid" 2>/dev/null || return 0
    sleep 0.5
  done
  echo "zen-agent: Zen (pid $pid) did not quit within 30s" >&2
  exit 1
}

launch_zen() {
  local profile
  profile=$(profile_dir)
  # Zen rewrites prefs.js when it quits, so this line is added after it has
  # quit; Zen clears the pref again once it has restored the session.
  echo 'user_pref("browser.sessionstore.resume_session_once", true);' >>"$profile/prefs.js"
  local args=(--name zen-beta)
  [ -z "$test_profile" ] || args+=(--headless --no-remote --profile "$test_profile")
  setsid -f zen-beta "${args[@]}" "$@" >/dev/null 2>&1 </dev/null
}

case "${1:-}" in
start)
  if listening; then
    echo "Marionette already listens on 127.0.0.1:$port"
    exit 0
  fi
  quit_zen
  launch_zen --marionette
  for _ in $(seq 60); do
    if listening; then
      echo "Marionette listens on 127.0.0.1:$port"
      exit 0
    fi
    sleep 0.5
  done
  echo "zen-agent: Marionette did not start on 127.0.0.1:$port" >&2
  exit 1
  ;;
stop)
  if ! listening; then
    echo "Marionette is not running"
    exit 0
  fi
  quit_zen
  launch_zen
  echo "Zen restarted without Marionette"
  ;;
status)
  pid=$(main_pid)
  echo "zen: ${pid:-not running}"
  if listening; then echo "marionette: 127.0.0.1:$port"; else echo "marionette: off"; fi
  ;;
python)
  shift
  export ZEN_AGENT_PORT="$port"
  exec @python@ "$@"
  ;;
-h | --help | help) usage ;;
*)
  usage >&2
  exit 2
  ;;
esac
