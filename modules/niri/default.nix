{
  delib,
  desktopSelection,
  hm,
  host,
  lib,
  pkgs,
  ...
}:
let
  baseConfig = builtins.readFile ./files/config.kdl;
  hostOverlay =
    if host.name == "nvidia-desktop" then builtins.readFile ./files/nvidia-desktop.kdl else "";
in
delib.module {
  name = "niri";

  options = delib.moduleOptions {
    enable = delib.readOnly (delib.boolOption desktopSelection.niri);
  };

  home.ifEnabled = {
    home.activation.cleanupLegacyNiriDir = hm.dag.entryBefore [ "checkLinkTargets" ] ''
      legacy_niri="$HOME/.config/niri"

      if [ -L "$legacy_niri" ]; then
        target="$(${pkgs.coreutils}/bin/readlink "$legacy_niri")"

        case "$target" in
          /nix/store/*-home-manager-files/.config/niri)
            $DRY_RUN_CMD ${pkgs.coreutils}/bin/rm "$legacy_niri"
            ;;
        esac
      fi
    '';

    xdg.configFile."niri/config.kdl".text =
      baseConfig + lib.optionalString (hostOverlay != "") "\n" + hostOverlay;

    home.packages = [
      (pkgs.writeShellApplication {
        name = "niri-quake-terminal";
        runtimeInputs = [ pkgs.jq ];
        text = builtins.readFile ./files/niri-quake-terminal.sh;
      })
      (pkgs.writeShellApplication {
        name = "niri-workspace-cycle";
        runtimeInputs = [ pkgs.jq ];
        text = builtins.readFile ./files/niri-workspace-cycle.sh;
      })
    ];

    # Turn the monitors off after 10 idle minutes. No suspend: the desktop
    # stays reachable over Tailscale and keeps serving Ollama.
    services.swayidle = {
      enable = true;
      timeouts = [
        {
          timeout = 600;
          command = "${pkgs.niri}/bin/niri msg action power-off-monitors";
        }
      ];
    };

    home.file.".local/bin/niri-screenshot" = {
      source = ./files/niri-screenshot;
      executable = true;
    };
  };
}
