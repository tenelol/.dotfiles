{
  delib,
  desktopSelection,
  homeDir,
  hostTraits,
  hm,
  lib,
  pkgs,
  stopDarwinWindowManager,
  ...
}:
let
  localSeed = pkgs.writeText "omniwm-local-seed.luau" ''
    -- Machine-specific OmniWM overrides (monitors, routing) kept across switches.
    return {}
  '';
in
delib.scopedModule {
  name = "omniwm";
  scope = hostTraits.darwinDesktop;

  options = delib.moduleOptions {
    enable = delib.readOnly (delib.boolOption desktopSelection.omniwm);
  };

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

    # Deploy settings.luau as a regular file inside ~/.config/omniwm so relative
    # require("./...") resolves sibling helper modules reliably, and seed the
    # mutable helper files only when absent.
    home.activation.omniwmSettings = hm.dag.entryAfter [ "writeBoundary" "linkGeneration" ] ''
      config_dir="${homeDir}/.config/omniwm"
      $DRY_RUN_CMD ${pkgs.coreutils}/bin/mkdir -p "$config_dir"
      $DRY_RUN_CMD ${pkgs.coreutils}/bin/rm -f "$config_dir/settings.luau"
      $DRY_RUN_CMD ${pkgs.coreutils}/bin/install -m 0644 ${./files/settings.luau} "$config_dir/settings.luau"
      if [ ! -e "$config_dir/borders-theme.luau" ]; then
        $DRY_RUN_CMD ${pkgs.coreutils}/bin/install -m 0644 ${./files/borders-theme.luau} "$config_dir/borders-theme.luau"
      fi
      if [ ! -e "$config_dir/local.luau" ]; then
        $DRY_RUN_CMD ${pkgs.coreutils}/bin/install -m 0644 ${localSeed} "$config_dir/local.luau"
      fi
    '';

    # Restart only after a crash. OmniWM exits cleanly when it finds another
    # instance (or is quit), and an unconditional KeepAlive turned that into
    # an endless "competing window manager" dialog loop.
    launchd.agents.omniwm = {
      enable = true;
      config = {
        Program = "/Applications/OmniWM.app/Contents/MacOS/OmniWM";
        ProcessType = "Interactive";
        KeepAlive = {
          Crashed = true;
          SuccessfulExit = false;
        };
        RunAtLoad = true;
        EnvironmentVariables.XDG_CONFIG_HOME = "${homeDir}/.config";
        StandardOutPath = "${homeDir}/Library/Logs/omniwm.log";
        StandardErrorPath = "${homeDir}/Library/Logs/omniwm.err.log";
      };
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
