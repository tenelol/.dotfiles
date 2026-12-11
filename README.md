# dotfiles

## Stack

- NixOS / nix-darwin / Home Manager
- denix / nh / nixvim
- Tailscale / systemd-resolved
- brew-nix Cask metadata and Nix packages for macOS apps, fonts, installers and CLI tools
- GitHub Actions / Determinate Nix / Magic Nix Cache
- Neovim / Fish / Ghostty
- Niri・Hyprland（Linux）/ Rift・AeroSpace・OmniWM（macOS）

## Hosts

| Host | Platform | Role |
| --- | --- | --- |
| `nvidia-desktop` | x86_64 Linux | desktop |
| `macbook` | aarch64 Darwin | laptop |
| `wsl` | x86_64 Linux | NixOS-WSL |

Home servers on Proxmox VE are managed separately in
[`tenelol/server`](https://github.com/tenelol/server).

## Layout

| Path | Purpose |
| --- | --- |
| [`flake.nix`](./flake.nix) | inputs and configuration outputs |
| [`hosts`](./hosts) | host identity, platform, hardware imports |
| [`modules`](./modules) | denix-discovered system/Home Manager modules; feature directories contain their Nix definitions (normally `default.nix`), `files/`, and `tests/` |
| [`rices`](./rices) | theme and desktop variants |
| [`packages`](./packages) | custom packages, runtime builders, package-owned sources, and their tests |
| [`extensions`](./extensions) | repository-owned denix extensions, including configuration scoping |
| [`.agents/skills`](./.agents/skills) | This repository's own Codex skills (local integrations); upstream skills come from flake inputs, see [Codex skills](#codex-skills) |
| [`docs`](./docs) | current constraints, procedures, and troubleshooting not readable from the code |

## Module policy

The `host-policy` module supplies shared `hostTraits`, and enable defaults are
derived from them. A feature whose configuration lives only in `ifEnabled` is a
plain `delib.module`. `delib.scopedModule` is for features that also need to gate
`always` or `ifDisabled` blocks, or whose enable option is not the host
condition itself. A scope can apply to the whole module or selected outputs;
options remain declared on all hosts. Hosts declare what they enable beyond the
defaults through `myconfig` in `hosts/<name>`.
Direct Nix fixtures under feature `tests/` use `.nix-test` so denix does not
discover them as configuration modules.

Rices select `myconfig.desktop.darwin.windowManager` (`native`, `rift`, `aerospace`,
or `omniwm`) and `myconfig.desktop.linux.windowManager` (`none`, `niri`, or
`hyprland`). Provider enable options are derived and read-only; AutoRaise follows
the AeroSpace selection. Use these selectors when changing a rice with the usual
`nh` workflow.

## macOS packages

macOS packages use Nix and the pinned `brew-nix` Cask metadata. Homebrew is
not part of the installation workflow.

| Owner | Configuration |
| --- | --- |
| Self-updating GUI apps | [app catalog](./modules/darwin-installers/files/apps.json), rendered by [macos-apps.nix](./packages/macos-apps.nix) |
| Native PKG and Mac App Store apps | [darwin-installers](./modules/darwin-installers) |
| Immutable GUI bundles, CLI Casks and fonts | [brew-casks](./modules/brew-casks) |
| Other CLI tools | [darwin-cli](./modules/darwin-cli) |
| Agent CLIs (`claude`, `codex`, `agy`) | Official installers for Claude Code and Codex, [Home Manager bootstrap](./modules/antigravity-cli) for Antigravity CLI |

Use denix and `nh` for bootstrap installation. Self-updating apps live in
`/Applications` and can use their own update buttons; later switches retain
newer versions. Close an app before its initial migration or bootstrap upgrade.
App profiles, caches and Keychain data keep their existing locations. App CLI
commands follow the normal copies, while completion/man files remain in Nix.
Office uses Microsoft AutoUpdate, and LINE uses the Mac App Store. Kanata uses
the standalone VirtualHIDDevice driver without Karabiner-Elements; check
[driver compatibility](./docs/kanata.md) before updating. Use the
installer's read-only plan with `dotfiles-installers --plan` when diagnosing an
activation failure.

See [Trackpad Shortcuts](./docs/trackpad-shortcuts.md) for the MacBook's tab
gestures and login setup.

## Codex skills

[`.agents/skills`](./.agents/skills) holds only this repository's own skills: the local integrations `imoocs`, `proxmox-pve`, `line-delivery`, `dev-context-init`, `ask-claude`, and the personal `subagent-model-router` policy. Upstream skills are not copied into the repository. Each provider is a `flake = false` input in [`flake.nix`](./flake.nix), pinned by `flake.lock`, and [`packages/agent-skills.nix`](./packages/agent-skills.nix) names the skills taken from each input, so a skill added upstream is not deployed until it is listed there. Home Manager deploys both sets through the `codex-skills` denix module, the same way Herdr's skills come from the `herdr` input. Provider files are used unchanged.

| Flake input | Provider | Skills |
| --- | --- | --- |
| `shinkoku` | [kazukinagata/shinkoku](https://github.com/kazukinagata/shinkoku) | Tax and document-reading skills |
| `mattpocock-skills` | [mattpocock/skills](https://github.com/mattpocock/skills) | Engineering and productivity skills |
| `anthropic-skills` | [anthropics/skills](https://github.com/anthropics/skills) | `frontend-design` |
| `anything-frontend-art-direction` | [RNA4219/anything-frontend-art-direction](https://github.com/RNA4219/anything-frontend-art-direction) | `anything-frontend-art-direction`, the repository root without the `examples/` and `docs/` demo media |
| `vercel-skills` | [vercel-labs/skills](https://github.com/vercel-labs/skills) | `find-skills` |
| `security-audit-skill` | [cloudflare/security-audit-skill](https://github.com/cloudflare/security-audit-skill) | `security-audit` |
| `yomiyasu` | [nanaism/yomiyasu](https://github.com/nanaism/yomiyasu) | `yomiyasu` |

The skill names for each input are listed in [`packages/agent-skills.nix`](./packages/agent-skills.nix).

To update upstream skills, move one input at a time and review the change before it reaches a switch:

```bash
input=mattpocock-skills
source_of() { nix eval --impure --raw --expr "(builtins.getFlake (toString ./.)).inputs.$1.outPath"; }
old=$(source_of "$input")
nix flake update "$input"
new=$(source_of "$input")
diff -r "$old" "$new"
skill-scanner scan-all "$new" --recursive
```

Narrow `diff -r` and `skill-scanner` to the skill directories that `packages/agent-skills.nix` takes from the input, and adopt the update only after both are reviewed. The [`codex-skills` fixture test](./modules/codex-skills/tests/shared-skills.nix-test) checks that every listed upstream skill still has a `SKILL.md`, so a renamed or removed skill shows up there; fix the list in the same change.

Use `$ask-claude` in Codex to ask Claude Code a question, request a review, or delegate explicitly authorized edits through the existing CLI login. Questions and reviews use read-only tools by default; see the [skill](./.agents/skills/ask-claude/SKILL.md).

`hatch-pet` uses the v2 skill bundled in ChatGPT.app through `~/.agents/skills/hatch-pet`; it is not copied into this repository. `phi-browser` is bundled in Phi.app and must match the installed Phi, so the [skills module](./modules/codex-skills) links `~/.claude/skills`, `~/.codex/skills`, `~/.gemini/config/skills`, and `~/.pi/agent/skills` to the bundle instead of copying it. Pi extension-owned skills are linked from their packaged extension directories rather than duplicated. Skill security checks use the upstream [Cisco AI Defense scanner](https://github.com/cisco-ai-defense/skill-scanner) CLI (`skill-scanner`).

On Linux desktops, `agent-browser` and `computer-use-linux` link their packaged upstream skills; see [Linux agent desktop](./docs/linux-agent-desktop.md) for setup and constraints.

## Claude Code

Run `claude` in a project directory (`cc` in Fish). The native Claude Code installation updates itself with `claude update` and uses the existing Claude subscription login.

On a new machine, install [Claude Code](https://code.claude.com/docs/en/setup) with `curl -fsSL https://claude.ai/install.sh | bash` and [Codex](https://github.com/openai/codex#installation) with `curl -fsSL https://chatgpt.com/codex/install.sh | sh`. Both installers put the binaries in `~/.local/bin`, ahead of Nix on `PATH`. Update Codex with `codex update`.

On macOS and NixOS, [Home Manager installs Antigravity CLI](./modules/antigravity-cli) during the first `nh` switch that finds `~/.local/bin/agy` absent. If the download fails, the next switch retries. An existing `agy` stays in place and [updates itself in the background](https://antigravity.google/docs/cli/troubleshooting/). On NixOS the prebuilt agent CLIs run through `programs.nix-ld`.

The Mac desktop apps follow the self-updating app catalog above. On Linux, the ChatGPT and Claude desktop apps ship only as .deb from their vendors' apt repositories, so [linux-apps](./modules/linux-apps) repackages the pinned releases in its [catalog](./modules/linux-apps/files/apps.json). Run `python3 modules/linux-apps/update.py` to move the pins to the newest releases before a switch (`--check` only reports). Claude's Cowork needs QEMU and KVM, which this setup does not provide.

Home Manager builds `~/.claude/CLAUDE.md` and `~/.codex/AGENTS.md` from the [shared global rules](./modules/vault-context/files/shared/global-rules.md) plus each agent's own section ([Claude](./modules/vault-context/files/claude/CLAUDE.md), [Codex](./modules/vault-context/files/codex/AGENTS.md)) through the [context module](./modules/vault-context), so Codex-only rules stay out of Claude. The same module writes Antigravity's global rules to `~/.gemini/config/AGENTS.md` from the shared rules plus its [own section](./modules/vault-context/files/antigravity/AGENTS.md); the app and `agy` share that customization root and find project `AGENTS.md` files themselves. Keep Claude's user settings writable. Set Project instructions to `claude-md-and-agents-md` to load project `AGENTS.md` alongside existing `CLAUDE.md`; this repository's `CLAUDE.md` imports `AGENTS.md` directly. See the [official instructions documentation](https://code.claude.com/docs/en/memory#agents-md).

The [skills module](./modules/codex-skills) links Claude's personal skills individually to `~/.agents/skills/`, including the extension-owned skills, except parent-side delegation and those that only run on Codex or Pi (`ask-claude`, `subagent-model-router`, `pi-subagents`, `council-mode`). Antigravity's `~/.gemini/config/skills/` receives the same links. These agents read the same files and supporting resources. Keep Claude's `synced/` skills and provider-owned plugins separate. Claude's `autoMemoryEnabled` is disabled in its writable user settings so lasting notes follow the shared [dev context protocol](./modules/vault-context/files/codex/dev-context-protocol.md); existing memories and each product's conversation history remain in place. `remoteControlAtStartup` is `true` in the same writable settings on `nvidia-desktop` and the agent VMs, so every interactive session starts with Remote Control (`--rc`); set it by hand on a new host, because project settings cannot turn it on.

## Pi

[`modules/pi-coding-agent`](./modules/pi-coding-agent) uses denix and Home Manager's `home.file` declarations for Pi configuration and resource links. `settings.json`, `models.json`, `keybindings.json`, and `zentui.json` are maintained in dotfiles and applied with the normal `nh` workflow; Pi's own settings saves are not persisted. Home Manager derives the acknowledged changelog version from the Pi package, preventing repeated release notes and writes to its read-only settings after upgrades.

Pi uses `@narumitw/pi-codex-compact` 0.54.0 for Codex context compaction. On the default `openai-codex` provider, automatic compaction and `/compact` use Remote Compaction V2, falling back to Pi-native summarization on failure. `/codex-compact` shows the route and settings; its writable settings live at `~/.pi/agent/pi-codex-compact.json`. Existing sessions need `/reload` after installing or updating the extension.

Pi has its own curated catalog under `~/.pi/agent/skills/`. [`skill-catalog.json`](./modules/pi-coding-agent/files/skill-catalog.json) selects shared directories with their references and extension-owned skills, including the Proxmox API/SSH helpers; [`files/skills/`](./modules/pi-coding-agent/files/skills) contains the small Pi-specific adaptations. `/skill:grill-me` expands the interview directly, and the diagnosis skill sends interactive human steps to a separate terminal. Shared originals and Codex discovery stay unchanged. Pi's global settings exclude automatic loading from `~/.agents/skills/`.

The dotfiles-only skill exclusion lives in `modules/pi-coding-agent/files/dotfiles-project-settings.json`. Home Manager exposes it at the Git-ignored `.pi/settings.json` entrypoint so this repository's `.agents/skills/` does not bypass the curated catalog. Other trusted projects keep their own normal project skill discovery, and explicit `--skill` paths remain available.

Ctrl+C interrupts work, and Ctrl+D exits when the editor is empty. Tool results show four-line previews with expandable details; the working line shows the active tool, elapsed time, thinking time, and tokens, followed by a compact turn summary. Outside Herdr, the notification hook sends a Ghostty notification after an interactive run fully settles. Inside Herdr, Herdr owns background completion/input notifications. The `browser` subagent receives the existing Playwright tool explicitly for scoped UI verification.

Pi's native subagent watchdog reviews the parent's repository changes at completion using `gpt-6-sol` / `xhigh`, with a two-minute deadline. Per-tool cadence and child watchdogs are disabled. The delegation reference requires task-specific `gate` or `acceptance.verify` commands for implementation work; the native runtime executes them and records acceptance separately from the child's success claims. Commands follow the target repository's validation permissions; there is no global guessed test command. `node modules/pi-coding-agent/tests/quality-gates.test.mjs` verifies the review trigger and passing/failing host checks.

Herdr uses the official `herdr-bin` input (`herdrdev/herdr-nix`) on macOS and Linux, which downloads hash-verified release binaries without compiling Rust or Zig. The `herdr` source input supplies the official Pi state hook and skill; both package declarations check that its release version matches the binary. Update the source pin with the installed Herdr release when upgrading. Home Manager links the upstream files directly; do not also run `herdr integration install pi` against these managed links. The local `herdr-ui` hook forwards Pi's blocking question events to the official hook. [`modules/herdr/files/config.toml`](./modules/herdr/files/config.toml) exposes agent state in the sidebar and enables terminal notifications. After applying an update with `nh`, check `herdr status`: the running server may still be the previous version. Restarting that server can stop its pane processes and remains a separate operation.

Rex is installed by hand on macOS; [`modules/rex/files/init.lua`](./modules/rex/files/init.lua) carries the tmux and Ghostty key bindings over to it, and the `rex` command runs the CLI the app keeps beside its server. Rex only reads this file, so its font stays in its Settings; on the OmniWM rice its colors follow the wallpaper ([docs/wallpaper-theming.md](./docs/wallpaper-theming.md)). After applying a change with `nh`, run `rex config reload` or choose Reload Config in Rex.

On `nvidia-desktop`, the same module runs a Rex server from the [official flake](https://www.superlogical.com/rex/docs/linux/installation) as a lingering systemd user service, so it keeps its sessions without a login. Add it once from the Mac with `rex hosts add nvidia-desktop ssh://tener@nvidia-desktop` (sshd listens on Tailscale), then `rex -S nvidia-desktop ls`. `nix flake update rex` moves to the newest stable release; after a switch, `systemctl --user restart rex` picks it up and ends that machine's sessions.

Until the official Linux app ships, `nvidia-desktop` also gets the unofficial [Rex Community Client](https://github.com/goulinkh/rex-community) (`rex-community`), built from source by [`packages/rex-community.nix`](./packages/rex-community.nix) and connected to the local server. It keeps its settings in `~/.config/rex-community` and does not read `init.lua`, so the key bindings above do not apply there. [`mac-keys.patch`](./packages/rex-community/mac-keys.patch) gives it the Mac app's default shortcuts for the actions it has, with ⌘ arriving as Super through kanata's `native` layer, and drops its Ctrl+Space leader. Closing a session's last tab in it ends the session.

For macOS computer use, [`packages/peekaboo.nix`](./packages/peekaboo.nix) pins the official signed Peekaboo CLI release. Pi's `computer_use` tool wraps that CLI without an additional MCP server or Peekaboo AI-provider setup. It returns images inline, pins actions to a session's one-use observation, and distinguishes confirmed changes from unverified dispatch. Local execution (`--no-remote`) and snapshot argument handling are internal to the tool; the accompanying skill describes the observe/action/verify workflow. First use from the Nix path may require Screen Recording/Accessibility permissions. The [source review](./modules/pi-coding-agent/research/computer-use-options.md) records runtime evidence and the opt-in GUI smoke test.

Local AI tools live in `files/tools/`, and the dashboard hook, artwork, and theme live together in `files/hooks/dashboard/`. All ten third-party extensions are packaged by [`packages/pi-extensions.nix`](./packages/pi-extensions.nix): [`sources.json`](./packages/pi-extensions/sources.json) pins npm release archives and SHA-256 hashes; `patches/` holds only local changes, and `locks/` plus dependency hashes pin runtime dependencies. Integrated Home Manager links the completed Nix packages at `~/.pi/agent/extensions/<name>` through the normal denix/`nh` workflow. No npm install is needed after checkout. Local tool and hook sources keep their editable links and local, Git-ignored dependencies. `prompt-catalog.json` selects subagent prompts from the packaged extension; extension-owned skills follow their installed paths. Tool-display settings live at `~/.pi/agent/pi-tool-display.json`, separate from the immutable package. Credentials, trust decisions, sessions, missions, caches, and generated model catalogs remain local under `~/.pi/agent`.

To refresh an extension, download its pinned release, apply its existing patches, and make the required changes there. Update the release URL/hash in `sources.json` and regenerate the patch against that release. When runtime dependencies change, update the production lock and its `npmDepsHash` with `prefetch-npm-deps`. Run the direct extension tests against built packages using `PI_EXTENSIONS_DIR`; Nix rejects source or dependency hash drift, and failed patch application must be resolved before activation.

## Rice

### mac

| Rice | Window management |
| --- | --- |
| `mac` | Native macOS |
| `rift` | Rift |
| `aerospace` | AeroSpace + AutoRaise |
| `omniwm` | OmniWM with its built-in workspace bar and borders |

Select OmniWM with `nh darwin switch . -H macbook-omniwm`; return with
`nh darwin switch . -H macbook-rift`. The denix rice stops the previous window
manager before activation. OmniWM needs Accessibility and Input Monitoring
permissions on first launch. Its settings are managed in
[`modules/omniwm/files/settings.luau`](./modules/omniwm/files/settings.luau), so
a change made in the app is reverted by the next switch unless it is copied
there; see [the window manager notes](./docs/window-managers.md).
On this rice, Ghostty, Neovim, herdr and the OmniWM bar and borders follow the
wallpaper; see [wallpaper theming](./docs/wallpaper-theming.md).

macOS wallpapers are set in System Settings or with `desktoppr <image>` (no
argument prints the current one). denix/Home Manager does not set them during
`nh darwin switch`.

### Linux

| Rice | Window management | Appearance |
| --- | --- | --- |
| `niri` | Niri | wallpaper |
| `hyprland` | Hyprland | wallpaper |

Wallpapers live in `~/Pictures/Wallpapers`, as on macOS, not in this
repository. `wallpaper <name>` sets one (the name may drop its extension; no
argument prints the current one), and Ghostty, Neovim and herdr follow its
colors on both rices; see [wallpaper theming](./docs/wallpaper-theming.md).
