{
  delib,
  hm,
  homeDir,
  hostTraits,
  pkgs,
  ...
}:
let
  # Glacier, until the wallpaper theme script (modules/ghostty) writes the
  # wallpaper's colors over it.
  seedColors = pkgs.writeText "waybar-colors.css" ''
    @define-color accent #8ab4f8;
    @define-color accent_fg #0a0d12;
    @define-color fg #c9d4e3;
    @define-color fg_secondary #9aa5b4;
    @define-color error #f28b82;
    @define-color shadow alpha(black, 0.6);
    @define-color tint alpha(black, 0.15);
  '';
  # The song title drifts smoothly only from a CFFI module (files/now-playing.c).
  nowPlaying = pkgs.stdenv.mkDerivation {
    name = "waybar-now-playing";
    src = ./files/now-playing.c;
    dontUnpack = true;
    nativeBuildInputs = [ pkgs.pkg-config ];
    buildInputs = [ pkgs.gtk3 ];
    buildPhase = ''
      $CC -shared -fPIC -O2 -Wall -o now-playing.so $src \
        -DPLAYERCTL='"${pkgs.playerctl}/bin/playerctl"' \
        $(pkg-config --cflags --libs gtk+-3.0) -lm
    '';
    installPhase = "install -Dm755 now-playing.so $out/lib/waybar-now-playing.so";
  };
in
delib.module {
  name = "waybar";

  options = delib.singleEnableOption hostTraits.linuxDesktop;

  home.ifEnabled = {
    home.activation.cleanupLegacyWaybarDir = hm.dag.entryBefore [ "checkLinkTargets" ] ''
      legacy_waybar="$HOME/.config/waybar"

      if [ -L "$legacy_waybar" ]; then
        target="$(${pkgs.coreutils}/bin/readlink "$legacy_waybar")"

        case "$target" in
          /nix/store/*-home-manager-files/.config/waybar)
            $DRY_RUN_CMD ${pkgs.coreutils}/bin/rm "$legacy_waybar"
            ;;
        esac
      fi
    '';

    xdg.configFile."waybar/config".text =
      builtins.replaceStrings [ "@nowPlaying@" ] [ "${nowPlaying}/lib/waybar-now-playing.so" ]
        (builtins.readFile ./files/config);

    home.packages = [
      # The now playing module's click toggles playback.
      pkgs.playerctl
    ];
    # An absolute import: a relative one would resolve inside the Nix store.
    xdg.configFile."waybar/style.css".text =
      "@import url(\"file://${homeDir}/.config/waybar/colors.css\");\n\n"
      + builtins.readFile ./files/style.css;

    home.activation.seedWaybarColors = hm.dag.entryAfter [ "linkGeneration" ] ''
      if [ ! -e "$HOME/.config/waybar/colors.css" ]; then
        $DRY_RUN_CMD ${pkgs.coreutils}/bin/install -D -m 0644 ${seedColors} "$HOME/.config/waybar/colors.css"
      fi
    '';
  };
}
