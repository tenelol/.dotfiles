{
  delib,
  hostTraits,
  inputs,
  lib,
  pkgs,
  ...
}:
delib.module {
  name = "pi-coding-agent";

  options = delib.singleEnableOption hostTraits.macbook;

  home.ifEnabled = {
    # Evaluate Home Manager's file helpers in its own module scope.
    imports = [
      (
        { config, ... }:
        let
          sourceRoot = "${config.home.homeDirectory}/.dotfiles/modules/pi-coding-agent/files";
          editableSource = relative: {
            source = config.lib.file.mkOutOfStoreSymlink "${sourceRoot}/${relative}";
            force = true;
          };
          extensions = import ../../packages/pi-extensions.nix { inherit pkgs lib; };
          extensionFiles = lib.mapAttrs' (
            name: source:
            lib.nameValuePair ".pi/agent/extensions/${name}" { inherit source; force = true; }
          ) extensions;
          prompts = builtins.fromJSON (builtins.readFile ./files/prompt-catalog.json);
          promptFiles = lib.genAttrs' prompts (name:
            lib.nameValuePair ".pi/agent/prompts/${name}" {
              source = "${extensions.pi-subagents}/prompts/${name}";
              force = true;
            }
          );
          skillCatalog = builtins.fromJSON (builtins.readFile ./files/skill-catalog.json);
          agentSkills = (import ../../packages/agent-skills.nix { inherit inputs lib; }).all;
          sharedSkillFiles = lib.genAttrs' skillCatalog.shared (name:
            lib.nameValuePair ".pi/agent/skills/${name}" {
              source = agentSkills.${name};
            }
          );
          piSkills = lib.filterAttrs (_: type: type == "directory") (builtins.readDir ./files/skills);
          piSkillFiles = lib.mapAttrs' (
            name: _: lib.nameValuePair ".pi/agent/skills/${name}" {
              source = ./files/skills + "/${name}";
            }
          ) piSkills;
          extensionSkillFiles = lib.mapAttrs' (
            name: relative: lib.nameValuePair ".pi/agent/skills/${name}" {
              source = config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/.pi/agent/${relative}";
            }
          ) skillCatalog.extensions;
        in
        {
          home.file = extensionFiles // promptFiles // sharedSkillFiles // piSkillFiles // extensionSkillFiles // {
            ".dotfiles/.pi/settings.json" = {
              source = ./files/dotfiles-project-settings.json;
              force = true;
            };
            ".pi/agent/pi-tool-display.json" = editableSource "pi-tool-display.json";
            ".pi/agent/settings.json" = {
              text = builtins.toJSON (
                (builtins.fromJSON (builtins.readFile ./files/settings.json))
                // { lastChangelogVersion = pkgs.pi-coding-agent.version; }
              );
              force = true;
            };
            ".pi/agent/keybindings.json".source = ./files/keybindings.json;
            ".pi/agent/zentui.json".source = ./files/zentui.json;
            ".pi/agent/models.json".source = ./files/models.json;
            ".pi/agent/extensions/playwright-cli" = editableSource "tools/playwright-cli";
            ".pi/agent/extensions/computer-use" = editableSource "tools/computer-use";
            ".pi/agent/agents/browser.md".source = ./files/agents/browser.md;
            ".pi/agent/extensions/dashboard-header" = editableSource "hooks/dashboard";
            ".pi/agent/extensions/notify.ts" = editableSource "hooks/notify.ts";
            ".pi/agent/extensions/herdr-agent-state.ts".source =
              "${inputs.herdr}/src/integration/assets/pi/herdr-agent-state.ts";
            ".pi/agent/extensions/herdr-ui.ts" = editableSource "hooks/herdr-ui.ts";
            ".pi/agent/skills/herdr".source = "${inputs.herdr}/skills/herdr";
            ".pi/agent/themes/tokyonight-muted.json" = editableSource "hooks/dashboard/themes/tokyonight-muted.json";
            ".pi/agent/AGENTS.md" = {
              source = ./files/AGENTS.md;
              force = true;
            };
            ".pi/agent/dev-context-protocol.md" = {
              source = ../vault-context/files/codex/dev-context-protocol.md;
              force = true;
            };
            ".pi/agent/references/delegation.md" = {
              source = ./files/references/delegation.md;
              force = true;
            };
          };
        }
      )
    ];
  };
}
