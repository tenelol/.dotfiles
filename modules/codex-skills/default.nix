{
  delib,
  desktopSelection,
  host,
  hostTraits,
  hm,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  skillRoot = ../../.agents/skills;
  # Pi and Phi run only on the MacBook; Linux desktop tools ship their own skills.
  withMacOnlySkills = hostTraits.macbook;
  computerUse = pkgs.callPackage ../../packages/computer-use-linux.nix { };
  herdrDevSkills = "${inputs.herdr}/.agents/skills";
  skills = lib.mapAttrs (name: _: skillRoot + "/${name}") (
    lib.filterAttrs (_: type: type == "directory") (builtins.readDir skillRoot)
  ) // {
    herdr = "${inputs.herdr}/skills/herdr";
    herdr-pre-release-audit = "${herdrDevSkills}/herdr-pre-release-audit";
    herdr-throwaway-repro = "${herdrDevSkills}/herdr-throwaway-repro";
    # Keep Herdr's issue triage distinct from the existing shared triage skill.
    herdr-triage = pkgs.writeTextDir "SKILL.md" (
      builtins.replaceStrings [ "\nname: triage\n" ] [ "\nname: herdr-triage\n" ] (
        builtins.readFile "${herdrDevSkills}/triage/SKILL.md"
      )
    );
  } // lib.optionalAttrs hostTraits.linuxDesktop {
    agent-browser = "${pkgs.agent-browser}/skills/agent-browser";
    zen-agent = ../zen-browser/files/skill;
  } // lib.optionalAttrs desktopSelection.niri {
    computer-use-linux = "${computerUse}/share/computer-use-linux/skill";
  };
  sharedSkillFiles = lib.mapAttrs' (
    name: source:
    lib.nameValuePair ".agents/skills/${name}" {
      # Link each skill atomically so existing agent symlinks cannot redirect
      # recursive Home Manager writes back into the repository source.
      inherit source;
      force = true;
    }
  ) skills;
  extensionSkillTargets = lib.optionalAttrs withMacOnlySkills (
    lib.mapAttrs (_: relative: ".pi/agent/${relative}")
      (builtins.fromJSON (builtins.readFile ../pi-coding-agent/files/skill-catalog.json)).extensions
  );
  # Keep parent-side Claude delegation, Codex model routing, and Pi runtime skills out of Claude Code.
  runtimeSpecificSkills = [
    "ask-claude"
    "council-mode"
    "pi-subagents"
    "subagent-model-router"
  ];
  claudeSkillTargets =
    lib.mapAttrs (name: _: ".agents/skills/${name}") (
      builtins.removeAttrs (skills // extensionSkillTargets) (
        runtimeSpecificSkills ++ [ "ponytail-bundle" ]
      )
    )
    // lib.genAttrs (lib.optionals withMacOnlySkills [
      "ponytail"
      "ponytail-audit"
      "ponytail-debt"
      "ponytail-gain"
      "ponytail-help"
      "ponytail-review"
    ]) (name: ".agents/skills/ponytail-bundle/${name}");
  # App-bundled skills ship and update with their app, so link each agent's
  # skill directory into the installed bundle instead of copying the files.
  # Phi's skill drives Phi over CDP and must match the installed Phi version.
  appBundledSkills = lib.optionalAttrs withMacOnlySkills {
    phi-browser = {
      source = "/Applications/Phi.app/Contents/Resources/phi-browser-skill";
      targets = [
        ".claude/skills"
        ".codex/skills"
        ".gemini/config/skills"
        ".pi/agent/skills"
      ];
    };
  };
  linkExtensionSkills = lib.concatStringsSep "\n" (
    lib.mapAttrsToList (name: target: ''
      $DRY_RUN_CMD ln -sfn "$HOME/${target}" "$HOME/.agents/skills/${name}"
    '') extensionSkillTargets
  );
in
delib.module {
  name = "codex-skills";

  # Coding agents run on the desktops and the agent VMs.
  options = delib.singleEnableOption (hostTraits.desktop || host.agentFeatured);

  home.ifEnabled = {
    home.file = sharedSkillFiles;

    imports = [
      (
        { config, ... }:
        {
          # Antigravity and its CLI read global skills from ~/.gemini/config/skills.
          home.file =
            lib.concatMapAttrs (
              name: target:
              lib.genAttrs' [ ".claude/skills" ".gemini/config/skills" ] (
                dir:
                lib.nameValuePair "${dir}/${name}" {
                  source = config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/${target}";
                  force = true;
                }
              )
            ) claudeSkillTargets
            // lib.concatMapAttrs (
              name: skill:
              lib.listToAttrs (
                map (
                  dir:
                  lib.nameValuePair "${dir}/${name}" {
                    source = config.lib.file.mkOutOfStoreSymlink skill.source;
                    force = true;
                  }
                ) skill.targets
              )
            ) appBundledSkills;
        }
      )
    ];

    home.activation.linkPiExtensionSkills = lib.mkIf withMacOnlySkills (
      hm.dag.entryAfter [ "linkGeneration" ] ''
        $DRY_RUN_CMD mkdir -p "$HOME/.agents/skills"
        ${linkExtensionSkills}
      ''
    );
  };
}
