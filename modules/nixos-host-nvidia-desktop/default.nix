{
  delib,
  host,
  lib,
  pkgs,
  profile,
  ...
}:
delib.module {
  name = "nixos.host.nvidia-desktop";

  options = delib.singleEnableOption (host.name == "nvidia-desktop");

  nixos.ifEnabled = {
    boot.kernelPackages = pkgs.linuxPackages_latest;

    boot.kernelModules = [ "tcp_bbr" ];
    boot.kernel.sysctl = {
      "net.core.default_qdisc" = "fq";
      "net.ipv4.tcp_congestion_control" = "bbr";
      "vm.swappiness" = lib.mkForce 180;
      "vm.watermark_boost_factor" = 0;
      "vm.watermark_scale_factor" = 125;
    };
    fileSystems."/".options = [ "noatime" ];
    zramSwap.memoryPercent = lib.mkForce 50;

    # Apps launched by vicinae.service share its cgroup under KillMode=process.
    # Target individual processes to spare sibling apps and VMs under pressure.
    systemd.oomd.enable = false;
    services.earlyoom = {
      enable = true;
      freeMemThreshold = 5;
      freeSwapThreshold = 10;
      extraArgs = [
        # earlyoom matches 15-byte /proc/<pid>/comm names, including Nix wrapper dot prefixes.
        "--avoid"
        "^\\.?(niri|sshd|tailscaled|systemd|qemu-system-x8|incusd|vicinae|sunshine)"
      ];
    };

    # Sunshine uses the NVIDIA driver for CUDA, and Steam uses it for rendering.
    services.xserver.videoDrivers = [ "nvidia" ];
    hardware.nvidia.open = true;
    hardware.nvidia.modesetting.enable = true;

    # intel_pstate's energy preference follows the profile: balanced by
    # default, `powerprofilesctl set power-saver` when nothing heavy runs.
    services.power-profiles-daemon.enable = true;

    users.users.${profile.username} = {
      openssh.authorizedKeys.keys = [ profile.sshPublicKey ];
    };

    services.openssh = {
      enable = true;
      openFirewall = false;
      settings = {
        PasswordAuthentication = false;
        PermitRootLogin = "no";
      };
    };
    # Moonlight on the Mac streams this desktop over Tailscale. Sunshine reads
    # the screen through KMS and sends input through uinput, so it needs
    # nothing from niri, which has no remote-desktop portal.
    services.sunshine = {
      enable = true;
      capSysAdmin = true;
      # Without CUDA, Sunshine cannot load libcuda and encodes on the CPU.
      package = pkgs.sunshine.override { cudaSupport = true; };
      # The web UI only trusts localhost; the Mac opens it by Tailscale name.
      settings.csrf_allowed_origins = "https://nvidia-desktop:47990";
      # Stream the 4K main screen. Sunshine matches only connector names, which
      # can change between boots; an unknown name falls back to the first screen.
      settings.output_name = "DP-2";
      # Sunshine's default list also offers "Low Res Desktop", which resizes
      # the screen with xrandr and so always fails under niri.
      applications.apps = [
        {
          name = "Desktop";
          image-path = "desktop.png";
        }
        {
          name = "Steam Big Picture";
          image-path = "steam.png";
          detached = [ "setsid steam steam://open/bigpicture" ];
          prep-cmd = [
            {
              do = "";
              undo = "setsid steam steam://close/bigpicture";
            }
          ];
        }
      ];
    };
    # Moonlight reaches the host by its Tailscale name, so Sunshine's mDNS
    # announcement, which would also open UDP 5353 on the LAN, is not needed.
    services.avahi.enable = false;

    # SSH from the LAN is the way back in when Tailscale is down: the Mac
    # reaches it through pve (`ssh nvidia-desktop-lan`), which stays on the
    # tailnet. Keys only, and the router keeps it off the internet.
    networking.firewall.interfaces.enp3s0.allowedTCPPorts = [ 22 ];

    # Sunshine's ports for its default base port, 47989, as its openFirewall
    # option would open them on every interface.
    networking.firewall.interfaces.tailscale0 = {
      allowedTCPPorts = [
        22
        47984
        47989
        47990
        48010
      ];
      allowedUDPPorts = [
        47998
        47999
        48000
        48002
        48010
      ];
    };

    nix.daemonCPUSchedPolicy = "idle";
    nix.daemonIOSchedClass = "idle";
    # Sunshine uses CUDA dependencies that cache.nixos.org does not distribute.
    nix.settings = {
      substituters = [ "https://cache.nixos-cuda.org" ];
      trusted-public-keys = [ "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M=" ];
      # Twice the NixOS default per build; nixos-base caps the daemon's memory.
      cores = 8;
    };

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
  };
}
