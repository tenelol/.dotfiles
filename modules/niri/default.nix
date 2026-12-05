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
    ];

    home.file.".local/bin/niri-screenshot" = {
      source = ./files/niri-screenshot;
      executable = true;
    };
  };
}
