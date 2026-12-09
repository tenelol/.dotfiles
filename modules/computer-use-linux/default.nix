{
  delib,
  desktopSelection,
  pkgs,
  profile,
  ...
}:
let
  computerUse = pkgs.callPackage ../../packages/computer-use-linux.nix { };
in
delib.module {
  name = "computer-use-linux";

  options = delib.singleEnableOption desktopSelection.niri;

  nixos.ifEnabled = {
    # niri has no RemoteDesktop portal, so pointer clicks go through uinput.
    hardware.uinput.enable = true;
    users.users.${profile.username}.extraGroups = [ "uinput" ];

    # Without this service NixOS sets NO_AT_BRIDGE=1 and GTK_A11Y=none,
    # hiding the accessibility tree from computer-use-linux.
    services.gnome.at-spi2-core.enable = true;
  };

  home.ifEnabled = {
    home.packages = [ computerUse ];
  };
}
