{
  delib,
  host,
  hostTraits,
  lib,
  pkgs,
  profile,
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

  # The NixOS modules, not plain packages: the app unlocks with system
  # authentication and `op` through a setgid binary, both set up here.
  nixos.ifEnabled.programs = {
    _1password.enable = true;
    _1password-gui = {
      enable = true;
      polkitPolicyOwners = [ profile.username ];
    };
  };
  # niri and Hyprland start no polkit agent, so the app's unlock with the
  # system password had nothing to ask with.
  nixos.ifEnabled.security.soteria.enable = true;
  # Zen is missing from the browsers 1Password's extension may connect from.
  nixos.ifEnabled.environment.etc."1password/custom_allowed_browsers" = {
    text = "zen\n";
    mode = "0755";
  };

  home.ifEnabled.home.packages = map (app: debApp (app // { inherit wrapperEnv; })) apps;
}
