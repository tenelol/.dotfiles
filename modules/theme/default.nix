{
  delib,
  hostTraits,
  hm,
  lib,
  pkgs,
  ...
}:
let
  sketchybarEnv =
    sketchybarTheme:
    let
      values = {
        TRANSPARENT = sketchybarTheme.transparent;
        TEXT = sketchybarTheme.text;
        TEXT_STRONG = sketchybarTheme.textStrong;
      };
    in
    lib.concatStringsSep "\n" (
      lib.mapAttrsToList (name: value: "${name}=${lib.escapeShellArg value}") values
    )
    + "\n";

  # Puts the image the `wallpaper` command chose on the desktop: at login, and
  # from that command with a fade.
  linuxApplyWallpaperBin = {
    executable = true;
    text = ''
      #!/usr/bin/env bash
      set -eu

      transition="''${1:-none}"
      wallpaper="$(${pkgs.coreutils}/bin/readlink -f "''${XDG_STATE_HOME:-$HOME/.local/state}/wallpaper" || true)"
      if [ ! -f "$wallpaper" ]; then
        exit 0
      fi

      runtime_dir="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
      if [ ! -d "$runtime_dir" ]; then
        exit 0
      fi

      wayland_display="''${WAYLAND_DISPLAY:-}"
      if [ -n "$wayland_display" ] && [ ! -S "$runtime_dir/$wayland_display" ]; then
        wayland_display=""
      fi

      if [ -z "$wayland_display" ]; then
        for candidate in "$runtime_dir"/wayland-*; do
          if [ -S "$candidate" ]; then
            wayland_display="''${candidate##*/}"
            break
          fi
        done
      fi

      if [ -z "$wayland_display" ]; then
        exit 0
      fi

      export XDG_RUNTIME_DIR="$runtime_dir"
      export WAYLAND_DISPLAY="$wayland_display"

      if ! ${pkgs.procps}/bin/pgrep -x awww-daemon >/dev/null 2>&1; then
        ${pkgs.awww}/bin/awww-daemon >/dev/null 2>&1 &
      fi

      i=0
      while [ "$i" -lt 20 ]; do
        if ${pkgs.awww}/bin/awww query >/dev/null 2>&1; then
          break
        fi
        i=$((i + 1))
        ${pkgs.coreutils}/bin/sleep 0.1
      done

      exec ${pkgs.awww}/bin/awww img "$wallpaper" --transition-type "$transition"
    '';
  };

  wallpaperCommand = pkgs.writeShellApplication {
    name = "wallpaper";
    runtimeInputs = [ pkgs.coreutils ];
    text = builtins.readFile ./files/wallpaper.sh;
  };
in
delib.scopedModule {
  name = "theme";
  scope = hostTraits.desktop;

  options =
    with delib;
    moduleOptions {
      # "wallpaper" (Linux) writes the Ghostty, Neovim and herdr colors from the
      # wallpaper the `wallpaper` command sets; "omniwm" (macOS) hands the Ghostty, Neovim and herdr colors to OmniWM's App
      # Theming, which follows its (wallpaper) palette. The static values below
      # then only seed those apps until OmniWM takes over.
      # See docs/wallpaper-theming.md.
      colors = enumOption [
        "static"
        "wallpaper"
        "omniwm"
      ] "static";
      sketchybar = {
        transparent = strOption "0x00000000";
        text = strOption "0xeef5f7fa";
        textStrong = strOption "0xffffffff";
      };
      # The Glacier palette shared with Neovim.
      ghostty = {
        foreground = strOption "c9d4e3";
        background = strOption "0a0d12";
        readabilityScrim = floatOption 0.42;
        cursor = strOption "8ab4f8";
        selectionForeground = strOption "eef3fa";
        selectionBackground = strOption "1d2a3d";
      };
      jankyborders = {
        activeColor = strOption "gradient(top_left=0xff1e293b,bottom_right=0xffffffff)";
        inactiveColor = strOption "gradient(top_left=0xff334155,bottom_right=0xfff8fafc)";
        backgroundColor = strOption "0x00000000";
      };
    };

  home.always =
    { cfg, ... }:
    (lib.mkMerge [
      {
        xdg.configFile."theme/sketchybar.env".text = sketchybarEnv cfg.sketchybar;
      }

      (lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
        # Read or set the wallpaper from the shell: `desktoppr <image>`.
        home.packages = [ pkgs.desktoppr ];
      })

      (lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
        # Neovim reads the wallpaper palette only where this file is.
        xdg.configFile."theme/follow-wallpaper" = lib.mkIf (cfg.colors == "wallpaper") {
          text = "Neovim takes its colors from ~/.config/theme/omniwm-palette.\n";
        };

        # The wallpapers live in ~/Pictures/Wallpapers, not in this repository.
        home.packages = [ wallpaperCommand ];
        xdg.configFile."fish/completions/wallpaper.fish".text = ''
          complete -c wallpaper -f -a "(path basename ~/Pictures/Wallpapers/*)"
        '';

        home.pointerCursor = {
          enable = true;
          gtk.enable = true;
          x11.enable = true;
          package = pkgs.adwaita-icon-theme;
          name = "Adwaita";
          size = 24;
        };

        home.file.".local/bin/apply-theme-wallpaper" = linuxApplyWallpaperBin;

        home.activation.applyThemeWallpaper = hm.dag.entryAfter [ "linkGeneration" ] ''
          $DRY_RUN_CMD "$HOME/.local/bin/apply-theme-wallpaper" || true
        '';
      })
    ]);
}
