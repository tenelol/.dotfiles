#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../../.."
source /etc/os-release
guest_bin=/run/current-system/sw/bin
for name in agent-main agent-sub; do
  vm="local:$name"
  if ! incus info "$vm" >/dev/null 2>&1; then
    incus launch "images:nixos/$VERSION_ID" "$vm" --vm --profile agent -c security.secureboot=false
  fi
  if [[ $(incus config get "$vm" image.os) != Nixos ]]; then
    echo "$name already exists with a different guest OS" >&2
    exit 1
  fi
  # Bootstrap without SSH. Subsequent updates can use nixos-rebuild --target-host.
  system=$(nix build --no-link --print-out-paths ".#nixosConfigurations.$name.config.system.build.toplevel")
  for _ in {1..90}; do
    if incus exec "$vm" -- "$guest_bin/true" 2>/dev/null; then break; fi
    sleep 2
  done
  missing=$(nix-store -qR "$system" | incus exec "$vm" -T -- "$guest_bin/xargs" "$guest_bin/nix-store" --check-validity --print-invalid)
  if [[ -n $missing ]]; then
    mapfile -t paths <<<"$missing"
    nix-store --export "${paths[@]}" | incus exec "$vm" -T -- "$guest_bin/nix-store" --import >/dev/null
  fi
  incus exec "$vm" -- "$guest_bin/hostname" "$name"
  incus exec "$vm" -- "$guest_bin/nix-env" -p /nix/var/nix/profiles/system --set "$system"
  incus exec "$vm" -- "$system/bin/switch-to-configuration" switch
done
