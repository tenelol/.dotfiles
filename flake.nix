{
  description = "my NixOS (multi-host)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    # Keep Vicinae 0.29.0 until the launcher patches are ported to 0.31.
    nixpkgs-vicinae.url = "github:NixOS/nixpkgs/4975466d324710c576dc11ad614684e6bd8cad8e";
    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    nixvim.url = "github:nix-community/nixvim";
    nixvim.inputs.nixpkgs.follows = "nixpkgs";

    nix-darwin.url = "github:nix-darwin/nix-darwin";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";

    brew-nix.url = "github:BatteredBunny/brew-nix";
    brew-nix.inputs.nixpkgs.follows = "nixpkgs";
    brew-nix.inputs.nix-darwin.follows = "nix-darwin";
    brew-nix.inputs.brew-api.follows = "brew-api";
    brew-api.url = "github:BatteredBunny/brew-api";
    brew-api.flake = false;

    nixos-wsl.url = "github:nix-community/NixOS-WSL";
    nixos-wsl.inputs.nixpkgs.follows = "nixpkgs";

    denix.url = "github:yunfachi/denix";
    denix.inputs.nixpkgs.follows = "nixpkgs";
    denix.inputs.home-manager.follows = "home-manager";
    denix.inputs.nix-darwin.follows = "nix-darwin";

    spicetify-nix.url = "github:Gerg-L/spicetify-nix";
    spicetify-nix.inputs.nixpkgs.follows = "nixpkgs";

    zen-browser.url = "github:0xc000022070/zen-browser-flake";
    zen-browser.inputs.nixpkgs.follows = "nixpkgs";

    nix-hazkey.url = "github:aster-void/nix-hazkey";
    nix-hazkey.inputs.nixpkgs.follows = "nixpkgs";

    herdr.url = "github:herdrdev/herdr/v0.9.5";
    herdr.flake = false;
    herdr-bin.url = "github:herdrdev/herdr-nix";
    herdr-bin.inputs.nixpkgs.follows = "nixpkgs";

    # Agent skills from upstream repositories, read as plain sources.
    # packages/agent-skills.nix names the skills used from each one.
    mattpocock-skills.url = "github:mattpocock/skills";
    mattpocock-skills.flake = false;
    shinkoku.url = "github:kazukinagata/shinkoku";
    shinkoku.flake = false;
    vercel-skills.url = "github:vercel-labs/skills";
    vercel-skills.flake = false;
    anthropic-skills.url = "github:anthropics/skills";
    anthropic-skills.flake = false;
    anything-frontend-art-direction.url = "github:RNA4219/anything-frontend-art-direction";
    anything-frontend-art-direction.flake = false;
    security-audit-skill.url = "github:cloudflare/security-audit-skill";
    security-audit-skill.flake = false;
    yomiyasu.url = "github:nanaism/yomiyasu";
    yomiyasu.flake = false;

    kanata-switcher.url = "github:7mind/kanata-switcher";
    kanata-switcher.inputs.nixpkgs.follows = "nixpkgs";

    # The lock records the release URL; `nix flake update rex` moves it on.
    rex.url = "https://pkgs.superlogical.com/rex/nix/stable.tar.gz";
    rex.inputs.nixpkgs.follows = "nixpkgs";

    # Separate nixpkgs channel for agent-guest coding CLIs (claude-code, codex)
    # so they can track OSC 7501 support without bumping the main nixpkgs input.
    # modules/rex also takes Zig 0.17 from it.
    nixpkgs-agent-tools.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs =
    { denix, nixpkgs, ... }@inputs:
    let
      inherit (nixpkgs) lib;
      hostDirectories = lib.filterAttrs (_: type: type == "directory") (builtins.readDir ./hosts);
      hardwareConfigurationExcludes = lib.concatLists (
        lib.mapAttrsToList (
          name: _:
          let
            hardwareConfiguration = ./hosts + "/${name}/hardware-configuration.nix";
          in
          lib.optional (builtins.pathExists hardwareConfiguration) hardwareConfiguration
        ) hostDirectories
      );
      linuxServerHostPaths = [ ./hosts/wsl ];
      linuxDesktopHostPaths = [ ./hosts/nvidia-desktop ];
      darwinHostPaths = [ ./hosts/macbook ];
      profile = {
        username = "tener";
        gitName = "tenelol";
        gitEmail = "tenelol@tenelol.dev";
        sshPublicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFFkbcnmTY5/V7n2pf6Huiqdn8DPaR8qs0tHajYXQaIs";
      };
      mkConfigurations =
        {
          moduleSystem,
          hostPaths,
          ricePaths ? [ ],
          userProfile ? profile,
        }:
        denix.lib.configurations {
          inherit moduleSystem;
          homeManagerUser = userProfile.username;

          paths = hostPaths ++ [ ./modules ] ++ ricePaths;
          # Keep generated hardware configs out of denix auto-discovery without
          # needing to update this list every time a new NixOS host is added.
          exclude = hardwareConfigurationExcludes;

          extensions = with denix.lib.extensions; [
            args
            (denix.lib.callExtension ./extensions/module-scope)
            (base.withConfig {
              args.enable = true;
              hosts.features.features = [
                "fullDesktop"
                "agent"
              ];
              rices.enable = ricePaths != [ ];
            })
          ];

          specialArgs = {
            inherit inputs;
            profile = userProfile;
          };
        };

      mkEvalChecks =
        configurations:
        lib.mapAttrs (
          name: configuration:
          configuration.pkgs.writeText "eval-${name}" (
            builtins.unsafeDiscardStringContext configuration.config.system.build.toplevel.drvPath + "\n"
          )
        ) configurations;

      mkLinuxBuildChecks =
        configurations:
        lib.mapAttrs' (
          name: configuration: lib.nameValuePair "build-${name}" configuration.config.system.build.toplevel
        ) configurations;

      # Keep rice expansion scoped to desktop hosts; server configurations do
      # not import a rice module or expose meaningless rice variants.
      nixosServerConfigurations = mkConfigurations {
        moduleSystem = "nixos";
        hostPaths = linuxServerHostPaths;
      };
      nixosDesktopConfigurations = mkConfigurations {
        moduleSystem = "nixos";
        hostPaths = linuxDesktopHostPaths;
        ricePaths = [ ./rices/linux ];
      };
      agentConfigurations = mkConfigurations {
        moduleSystem = "nixos";
        hostPaths = [ ./hosts/agent-main ];
        userProfile = profile // {
          username = "agent";
        };
      };
      nixosConfigurations =
        nixosServerConfigurations // nixosDesktopConfigurations // agentConfigurations;
      darwinConfigurations = mkConfigurations {
        moduleSystem = "darwin";
        hostPaths = darwinHostPaths;
        ricePaths = [ ./rices/darwin ];
      };
      linuxCheckTargets = [
        "nvidia-desktop"
        "wsl"
      ];
      darwinCheckTargets = [
        "macbook-rift"
        "macbook-aerospace"
        "macbook-omniwm"
        "macbook-mac"
      ];
      # Evaluate the default host configurations in CI. Rice variants remain
      # available as explicit switch targets without multiplying build checks.
      linuxCheckConfigurations = lib.getAttrs linuxCheckTargets nixosConfigurations;
    in
    {
      inherit nixosConfigurations darwinConfigurations;

      # Keyed by system directly, so `nix fmt` and a single system's checks do
      # not evaluate the other hosts.
      checks = {
        x86_64-linux = mkEvalChecks linuxCheckConfigurations // mkLinuxBuildChecks linuxCheckConfigurations;
        aarch64-darwin = mkEvalChecks (lib.getAttrs darwinCheckTargets darwinConfigurations);
      };

      formatter = lib.genAttrs [
        "x86_64-linux"
        "aarch64-darwin"
      ] (system: nixpkgs.legacyPackages.${system}.nixfmt-tree);
    };
}
