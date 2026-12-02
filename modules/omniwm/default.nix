{
  delib,
  desktopSelection,
  homeDir,
  hostTraits,
  hm,
  inputs,
  lib,
  pkgs,
  stopDarwinWindowManager,
  ...
}:
delib.scopedModule {
  name = "omniwm";
  scope = hostTraits.darwinDesktop;

  options = delib.moduleOptions {
    enable = delib.readOnly (delib.boolOption desktopSelection.omniwm);
  };

  # darwin-installers copies pkgs.omniwm into /Applications.
  darwin.always.nixpkgs.overlays = [ inputs.omniwm.overlays.default ];

  darwin.ifEnabled.home-manager.sharedModules = [ inputs.omniwm.homeManagerModules.default ];

  # The menu bar stays up behind the OmniWM bar instead of auto-hiding. When it
  # slid in at the top edge, Phi came to the front and pulled its workspace
  # along. OmniWM itself turns auto-hide on at launch; the
  # omniwm-menu-bar agent below turns it back off (docs/window-managers.md).
  darwin.ifEnabled.system.defaults.NSGlobalDomain._HIHideMenuBar = lib.mkForce false;

  darwin.ifDisabled.system.activationScripts.preActivation.text = stopDarwinWindowManager {
    labels = [ "org.nix-community.home.omniwm" ];
    processes = [ "OmniWM" ];
  };

  home.ifEnabled = {
    # Template for OmniWM App Theming; registering it is a one-time GUI step
    # (docs/wallpaper-theming.md).
    xdg.configFile."omniwm/app-themes/nvim-palette".source = ./files/app-themes/nvim-palette;
    # The bar's own OmniShell profile. Selecting it is a one-time
    # `omniwmctl shell profile tener` (docs/window-managers.md). Linked file by
    # file: OmniWM writes its own state files into the profile folders.
    xdg.configFile."omniwm/shell/tener" = {
      source = ./files/shell/tener;
      recursive = true;
    };
    programs.omniwm = {
      enable = true;
      # The signed app lives in /Applications via darwin-installers; a second
      # copy linked into Home Manager Apps would compete as a window manager.
      package = pkgs.emptyDirectory;
      # Values that differ from omniwm.nix's defaults. Lists other than hotkeys
      # replace the defaults whole, so appRules and workspaces are complete.
      # Settings made in the GUI are reverted on the next switch unless added
      # here.
      settings = ./files/settings.toml;
      preserveSettings = [
        # Recolored from the wallpaper by modules/ghostty/files/wallpaper-theme.py.
        "borders.color"
        "borders.gradient"
        # Per-display layout, keyed by this machine's display UUIDs.
        "monitors"
        "routing"
      ];
      # Restart only after a crash. OmniWM exits cleanly when it finds another
      # instance (or is quit), and an unconditional KeepAlive turned that into
      # an endless "competing window manager" dialog loop.
      launchd.keepAlive = {
        Crashed = true;
        SuccessfulExit = false;
      };
    };
    launchd.agents.omniwm.config = {
      Program = lib.mkForce "/Applications/OmniWM.app/Contents/MacOS/OmniWM";
      ProcessType = "Interactive";
    };
    # OmniWM writes the auto-hide preference into the global domain.
    launchd.agents.omniwm-menu-bar = {
      enable = true;
      config = {
        ProgramArguments = [
          "/bin/bash"
          "${./files/keep-menu-bar-visible.sh}"
        ];
        WatchPaths = [ "${homeDir}/Library/Preferences/.GlobalPreferences.plist" ];
        RunAtLoad = true;
        StandardOutPath = "/tmp/omniwm-menu-bar.log";
        StandardErrorPath = "/tmp/omniwm-menu-bar.log";
      };
    };
    home.activation.registerOmniwm = hm.dag.entryAfter [ "setupLaunchAgents" ] ''
      $DRY_RUN_CMD /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister \
        -f /Applications/OmniWM.app
    '';
  };
}
