<INSTRUCTIONS>
## Repository context
- This directory is a personal `denix`-based dotfiles repository.
- It manages NixOS and `nix-darwin` hosts from one flake.
- Home Manager is integrated into the system configurations, not exposed as standalone `homeConfigurations`.
- This repo is optimized for the owner's machines and workflow, not as a generic starter template.

## Repository workflow
- Do not run CI-style Nix validation, host builds, or switches unless the user explicitly requests them. This includes `nix fmt -- ... --ci`, `nix flake check`, and `nh ... build|switch`. Direct artifact tests, syntax checks, and diff checks remain allowed.
- GitHub Actions Flake Check is manual-only through `workflow_dispatch`; do not add automatic push or pull-request triggers unless explicitly requested.
- Prefer `nh` commands over raw `nixos-rebuild` / `darwin-rebuild` unless the user explicitly asks otherwise.
- Preferred validation command when explicitly requested: `nix flake check --all-systems --no-build`
- Preferred Linux build commands:
  - `nh os build . -H nvidia-desktop`
  - `nh os build . -H wsl`
- Preferred Darwin build command:
  - `nh darwin build . -H macbook-rift`
- When explicitly requested validation is confined to macOS/Darwin, skip Linux host builds; run the all-system no-build evaluation and only the confirmed Darwin target build.
- For docs, skills, tests, hooks, shell/Python assets, and static Home Manager file wiring, skip all-system Nix evaluation and host build/switch; run direct artifact tests instead.
- Preferred switch commands mirror the build commands with `switch` instead of `build`.
- For rebuild/switch on rice-enabled hosts, preserve the active rice by targeting the rice-specific configuration. On `macbook`, use `dotfiles doctor --no-eval` to resolve the current switch target; if unavailable, inspect the desktop process/config. Use the confirmed rice-specific target instead of bare `macbook`.
- Before running any rebuild/switch command, check that another `nh ... build`, `nh ... switch`, `darwin-rebuild`, or `nixos-rebuild` process is not already running. If one is active, do not start a conflicting activation.
- Never follow a build with a switch unless the user explicitly requested the switch.
- After a verified, single-responsibility small change, create a commit unless the user asks not to. For large, multi-responsibility, or history-rewriting changes, wait for explicit commit permission.
- Push your own verified commits to `origin/main` without asking. Leave other sessions' unpushed commits for their owner to push.

## denix structure
- `hosts/<name>/default.nix` should stay thin: host metadata plus hardware imports.
- Shared and host-specific behavior belongs in `modules/`.
- Keep module definitions inside their feature directories, normally `modules/<feature>/default.nix`, beside `files/` and `tests/`.
- Express integrated Home Manager behavior through each denix module's `home.*` sections; do not add a separate shared `home/` module tree.
- Colocate deployed non-Nix sources under the owning `modules/<feature>/files/` directory. Desktop wallpapers stay out of the repository, in `~/Pictures/Wallpapers`, and package-owned sources belong beside their definition in `packages/`.
- Colocate artifact tests under the owning feature's `tests/` directory. Reserve `.codex/tests/` for Codex configuration and skill tests.
- `denix` recursively auto-discovers `.nix` files in `hosts/`, `modules/`, and `rices/`, so every `.nix` file there must be a denix module or an explicitly excluded generated hardware module.
- Do not manually import local denix modules. Keep `imports` for external Nix modules, generated hardware modules, and deliberate reusable-module boundaries.
- Do not hardcode absolute home paths such as `/Users/tener`; hosts differ in OS and user (`agent` on the agent VMs). Use `~`, `$HOME`, `homeDir` or `config.home.homeDirectory`.
- Keep single-consumer feature behavior in its owning denix module. Put explicitly imported package and runtime value generation in `packages/`; `modules/` remains reserved for valid denix modules.

## Host inventory
- `nvidia-desktop`: x86_64-linux desktop
- `wsl`: x86_64-linux NixOS-WSL environment
- `macbook`: aarch64-darwin laptop
- Proxmox VE home servers are managed in the separate `tenelol/server` repository, not here.

## Documentation expectations
- README changes should describe the actual personal workflow used in this repo.
- Mention `denix` and `nh` explicitly when explaining structure or operational commands.
- Keep README as the entry point. Working records go to this repository's folder in dev-context through the `context` link, following the dev context protocol; copy what another machine needs into `docs/` when it is needed. `docs/` holds formal, committed documentation, one file per topic directly under `docs/`: what is needed on another machine and still holds now, such as constraints, procedures, pitfalls, machine-specific state, and open decisions, with the reason when it guides future changes. Do not keep chronological history, investigation logs, or routine verification records there; point to the relevant commit hash instead, since `git log` is the history. Verified documentation changes may be committed and pushed without separate owner approval.
- Give each topic one authoritative location. Link to code for package lists, versions, and validation commands instead of copying them into narrative reports.
- When organizing documentation, prune obsolete and repeated text, preserve needed context before removing its old location, and check references. Preserve unrelated work in progress.
- Do not rewrite the repo as a generic public template unless the user asks for that.

## Codex skills
- Keep only this repository's own Codex skills, the small set of local integrations listed in README.md, under `.agents/skills/`.
- Do not copy upstream skills into the repository. Add the provider as a `flake = false` input and name each skill used in `packages/agent-skills.nix`; do not pick up a whole upstream directory with `readDir`. Update one input at a time and review it as README.md "Codex skills" describes.
- The `codex-skills` module deploys both sets into `~/.agents/skills/`; keep Codex-owned system, runtime, plugin, and app-bundled skills with their provider.

## Commit message format (required)
- Use Semantic Commit Message format for every commit:
  - `<type>: <title>`
- `<type>` must be one of: `chore`, `docs`, `feat`, `fix`, `refactor`, `style`, `test`.
- Do not include emoji in commit subjects or bodies.
- `<title>` must be imperative present tense and concise.
- Issue number is optional and not required here.
- Merge/Revert commits may keep default messages.
</INSTRUCTIONS>
