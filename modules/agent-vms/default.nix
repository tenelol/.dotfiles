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
    # Incus and MagicDNS both advertise the short name. Rex needs Tailscale SSH.
    programs.ssh.extraConfig = ''
      Host agent-main
        HostName %h.tail0d4c05.ts.net
      Host *
    '';
    # agent-main builds here (modules/agent-guest). The key only reaches the
    # Nix daemon, as a user it does not trust, so a compromised VM gets
    # sandboxed builds and no shell. Its private half stays in the VM.
    nix.sshServe = {
      enable = true;
      protocol = "ssh-ng";
      write = true;
      keys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIZQoMfLp2FcC75AElVpEGFe90yXo0wjnA+YrVaCFuDF nix-builder@agent-main"
      ];
    };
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
    # Evaluates and builds here and only activates in the VM, whose 8 GiB are
    # tight for evaluating a whole system.
    agent-main-switch = "nh os switch ~/.dotfiles -H agent-main --target-host agent@agent-main --elevation-strategy passwordless";
  };
  home.ifEnabled.xdg.configFile."fish/functions/agent-view.fish".source = ./files/agent-view.fish;
}
