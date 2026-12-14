{ pkgs, lib }:
{
  owner,
  fullDesktop,
}:
let
  catalog = builtins.fromJSON (builtins.readFile ../modules/darwin-installers/files/apps.json);
  selected = builtins.filter (app: !(app.fullDesktop or false) || fullDesktop) catalog;
  brewCask = pkgs.callPackage ./brew-cask.nix { };
  appSupport = pkgs.callPackage ./macos-app-support.nix { };
  extract = pkgs.callPackage ./macos-installer-source.nix { };
  shortVersion = version: lib.head (lib.splitString "," version);
  packageSources = {
    # The current Cask catalog exposes Grok Build instead of Cursor.app.
    cursor = pkgs.runCommand "cursor-installer-source" {
      version = "3.31.11";
      src = pkgs.fetchurl {
        url = "https://downloads.cursor.com/production/52fdf018932f1335bc6dd36acc5e33d30759192e/darwin/arm64/Cursor-darwin-arm64.zip";
        sha256 = "bdab2179ec6c6dcd3ae07a96891a7d275197844e09dbff7f895b90b26a1b85fe";
      };
      nativeBuildInputs = [ pkgs.libarchive ];
    } ''
      mkdir -p "$out/Applications"
      bsdtar -xf "$src" -C "$out/Applications"
      test -x "$out/Applications/Cursor.app/Contents/Resources/app/bin/code"
    '';
    moocs-collect = import ./moocs-collect.nix { inherit pkgs lib; };
    muse = pkgs.callPackage ./muse.nix { };
    omniwm = pkgs.callPackage ./omniwm.nix { };
    phi = pkgs.callPackage ./phi.nix { };
  };

  # These sources have an existing package or a vendor installer layout.
  # All Cask sources, including pinned bootstrap overrides, use the same path.
  sourceFor =
    spec:
    if packageSources ? ${spec.name} then
      let
        package = packageSources.${spec.name};
      in
      {
        inherit package;
        inherit (package) version;
        bundle = "Applications/${spec.app}.app";
      }
    else if spec.name == "docker-desktop" then
      let
        cask = pkgs.brewCasks.${spec.name};
        bundle = "${spec.app}.app";
        package = extract {
          name = "${spec.name}-${cask.version}";
          inherit (cask) src;
          artifacts = [ bundle ];
        };
      in
      {
        inherit package bundle;
        version = shortVersion cask.version;
      }
    else
      let
        base = pkgs.brewCasks.${spec.name};
        cask =
          if !(spec ? bootstrap) then
            base
          else
            base.overrideAttrs (
              _:
              {
                src = pkgs.fetchurl (builtins.removeAttrs spec.bootstrap [ "version" ]);
              }
              // lib.optionalAttrs (spec.bootstrap ? version) { inherit (spec.bootstrap) version; }
            );
        package = brewCask (
          lib.filterAttrs (
            name: _:
            builtins.elem name [
              "cli"
              "wrapCli"
              "extraFiles"
              "completions"
              "sourceHash"
            ]
          ) spec
          // {
            inherit cask;
          }
        );
      in
      {
        inherit package;
        version = shortVersion cask.version;
        bundle = "Applications/${spec.app}.app";
      };

  mkApp =
    spec:
    let
      source = sourceFor spec;
      hasIntegration = spec ? cli || spec ? extraFiles || spec ? completions;
      support = appSupport (spec // { sourcePackage = source.package; });
    in
    {
      installer = {
        inherit (spec) name bundleId teamId;
        inherit (source) version;
        inherit owner;
        kind = "app";
        app = "/Applications/${spec.app}.app";
        appVersion = source.version;
        source = "${source.package}/${source.bundle}";
        selfUpdating = true;
        running = spec.running or [ "/${spec.app}\\.app/" ];
      }
      // lib.optionalAttrs (spec.migrateBeforeNixApps or true) { migrateBeforeNixApps = true; }
      // lib.optionalAttrs (spec ? orphanHelpers) { inherit (spec) orphanHelpers; };
      packages =
        lib.optional hasIntegration support
        ++ lib.optional (source.package ? completionPackage) source.package.completionPackage;
      cliFiles = lib.mapAttrs' (
        command: _:
        lib.nameValuePair ".local/bin/${command}" {
          source = "${support}/bin/${command}";
        }
      ) (spec.cli or { });
    };
  apps = map mkApp selected;
  commands = lib.concatMap (app: builtins.attrNames (app.cli or { })) selected;
in
assert lib.allUnique (map (app: app.name) catalog);
assert lib.allUnique commands;
{
  installers = map (app: app.installer) apps;
  packages = lib.concatMap (app: app.packages) apps;
  cliFiles = lib.mergeAttrsList (map (app: app.cliFiles) apps);
}
