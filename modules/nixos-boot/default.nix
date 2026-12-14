{ delib, ... }:
delib.module {
  name = "boot.efiLimine";

  options = delib.singleEnableOption false;

  nixos.ifEnabled.boot = {
    loader = {
      timeout = 2;
      limine = {
        enable = true;
        style = {
          wallpapers = [ ./files/rift.png ];
          wallpaperStyle = "centered";
        };
      };
      efi.canTouchEfiVariables = true;
    };
  };
}
