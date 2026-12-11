{
  delib,
  hostTraits,
  inputs,
  lib,
  pkgs,
  profile,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) system;
  rexPackage = inputs.rex.packages.${system}.rex;
  # Stand-in until the official Linux app ships. Drop this binding, its
  # home.packages entry below and packages/rex-community.nix together.
  rexCommunity = pkgs.callPackage ../../packages/rex-community.nix {
    # libghostty-vt needs Zig 0.17, which the main nixpkgs input predates.
    inherit (inputs.nixpkgs-agent-tools.legacyPackages.${system}) zig_0_17;
  };
in
delib.module {
  name = "rex";

  options = delib.singleEnableOption hostTraits.desktop;

  # On Linux the official flake has the server and the CLI but no app; the Mac
  # app reaches this server over ssh (`rex hosts add`).
  nixos.ifEnabled = {
    home-manager.sharedModules = [ inputs.rex.homeManagerModules.default ];
    # Keep the server and its sessions running without a login, as
    # `rex server install` does on other distributions.
    users.users.${profile.username}.linger = true;
    # Home Manager does not own ~/.ssh/config here, so put the guard that keeps
    # TERM=xterm-rex away from hosts without its terminfo in the system config.
    programs.ssh.extraConfig = lib.mkAfter ''
      Include ${rexPackage}/share/rex/ssh_config.d/50-rex.conf
    '';
  };

  home.ifEnabled =
    {
      # Rex only reads init.lua, so a store link is enough. Its theme and font
      # live in Settings, not here.
      xdg.configFile."rex/init.lua" = {
        force = true;
        source = ./files/init.lua;
      };
    }
    // lib.optionalAttrs hostTraits.darwinDesktop {
      # The app is installed by hand and updates itself, keeping its CLI beside
      # its server; Current follows those updates.
      home.packages = [
        (pkgs.writeShellScriptBin "rex" ''
          exec "$HOME/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex" "$@"
        '')
      ];
    }
    // lib.optionalAttrs hostTraits.linux {
      services.rex.enable = true;
      programs.rex = {
        package = rexPackage;
        sshGuard = false;
      };
    }
    // lib.optionalAttrs hostTraits.linuxDesktop {
      # It reads ~/.config/rex-community, not the init.lua above.
      home.packages = [ rexCommunity ];
    };
}
