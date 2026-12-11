{
  delib,
  pkgs,
  profile,
  ...
}:
delib.module {
  name = "nixos.steam";

  options = delib.singleEnableOption false;

  nixos.ifEnabled = {
    programs.gamemode.enable = true;
    users.users.${profile.username}.extraGroups = [ "gamemode" ];

    programs.steam = {
      enable = true;
      # Steam runs under xwayland-satellite, which does not scale X11 clients,
      # so its UI is tiny on the 4K monitor (niri scale 1.75).
      package = pkgs.steam.override {
        extraEnv.STEAM_FORCE_DESKTOPUI_SCALING = "1.75";
      };
      remotePlay.openFirewall = true;
      dedicatedServer.openFirewall = true;
    };

    environment.systemPackages = with pkgs; [
      xwayland-satellite
    ];

    services.udev.extraRules = ''
      SUBSYSTEM=="input", ATTRS{idVendor}=="26ce", ATTRS{idProduct}=="01a2", ENV{ID_INPUT_JOYSTICK}="0", ENV{ID_INPUT_KEYBOARD}="0"
    '';
  };
}
