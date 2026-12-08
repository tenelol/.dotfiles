{
  delib,
  host,
  hostTraits,
  lib,
  pkgs,
  ...
}:
let
  sharedRules = builtins.readFile ./files/shared/global-rules.md;
  # The test only reads the init script. Keep the rest of the repository,
  # including the agent rule files, out of the check's inputs so unrelated
  # commits do not re-run it.
  testRepository = lib.fileset.toSource {
    root = ../..;
    fileset = ./files/dev-context-init.py;
  };
  devContextInitCheck =
    pkgs.runCommand "dev-context-init-check"
      {
        nativeBuildInputs = [
          pkgs.git
          pkgs.python3
        ];
      }
      ''
        DOTFILES_REPOSITORY=${testRepository} PYTHONDONTWRITEBYTECODE=1 python3 \
          ${./tests}/test_dev_context_init.py -v
        touch "$out"
      '';
  devContextInit = pkgs.writeShellApplication {
    name = "dev-context-init";
    runtimeInputs = [
      pkgs.gh
      pkgs.git
      pkgs.python3
    ];
    # Referencing the check output makes building the command run the test.
    text = ''
      # tested by ${devContextInitCheck}
      exec python3 ${./files/dev-context-init.py} "$@"
    '';
  };
in
delib.module {
  name = "vault-context";

  # Coding agents run on the desktops and the agent VMs.
  options = delib.singleEnableOption (hostTraits.desktop || host.agentFeatured);

  home.ifEnabled = {
    # dev-context's pre-push hook scans every push with gitleaks.
    home.packages = [ pkgs.gitleaks ];

    home.file = {
      # Each agent gets the shared rules plus only its own runtime-specific section.
      ".codex/AGENTS.md" = {
        text = sharedRules + builtins.readFile ./files/codex/AGENTS.md;
        force = true;
      };
      ".claude/CLAUDE.md" = {
        text = sharedRules + builtins.readFile ./files/claude/CLAUDE.md;
        force = true;
      };
      # Antigravity and its CLI share this global customization root.
      ".gemini/config/AGENTS.md" = {
        text = sharedRules + builtins.readFile ./files/antigravity/AGENTS.md;
        force = true;
      };
      ".codex/dev-context-protocol.md" = {
        source = ./files/codex/dev-context-protocol.md;
        force = true;
      };
      ".local/bin/dev-context-init" = {
        source = "${devContextInit}/bin/dev-context-init";
        executable = true;
      };
    };
  };
}
