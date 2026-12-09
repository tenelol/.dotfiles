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
  # niri spawns commands without the user's PATH; config.kdl writes @path@
  # before each one that needs it.
  userPath = "PATH=$HOME/.local/bin:$HOME/.nix-profile/bin:/etc/profiles/per-user/$USER/bin:/run/current-system/sw/bin:$PATH";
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
      builtins.replaceStrings [ "@path@" ] [ userPath ] baseConfig
      + lib.optionalString (hostOverlay != "") "\n"
      + hostOverlay;

    home.packages =
      map
        (
          name:
          pkgs.writeShellApplication {
            inherit name;
            runtimeInputs = [ pkgs.jq ];
            text = builtins.readFile ./files/${name}.sh;
          }
        )
        [
          "niri-quake-autohide"
          "niri-quake-terminal"
          "niri-workspace-cycle"
        ];

    # Power off the monitors after 10 idle minutes. Keeping the host awake
    # keeps Sunshine and the agent VMs available over Tailscale.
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
