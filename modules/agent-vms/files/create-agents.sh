#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
user_data=$(<agent-cloud-init.yaml)
for name in agent-main agent-sub; do
  if incus info "local:$name" >/dev/null 2>&1; then
    echo "$name already exists"
    continue
  fi
  incus launch images:debian/13/cloud "local:$name" --vm --profile agent \
    --config "cloud-init.user-data=$user_data"
done
