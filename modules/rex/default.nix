{
  delib,
  hostTraits,
  ...
}:
delib.module {
  name = "rex";

  options = delib.singleEnableOption hostTraits.darwinDesktop;

  home.ifEnabled = {
    # Rex only reads init.lua, so a store link is enough. The app itself is
    # installed by hand; its theme and font live in Settings, not here.
    xdg.configFile."rex/init.lua" = {
      force = true;
      source = ./files/init.lua;
    };
  };
}
