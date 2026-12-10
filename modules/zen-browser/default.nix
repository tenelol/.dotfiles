{
  delib,
  hm,
  hostTraits,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  system = pkgs.stdenv.hostPlatform.system;
  zenPackages = inputs.zen-browser.packages.${system};
  # With GTK_IM_MODULE=fcitx, Slack's web editor in Zen commits each Japanese
  # character twice. Without it, Zen takes the IME through Wayland's
  # text-input protocol instead; other apps keep the fcitx module.
  zen = pkgs.symlinkJoin {
    name = "zen-beta-wayland-im";
    paths = [ zenPackages.default ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/zen-beta --unset GTK_IM_MODULE
    '';
  };
  zenAgentPython = pkgs.python3.withPackages (ps: [ ps.selenium ]);
  zenAgentModule = pkgs.writeTextDir "zen_agent.py" (builtins.readFile ./files/zen_agent.py);
  zenAgent = pkgs.writeShellApplication {
    name = "zen-agent";
    runtimeInputs = [
      zen
      pkgs.geckodriver
      pkgs.gawk
      pkgs.procps
      pkgs.util-linux
    ];
    text =
      builtins.replaceStrings
        [ "@python@" ]
        [ "env PYTHONPATH=${zenAgentModule} ${zenAgentPython}/bin/python3" ]
        (builtins.readFile ./files/zen-agent.sh);
  };
in
delib.module {
  name = "zen-browser";

  options = delib.singleEnableOption hostTraits.desktop;

  home.ifEnabled = {
    home.packages = lib.optionals pkgs.stdenv.hostPlatform.isLinux [
      zen
      zenAgent
    ];

    xdg.mimeApps.defaultApplications = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
      "text/html" = [ "zen-beta.desktop" ];
      "application/xhtml+xml" = [ "zen-beta.desktop" ];
      "x-scheme-handler/http" = [ "zen-beta.desktop" ];
      "x-scheme-handler/https" = [ "zen-beta.desktop" ];
    };

    # Zen keeps the page 8 pixels in from its window, which on niri leaves a
    # gap inside the border. user.js applies at Zen's next start; only this
    # line is added, so the rest of the profile stays Zen's.
    home.activation.zenContentSeparation = lib.mkIf pkgs.stdenv.hostPlatform.isLinux (
      hm.dag.entryAfter [ "writeBoundary" ] ''
        for profile in "$HOME"/.zen/*/; do
          [ -f "$profile/prefs.js" ] || continue
          if ! ${pkgs.gnugrep}/bin/grep -qs 'zen.theme.content-element-separation' "$profile/user.js"; then
            $DRY_RUN_CMD ${pkgs.bash}/bin/bash -c 'echo "user_pref(\"zen.theme.content-element-separation\", 0);" >> "$1/user.js"' _ "$profile"
          fi
        done
      ''
    );
  };
}
