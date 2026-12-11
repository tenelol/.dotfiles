{
  delib,
  host,
  inputs,
  profile,
  pkgs,
  lib,
  ...
}:
let
  agentToolPkgs = import inputs.nixpkgs-agent-tools {
    system = pkgs.stdenv.hostPlatform.system;
    config.allowUnfree = true;
  };
  computerUse = pkgs.callPackage ../../packages/computer-use-linux.nix { };
  displayEnv = {
    DISPLAY = ":99";
    XDG_SESSION_TYPE = "x11";
    XDG_CURRENT_DESKTOP = "XFCE";
  };
  mcpArgs = [
    "-y"
    "chrome-devtools-mcp@latest"
    "--browser-url=http://127.0.0.1:9222"
  ];
  desktopPackages = with pkgs; [
    hicolor-icon-theme
    adwaita-icon-theme
    xfce4-session
    xfwm4
    xfce4-panel
    xfdesktop
    xfce4-settings
    xfconf
    xfce4-terminal
    thunar
    dbus
    glib
    at-spi2-core
    xdpyinfo
    xprop
    xdotool
    wmctrl
    scrot
    imagemagick
    xrandr
    xrdb
    xset
    xauth
  ];
  service = {
    wantedBy = [ "default.target" ];
    unitConfig.ConditionUser = profile.username;
    environment = displayEnv;
    path = desktopPackages;
    serviceConfig.Restart = "on-failure";
  };
in
delib.module {
  name = "agent-guest";
  options = delib.singleEnableOption host.agentFeatured;
  myconfig.ifEnabled = {
    rex.enable = true;
    nvim.enable = true;
  };
  nixos.ifEnabled = {
    nix.settings.trusted-users = [ profile.username ];
    # Build on nvidia-desktop, the Incus host and so the VM's gateway. No local
    # jobs: without the host's key or sshServe entry (modules/agent-vms), pass
    # `--max-jobs 2 --builders ""` to build here. A new VM needs its own key,
    # as root: ssh-keygen -t ed25519 -N "" -f /var/lib/nix-host-builder/id_ed25519
    nix.distributedBuilds = true;
    nix.settings.max-jobs = 0;
    nix.settings.builders-use-substitutes = true;
    nix.buildMachines = [
      {
        hostName = "_gateway";
        protocol = "ssh-ng";
        sshUser = "nix-ssh";
        sshKey = "/var/lib/nix-host-builder/id_ed25519";
        publicHostKey = "c3NoLWVkMjU1MTkgQUFBQUMzTnphQzFsWkRJMU5URTVBQUFBSUZlR2FaNTF1OGJTMEVPUjlIK0N5c1NvMWk4cGlJcUVybmh5VTRWZkt5dTggcm9vdEBudmlkaWEtZGVza3RvcAo=";
        system = "x86_64-linux";
        maxJobs = 2;
        supportedFeatures = [
          "benchmark"
          "big-parallel"
          "kvm"
          "nixos-test"
        ];
      }
    ];
    system.stateVersion = lib.mkForce "26.11";
    networking.useNetworkd = true;
    services.resolved.enable = true;
    programs.nix-ld.enable = true;
    virtualisation.podman.enable = true;
    security.sudo.extraRules = [
      {
        users = [ profile.username ];
        commands = [
          {
            command = "ALL";
            options = [ "NOPASSWD" ];
          }
        ];
      }
    ];
    users.users.root.initialHashedPassword = "!";
    services.openssh.enable = false;
    services.tailscale.extraSetFlags = [ "--ssh=true" ];
    services.dbus.packages = [
      pkgs.at-spi2-core
      pkgs.xfconf
    ];
    programs.dconf.enable = true;
    # Leave the per-user config writable for Codex login and plugin management.
    environment.etc."codex/config.toml".source = (pkgs.formats.toml { }).generate "codex-config.toml" {
      mcp_servers.chrome-devtools = {
        command = "npx";
        args = mcpArgs;
      };
    };
    fonts.packages = [ pkgs.noto-fonts-cjk-sans ];
    environment.pathsToLink = [
      "/share/icons"
      "/share/xfce4"
    ];
    environment.variables = displayEnv;
    environment.systemPackages =
      desktopPackages
      ++ (with pkgs; [
        google-chrome
        computerUse
        nodejs
        gh
        jq
        ripgrep
        eza
        gomi
        clang
        distrobox
        _1password-cli
      ]);
    systemd.user.services = {
      agent-display = service // {
        description = "Virtual X display for the agent";
        serviceConfig = service.serviceConfig // {
          ExecStart = "${pkgs.xorg-server}/bin/Xvfb :99 -screen 0 1920x1080x24 -nolisten tcp";
          ExecStartPost = pkgs.writeShellScript "wait-for-agent-display" ''
            until xdpyinfo >/dev/null 2>&1; do sleep 0.2; done
          '';
        };
      };
      agent-desktop = service // {
        description = "XFCE session on the virtual display";
        requires = [ "agent-display.service" ];
        after = [ "agent-display.service" ];
        serviceConfig = service.serviceConfig // {
          ExecStartPre = [
            "${pkgs.dbus}/bin/dbus-update-activation-environment --systemd DISPLAY XDG_SESSION_TYPE XDG_CURRENT_DESKTOP"
            "${computerUse}/bin/computer-use-linux setup"
          ];
          ExecStart = "${pkgs.xfce4-session}/bin/xfce4-session";
        };
      };
      agent-chrome = service // {
        description = "Chrome with local DevTools endpoint";
        requires = [ "agent-desktop.service" ];
        after = [ "agent-desktop.service" ];
        serviceConfig = {
          Restart = "always";
          RestartSec = 3;
          # DevTools opens new tabs in the profile Chrome starts with, which is otherwise the last used
          # one (e.g. iniad), so pin Default.
          ExecStart = "${pkgs.google-chrome}/bin/google-chrome-stable --user-data-dir=%h/.config/agent-chrome --profile-directory=Default --remote-debugging-address=127.0.0.1 --remote-debugging-port=9222 --force-renderer-accessibility --no-first-run --no-default-browser-check";
        };
      };
    };
  };
  home.ifEnabled = {
    # Rex on iOS invokes this path directly over SSH.
    home.file.".local/bin/rex".source = "${inputs.rex.packages.${pkgs.stdenv.hostPlatform.system}.rex}/bin/rex";
    xdg.configFile."distrobox/distrobox.conf".text = ''
      container_image_default="docker.io/library/debian:13"
    '';
    # The VMs have no SSH key for GitHub; push over HTTPS with gh's login.
    programs.git.settings.credential."https://github.com".helper = "!${lib.getExe pkgs.gh} auth git-credential";
    # Without a Secret Service, keep the imoocs session in an unencrypted file readable only by the agent.
    home.packages = [
      (import ../../packages/imoocs.nix {
        inherit pkgs lib;
        keyringBackend = "keyrings.alt.file.PlaintextKeyring";
      })
    ];
    programs.codex = {
      enable = true;
      package = agentToolPkgs.codex;
    };
    programs.claude-code = {
      enable = true;
      package = agentToolPkgs.claude-code;
      mcpServers.chrome-devtools = {
        command = "npx";
        args = mcpArgs;
      };
    };
  };
}
