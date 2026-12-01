{
  delib,
  desktopSelection,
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
  # along (docs/window-managers.md).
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
    # `omniwmctl shell profile tener` (docs/window-managers.md).
    # force replaces the copies placed by hand before the first switch.
    xdg.configFile."omniwm/shell/tener/shell.toml" = {
      source = ./files/shell/tener/shell.toml;
      force = true;
    };
    xdg.configFile."omniwm/shell/tener/widgets/status/init.luau" = {
      source = ./files/shell/tener/widgets/status/init.luau;
      force = true;
    };
    xdg.configFile."omniwm/shell/tener/widgets/spaces/init.luau" = {
      source = ./files/shell/tener/widgets/spaces/init.luau;
      force = true;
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
    home.activation.registerOmniwm = hm.dag.entryAfter [ "setupLaunchAgents" ] ''
      $DRY_RUN_CMD /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister \
        -f /Applications/OmniWM.app
    '';
  };
}
