{
  delib,
  hostTraits,
  pkgs,
  ...
}:
let
  # Vendors ship these only as .deb from their own apt repositories, which
  # update them on Debian and Ubuntu. Here update.py moves the pins instead.
  apps = builtins.fromJSON (builtins.readFile ./files/apps.json);
  debApp = pkgs.callPackage ../../packages/deb-app.nix { };
in
delib.module {
  name = "linux-apps";

  options = delib.singleEnableOption hostTraits.linuxDesktop;

  home.ifEnabled.home.packages = map debApp apps;
}
