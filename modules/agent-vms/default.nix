{
  delib,
  host,
  profile,
  ...
}:
delib.module {
  name = "agent-vms";
  options = delib.singleEnableOption (host.name == "nvidia-desktop");

  nixos.ifEnabled = {
    networking.nftables.enable = true;
    networking.firewall.trustedInterfaces = [ "incusbr0" ];
    users.users.${profile.username}.extraGroups = [ "incus-admin" ];
    # Incus and MagicDNS both advertise the short names. Rex needs Tailscale SSH.
    programs.ssh.extraConfig = ''
      Host agent-main agent-sub
        HostName %h.tail0d4c05.ts.net
      Host *
    '';
    virtualisation.incus = {
      enable = true;
      preseed = {
        networks = [
          {
            name = "incusbr0";
            type = "bridge";
            config = {
              "ipv4.address" = "auto";
              "ipv4.nat" = "true";
              "ipv4.dhcp" = "true";
              "ipv6.address" = "none";
            };
          }
        ];
        storage_pools = [
          {
            name = "default";
            driver = "btrfs";
            config.size = "200GiB";
          }
        ];
        profiles = [
          {
            name = "agent";
            config = {
              "limits.cpu" = "16-27";
              "limits.memory" = "8GiB";
              "migration.stateful" = "true";
              "snapshots.schedule" = "@daily";
              "snapshots.expiry" = "7d";
            };
            devices = {
              root = {
                type = "disk";
                path = "/";
                pool = "default";
                size = "60GiB";
                "size.state" = "10GiB";
              };
              eth0 = {
                type = "nic";
                name = "eth0";
                network = "incusbr0";
              };
            };
          }
        ];
      };
    };
  };

  home.ifEnabled.programs.fish.shellAliases = {
    agent-main-off = "incus stop --stateful agent-main";
    agent-main-on = "incus start agent-main";
    agent-sub-off = "incus stop --stateful agent-sub";
    agent-sub-on = "incus start agent-sub";
  };
  home.ifEnabled.xdg.configFile."fish/functions/agent-view.fish".source = ./files/agent-view.fish;
}
