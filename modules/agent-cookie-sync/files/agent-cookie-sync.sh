#!/usr/bin/env bash
# Copy the Chrome cookies of one agent VM into the other, without restarting either Chrome.
set -euo pipefail

case "${1:-main}" in
  main | agent-main) from=agent-main to=agent-sub ;;
  sub | agent-sub) from=agent-sub to=agent-main ;;
  *)
    echo "Usage: agent-cookie-sync [main|sub]  (the VM to copy from, default main)" >&2
    exit 2
    ;;
esac

script="$(dirname "$0")/cookies.mjs"
# The cookies stay in memory: they travel inside the script fed to the receiving node.
cookies=$(ssh -T "agent@$from" node - export <"$script")
printf '%s -> %s: ' "$from" "$to"
{
  printf 'globalThis.COOKIES = %s;\n' "$cookies"
  cat "$script"
} | ssh -T "agent@$to" node - import
