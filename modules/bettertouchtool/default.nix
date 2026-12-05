{
  delib,
  hostTraits,
  ...
}:
delib.module {
  name = "bettertouchtool";

  options = delib.singleEnableOption hostTraits.darwinDesktop;

  # darwin-installers copies the app into /Applications. BetterTouchTool's own
  # "launch at login" setting stays off: reopening a running instance shows its
  # configuration window.
  home.ifEnabled.launchd.agents.bettertouchtool = {
    enable = true;
    config = {
      ProgramArguments = [
        "/usr/bin/open"
        "-gj"
        "-a"
        "/Applications/BetterTouchTool.app"
      ];
      RunAtLoad = true;
    };
  };
}
