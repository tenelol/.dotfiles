{
  delib,
  homeDir,
  hostTraits,
  inputs,
  lib,
  pkgs,
  profile,
  ...
}:
let
  isDesktop = hostTraits.darwinDesktop || hostTraits.linuxDesktop;
  linuxMacConfig = builtins.readFile ./files/linux-mac.kbd;
  kanataPort = 10000;
  # macOS Input Monitoring follows the executable's code identity. Keep using
  # Kanata's official cmd-allowed binary instead of rebuilding it from nixpkgs.
  darwinKanataPackage = pkgs.callPackage ../../packages/kanata-with-cmd.nix { };
  packageBin = "${darwinKanataPackage}/bin/kanata";
  binPath = "/usr/local/bin/kanata";
  managedMarker = "/usr/local/bin/.kanata-managed-by-nix-darwin";
  virtualHidBin = "/Library/Application Support/org.pqrs/Karabiner-DriverKit-VirtualHIDDevice/Applications/Karabiner-VirtualHIDDevice-Daemon.app/Contents/MacOS/Karabiner-VirtualHIDDevice-Daemon";
  checkManagedPath = ''
    kanata_managed=0
    if [ -e ${managedMarker} ]; then
      kanata_managed=1
    elif [ -L ${binPath} ]; then
      case "$(/usr/bin/readlink ${binPath})" in
        ${packageBin}|/run/current-system/sw/bin/kanata|/nix/store/*-kanata-*/bin/kanata)
          kanata_managed=1
          ;;
      esac
    fi
  '';

  daemon = {
    serviceConfig = {
      ProgramArguments = [
        binPath
        "--cfg"
        "/etc/kanata/kanata.kbd"
        "--no-wait"
      ];
      RunAtLoad = true;
      KeepAlive = true;
      StandardOutPath = "/var/log/kanata.log";
      StandardErrorPath = "/var/log/kanata.log";
    };
  };

  disabledPostActivation = ''
    uid="$(id -u ${profile.username})"

    /bin/launchctl bootout system/org.nixos.kanata >/dev/null 2>&1 || true
    /bin/launchctl bootout system/org.nixos.kanata-vhid >/dev/null 2>&1 || true
    /bin/launchctl bootout "gui/$uid/org.nixos.kanata" >/dev/null 2>&1 || true
    /usr/bin/pkill -f '/Applications/Kanata.app/Contents/MacOS/kanata' >/dev/null 2>&1 || true
    /usr/bin/pkill -f '${binPath}' >/dev/null 2>&1 || true
    /bin/rm -rf /Applications/Kanata.app
    ${checkManagedPath}
    if [ "$kanata_managed" = 1 ]; then
      /bin/rm -f ${binPath}
      /bin/rm -f ${managedMarker}
    fi
    /bin/rm -f /Library/PrivilegedHelperTools/local.nix-kanata-root
    /bin/rm -f /Library/LaunchDaemons/org.nixos.kanata.plist
    /bin/rm -f /Library/LaunchDaemons/org.nixos.kanata-vhid.plist
    /bin/rm -f /Library/LaunchAgents/org.nixos.kanata.plist
  '';

  enabledPostActivation = ''
    uid="$(id -u ${profile.username})"

    # Keep Karabiner's remapper from reclaiming the keyboard; retain its HID driver.
    /bin/launchctl disable system/org.pqrs.service.daemon.Karabiner-Core-Service >/dev/null 2>&1 || true
    /bin/launchctl disable "gui/$uid/org.pqrs.service.agent.Karabiner-Core-Service-rev2" >/dev/null 2>&1 || true

    # Keep the Input Monitoring path stable while sourcing the binary from the
    # immutable Nix store.
    ${checkManagedPath}
    if [ -e ${binPath} ] || [ -L ${binPath} ]; then
      if [ "$kanata_managed" = 1 ]; then
        /bin/rm -f ${binPath}
      else
        echo "error: refusing to replace unmanaged ${binPath}" >&2
        exit 1
      fi
    fi
    /usr/bin/install -d -o root -g wheel -m 0755 /usr/local/bin
    kanata_tmp="${binPath}.nix-darwin.$$"
    /usr/bin/install -o root -g wheel -m 0755 ${packageBin} "$kanata_tmp"
    /bin/mv -f "$kanata_tmp" ${binPath}
    /usr/bin/install -o root -g wheel -m 0644 /dev/null ${managedMarker}

    if [ -e /Applications/Kanata.app ] && /usr/bin/grep -q 'local.nix-kanata' /Applications/Kanata.app/Contents/Info.plist 2>/dev/null; then
      /bin/rm -rf /Applications/Kanata.app
    fi

    /bin/rm -f /Library/PrivilegedHelperTools/local.nix-kanata-root

    # Unregister SMAppService jobs before removing their containing app bundles.
    agents='/Library/Application Support/org.pqrs/Karabiner-Elements/Karabiner-Elements Non-Privileged Agents v2.app/Contents/MacOS/Karabiner-Elements Non-Privileged Agents v2'
    if [ -x "$agents" ]; then
      for command in unregister-core-agents unregister-menu-agent unregister-multitouch-extension-agent unregister-notification-window-agent; do
        /bin/launchctl asuser "$uid" /usr/bin/sudo -u ${profile.username} "$agents" "$command"
      done
    fi
    daemons='/Library/Application Support/org.pqrs/Karabiner-Elements/Karabiner-Elements Privileged Daemons v2.app/Contents/MacOS/Karabiner-Elements Privileged Daemons v2'
    if [ -x "$daemons" ]; then
      "$daemons" unregister-core-daemons
    fi

    for label in \
      org.nixos.start_karabiner_daemons \
      org.nixos.setsuid_karabiner_session_monitor; do
      /bin/launchctl bootout "system/$label" >/dev/null 2>&1 || true
    done
    /bin/rm -f \
      /Library/LaunchDaemons/org.nixos.start_karabiner_daemons.plist \
      /Library/LaunchDaemons/org.nixos.setsuid_karabiner_session_monitor.plist

    for label in \
      org.nixos.karabiner-elements \
      org.nixos.kanata \
      org.nixos.activate_karabiner_system_ext \
      org.pqrs.service.agent.Karabiner-Menu \
      org.pqrs.service.agent.Karabiner-Core-Service \
      org.pqrs.service.agent.Karabiner-Core-Service-rev2 \
      org.pqrs.service.agent.Karabiner-NotificationWindow \
      org.pqrs.service.agent.karabiner_console_user_server \
      org.pqrs.service.agent.karabiner_session_monitor; do
      /bin/launchctl bootout "gui/$uid/$label" >/dev/null 2>&1 || true
    done

    for label in \
      org.pqrs.karabiner.karabiner_grabber \
      org.pqrs.karabiner.karabiner_observer \
      org.pqrs.service.daemon.Karabiner-Core-Service \
      org.pqrs.service.daemon.Karabiner-VirtualHIDDevice-Daemon; do
      /bin/launchctl bootout "system/$label" >/dev/null 2>&1 || true
    done

    /usr/bin/pkill -f '/Applications/.Nix-Karabiner/.Karabiner-VirtualHIDDevice-Manager.app' >/dev/null 2>&1 || true
    /usr/bin/pkill -f '/Applications/Karabiner-Elements.app/Contents/MacOS/Karabiner-Elements' >/dev/null 2>&1 || true
    /usr/bin/pkill -f '/Library/Application Support/org.pqrs/Karabiner-Elements/bin/karabiner_' >/dev/null 2>&1 || true
    /usr/bin/pkill -f '/Library/Application Support/org.pqrs/Karabiner-Elements/Karabiner-' >/dev/null 2>&1 || true

    /bin/rm -rf \
      /Applications/Karabiner-Elements.app \
      /Applications/Karabiner-EventViewer.app \
      '/Library/Application Support/org.pqrs/Karabiner-Elements'
    if /usr/sbin/pkgutil --pkg-info org.pqrs.Karabiner-Elements >/dev/null 2>&1; then
      /usr/sbin/pkgutil --forget org.pqrs.Karabiner-Elements
    fi

    /Applications/.Karabiner-VirtualHIDDevice-Manager.app/Contents/MacOS/Karabiner-VirtualHIDDevice-Manager activate
    if ! /bin/launchctl print system/org.nixos.kanata-vhid >/dev/null 2>&1; then
      /bin/launchctl bootstrap system /Library/LaunchDaemons/org.nixos.kanata-vhid.plist
    fi
    /bin/launchctl kickstart -k system/org.nixos.kanata-vhid

    /bin/rm -f "${homeDir}/Library/LaunchAgents/org.nixos.kanata.plist"
    # Clear launchd's stale crash/penalty state before starting Kanata.
    /bin/launchctl bootout system/org.nixos.kanata >/dev/null 2>&1 || true
    kanata_bootstrapped=0
    kanata_attempts=0
    while [ "$kanata_attempts" -lt 5 ]; do
      kanata_attempts=$((kanata_attempts + 1))
      if /bin/launchctl bootstrap system /Library/LaunchDaemons/org.nixos.kanata.plist >/dev/null 2>&1; then
        kanata_bootstrapped=1
        break
      fi
      /bin/sleep 0.2
    done
    if [ "$kanata_bootstrapped" = 1 ]; then
      /bin/launchctl kickstart -k system/org.nixos.kanata >/dev/null 2>&1 || true
    else
      echo "warning: failed to bootstrap org.nixos.kanata" >&2
    fi
  '';
