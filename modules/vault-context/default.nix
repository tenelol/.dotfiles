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
    fileset = ./files/project-context-init.py;
  };
  projectContextInitCheck =
    pkgs.runCommand "project-context-init-check"
      {
        nativeBuildInputs = [
          pkgs.git
          pkgs.python3
        ];
      }
      ''
        DOTFILES_REPOSITORY=${testRepository} PYTHONDONTWRITEBYTECODE=1 python3 \
          ${./tests}/test_project_context_init.py -v
        touch "$out"
      '';
  projectContextInit = pkgs.writeShellApplication {
    name = "project-context-init";
    runtimeInputs = [
      pkgs.git
      pkgs.gitleaks
      pkgs.python3
    ];
    # Referencing the check output makes building the command run the test.
    text = ''
      # tested by ${projectContextInitCheck}
      exec python3 ${./files/project-context-init.py} "$@"
    '';
  };
in
delib.module {
  name = "vault-context";

  # Coding agents run on the desktops and the agent VMs.
  options = delib.singleEnableOption (hostTraits.desktop || host.agentFeatured);

  home.ifEnabled = {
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
      ".codex/project-context-protocol.md" = {
        source = ./files/codex/project-context-protocol.md;
        force = true;
      };
      ".local/bin/project-context-init" = {
        source = "${projectContextInit}/bin/project-context-init";
        executable = true;
      };
    };
  };
}
