{ delib, ... }:
delib.rice {
  name = "hyprland";

  myconfig = {
    desktop.linux.windowManager = "hyprland";
    theme.colors = "wallpaper";
  };
}
