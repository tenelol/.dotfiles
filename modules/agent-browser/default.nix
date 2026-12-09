{
  delib,
  hostTraits,
  lib,
  pkgs,
  ...
}:
delib.module {
  name = "agent-browser";

  options = delib.singleEnableOption hostTraits.linuxDesktop;

  home.ifEnabled = {
    home.packages = [
      pkgs.agent-browser
      pkgs.google-chrome
    ];

    # `agent-browser install` downloads Chrome for Testing, which does not run
    # on NixOS; point agent-browser at pkgs.google-chrome instead.
    home.file.".agent-browser/config.json" = {
      source = (pkgs.formats.json { }).generate "agent-browser-config.json" {
        executablePath = lib.getExe pkgs.google-chrome;
      };
      force = true;
    };
  };
}