in
delib.scopedModule {
  name = "kanata";
  scope = {
    nixos = hostTraits.linuxDesktop;
    darwin = hostTraits.darwinDesktop;
    # Only Linux runs kanata-switcher; macOS has no app-based layers.
    home = hostTraits.linuxDesktop;
  };

  options = delib.singleEnableOption isDesktop;

  darwin.ifDisabled = {
    system.activationScripts.postActivation.text = lib.mkAfter disabledPostActivation;
  };

  nixos.ifEnabled = {
    services.keyd.enable = lib.mkForce false;

    services.kanata = {
      enable = true;
      keyboards.default = {
        extraDefCfg = ''
          process-unmapped-keys yes
          delegate-to-first-layer yes
        '';
        config = linuxMacConfig;
        # For kanata-switcher. A bare port binds 127.0.0.1, and the module
        # allows only localhost through systemd's IP filter, so the server
        # stays off the Tailscale interface.
        port = kanataPort;
      };
    };
    home-manager.sharedModules = [ inputs.kanata-switcher.homeModules.default ];
    # Like KeepAlive on macOS: kanata exits cleanly on its emergency chord
    # (LCtrl+Space+Esc), which is easy to hit by accident, and the keyboard
    # would stay unmapped until the next boot.
    systemd.services.kanata-default.serviceConfig = {
      Restart = "always";
      RestartSec = 1;
    };
  };

  # Swaps kanata's base layer with the focused app: the terminals get `native`
  # (files/linux-mac.kbd), everything else `base`.
  home.ifEnabled = {
    services.kanata-switcher = {
      enable = true;
      inherit kanataPort;
      settings = [
        { default = "base"; }
        {
          # The quake terminal's app-id, com.mitchellh.ghostty.quake, matches too.
          class = "^(com\\.mitchellh\\.ghostty|rex-community$)";
          layer = "native";
        }
      ];
    };
    # The upstream unit starts with default.target, before niri exports
    # WAYLAND_DISPLAY; follow the graphical session instead.
    systemd.user.services.kanata-switcher = {
      Unit = {
        After = [ "graphical-session.target" ];
        PartOf = [ "graphical-session.target" ];
      };
      Install.WantedBy = lib.mkForce [ "graphical-session.target" ];
    };
  };

  darwin.ifEnabled = {
    environment.systemPackages = [ darwinKanataPackage ];

    environment.etc."kanata/kanata.kbd".source = ./files/kanata.kbd;
    environment.etc."kanata/common.kbd".source = ./files/common.kbd;

    launchd.daemons.kanata = daemon;
    launchd.daemons.kanata-vhid.serviceConfig = {
      ProgramArguments = [ virtualHidBin ];
      KeepAlive = true;
      RunAtLoad = true;
      ProcessType = "Interactive";
    };

    system.activationScripts.postActivation.text = lib.mkAfter enabledPostActivation;
  };
}
