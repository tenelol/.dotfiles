{
  delib,
  host,
  lib,
  ...
}:
let
  # niri's make/model/serial names, as in files/nvidia-desktop.kdl of the niri module.
  left = "'PNP(JPN) JAPANNEXT MNT 0x00000001'";
  right = "'I-O Data Device Inc LCD-GC243HXD 0x00000CA6'";
  niriOutputs =
    actions:
    lib.concatMapStringsSep "; " (action: "niri msg output ${action}") (
      [
        "${left} on"
        "${right} on"
      ]
      ++ actions
    );
in
delib.module {
  name = "home.host.nvidia-desktop";

  options = delib.singleEnableOption (host.name == "nvidia-desktop");

  home.ifEnabled = {
    programs.fish.functions.codex = ''
      command codex -a never -s danger-full-access $argv
    '';

    programs.fish.shellAbbrs = {
      niri-mirror = niriOutputs [
        "${left} mode 1920x1080@59.934"
        "${right} mode 1920x1080@59.934"
        "${left} scale 1.0"
        "${right} scale 1.0"
        "${left} position set 0 0"
        "${right} position set 0 0"
      ];
      niri-extend = niriOutputs [
        "${left} mode 3840x2160@75.000"
        "${right} mode 1920x1080@164.995"
        "${left} scale 1.5"
        "${right} scale 1.0"
        "${left} position set 0 0"
        "${right} position set 2560 540"
      ];
    };

    home.sessionVariables = {
      NVIM_DISCORD_PRESENCE = "1";
    };
  };
}
