{
  delib,
  homeDir,
  hostTraits,
  lib,
  pkgs,
  ...
}:
let
  app = lib.escapeShellArg "${homeDir}/Applications/Trackpad Shortcuts.app";
  launch = pkgs.writeShellScript "open-trackpad-shortcuts" ''
    if [ -x ${app}/Contents/MacOS/TrackpadShortcuts ]; then
      exec /usr/bin/open -gj -a ${app}
    fi
  '';
in
delib.module {
  name = "trackpad-shortcuts";

  options = delib.singleEnableOption hostTraits.darwinDesktop;

  home.ifEnabled.launchd.agents.trackpad-shortcuts = {
    enable = true;
    config = {
      ProgramArguments = [ "${launch}" ];
      RunAtLoad = true;
    };
  };
}
