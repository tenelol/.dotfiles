{
  delib,
  hostTraits,
  hm,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  pinned = inputs.nixpkgs-vicinae.legacyPackages.${pkgs.stdenv.hostPlatform.system};
  package = pinned.vicinae.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [
      ./files/vicinae-compact-transition.patch
      ./files/vicinae-selection-highlight.patch
      ./files/vicinae-layer-shell-resize.patch
      ./files/vicinae-macos-launch-env.patch
      ./files/vicinae-macos-window.patch
      ./files/vicinae-smooth-transitions.patch
    ];
  });
  settings = pkgs.writeText "vicinae-settings.json" (
    builtins.toJSON (
      {
        close_on_focus_loss = true;
        pop_to_root_on_close = true;
        launcher_window.compact_mode.enabled = true;
        # modules/ghostty/files/wallpaper-theme.py writes both from the
        # wallpaper; until it first runs, Vicinae falls back to its own themes.
        theme.dark.name = "matugen-dark";
        theme.light.name = "matugen-light";
      }
      // lib.optionalAttrs hostTraits.darwinDesktop {
        # Qt maps Control to Command on macOS.
        global_shortcuts.toggle = "control+space";
      }
    )
  );
in
delib.module {
  name = "vicinae";

  options = delib.singleEnableOption hostTraits.desktop;

  # Vicinae watches the application directories it resolved at start, but a
  # switch only repoints /run/current-system and /etc/profiles at new store
  # paths, so apps installed since then stay hidden until it restarts.
  nixos.ifEnabled.system.userActivationScripts.vicinae-rescan = ''
    ${pkgs.systemd}/bin/systemctl --user try-restart vicinae.service || true
  '';

  home.ifEnabled =
    lib.optionalAttrs hostTraits.linuxDesktop {
      programs.vicinae = {
        enable = true;
        inherit package;
        systemd.enable = true;
      };
      # Keep settings.json writable for preferences changed in the app.
      systemd.user.services.vicinae.Service.Environment = [ "VICINAE_OVERRIDES=${settings}" ];
    }
    // lib.optionalAttrs hostTraits.darwinDesktop {
      home.packages = [ package ];
      launchd.agents.vicinae = {
        enable = true;
        config = {
          ProgramArguments = [
            "${package}/bin/vicinae"
            "server"
          ];
          EnvironmentVariables.VICINAE_OVERRIDES = "${settings}";
          RunAtLoad = true;
          KeepAlive = {
            Crashed = true;
            SuccessfulExit = false;
          };
          ProcessType = "Interactive";
        };
      };
      home.activation.vicinaeShortcut = hm.dag.entryBefore [ "setupLaunchAgents" ] ''
        $DRY_RUN_CMD /usr/bin/defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 64 ${
          lib.escapeShellArg (
            lib.generators.toPlist { escape = true; } {
              enabled = false;
              value = {
                type = "standard";
                parameters = [
                  32
                  49
                  1048576
                ];
              };
            }
          )
        }
      '';
    };
}
