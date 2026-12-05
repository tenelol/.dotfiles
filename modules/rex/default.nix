{
  delib,
  hostTraits,
  pkgs,
  ...
}:
delib.module {
  name = "rex";

  options = delib.singleEnableOption hostTraits.darwinDesktop;

  home.ifEnabled = {
    # The app is installed by hand and updates itself, keeping its CLI beside
    # its server; Current follows those updates.
    home.packages = [
      (pkgs.writeShellScriptBin "rex" ''
        exec "$HOME/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex" "$@"
      '')
    ];

    # Rex only reads init.lua, so a store link is enough. Its theme and font
    # live in Settings, not here.
    xdg.configFile."rex/init.lua" = {
      force = true;
      source = ./files/init.lua;
    };
  };
}
