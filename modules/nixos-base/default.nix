{
  delib,
  host,
  lib,
  pkgs,
  profile,
  ...
}:
delib.module {
  name = "nixos.base";

  nixos.always = {
    nix.settings.experimental-features = [
      "nix-command"
      "flakes"
    ];
    nix.optimise.automatic = true;
    nix.gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 7d";
    };
    nix.settings.ssl-cert-file = "${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt";

    # Nix's defaults (one job per thread, each using every thread) let a switch
    # compile dozens of C++ units at once; on nvidia-desktop, which also builds
    # for the agent VM, two switches building Vicinae froze the host.
    nix.settings.max-jobs = lib.mkDefault 2;
    nix.settings.cores = lib.mkDefault 4;
    # Builds run in the daemon's cgroup: past this cap the kernel kills the
    # largest build, so a runaway build fails instead of freezing the host,
    # Tailscale included. `continue` keeps the daemon and its other builds.
    # Percentages scale with each host's RAM, from the 8 GiB agent VMs up.
    systemd.services.nix-daemon.serviceConfig = {
      MemoryHigh = "35%";
      MemoryMax = "40%";
      OOMPolicy = "continue";
    };

    # All active Linux hosts have no disk swap configured. zram keeps the
    # desktop and small server responsive under memory pressure without adding
    # persistent swap IO.
    zramSwap = {
      enable = true;
      algorithm = "zstd";
      memoryPercent = 25;
      priority = 100;
    };
    boot.kernel.sysctl = {
      "vm.swappiness" = 100;
      "vm.page-cluster" = 0;
    };

    networking.hostName = host.name;
    time.timeZone = "Asia/Tokyo";

    i18n.defaultLocale = "en_US.UTF-8";
    i18n.extraLocaleSettings = {
      LC_ADDRESS = "ja_JP.UTF-8";
      LC_IDENTIFICATION = "ja_JP.UTF-8";
      LC_MEASUREMENT = "ja_JP.UTF-8";
      LC_MONETARY = "ja_JP.UTF-8";
      LC_NAME = "ja_JP.UTF-8";
      LC_NUMERIC = "ja_JP.UTF-8";
      LC_PAPER = "ja_JP.UTF-8";
      LC_TELEPHONE = "ja_JP.UTF-8";
      LC_TIME = "ja_JP.UTF-8";
    };

    users.users.${profile.username} = {
      isNormalUser = true;
      description = profile.username;
      extraGroups = [ "wheel" ];
      shell = pkgs.fish;
    };

    nixpkgs.config.allowUnfree = true;
    environment.variables.EDITOR = "nvim";
    environment.systemPackages = with pkgs; [
      bubblewrap
      git
      neovim
      nh
    ];
    programs.fish.enable = true;
    programs.fish.useBabelfish = true;
    security.sudo.extraConfig = ''Defaults env_keep += "EDITOR VISUAL"'';
    # Codex probes a conventional FHS path for bubblewrap on Linux.
    systemd.tmpfiles.rules = [
      "L+ /usr/bin/bwrap - - - - ${pkgs.bubblewrap}/bin/bwrap"
    ];

    system.stateVersion = "25.05";
  };
}
