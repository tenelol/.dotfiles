{
  delib,
  host,
  hostTraits,
  lib,
  pkgs,
  ...
}:
let
  # Vendors ship these only as .deb from their own apt repositories, which
  # update them on Debian and Ubuntu. Here update.py moves the pins instead.
  apps = builtins.fromJSON (builtins.readFile ./files/apps.json);
  debApp = pkgs.callPackage ../../packages/deb-app.nix { };
  # ChatGPT's GPU sandbox blocks Mesa's GBM loader on the NVIDIA desktop.
  # Kept to these apps: a session-wide GBM_BACKEND is known to crash
  # Firefox-based browsers such as Zen.
  wrapperEnv = lib.optionalAttrs (host.name == "nvidia-desktop") { GBM_BACKEND = "nvidia-drm"; };
in
delib.module {
  name = "linux-apps";

  options = delib.singleEnableOption hostTraits.linuxDesktop;

  home.ifEnabled.home.packages = map (app: debApp (app // { inherit wrapperEnv; })) apps;
}
