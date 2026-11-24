{ pkgs, lib }:

pkgs.buildNpmPackage rec {
  pname = "t1code";
  version = "0.0.24";

  src = pkgs.fetchurl {
    url = "https://registry.npmjs.org/@maria_rcks/t1code/-/t1code-${version}.tgz";
    hash = "sha256-XFMHMH6WAE9y72LZKylVQcTOq+lZR45d6fpJRSN57UQ=";
  };

  # The published manifest still says `effect: "catalog:"`; pin the version
  # from upstream's bun catalog so npm can resolve it from the vendored lock.
  postPatch = ''
    ${lib.getExe pkgs.jq} '.dependencies.effect = "4.0.0-beta.73"' package.json > package.json.tmp
    mv package.json.tmp package.json
    cp ${./t1code/package-lock.json} package-lock.json
  '';

  npmDepsHash = "sha256-4Eh615EWKtSY/re/N5m+D5E6veJaai78z0HgcZ9tZss=";
  npmRebuildFlags = [ "--ignore-scripts" ];
  dontNpmBuild = true;

  nativeBuildInputs = [ pkgs.makeWrapper ];

  # The bundle uses Bun APIs at runtime, so run it with Bun directly.
  postInstall = ''
    rm -f "$out/bin/t1" "$out/bin/t1code"
    makeWrapper ${lib.getExe pkgs.bun} "$out/bin/t1code" \
      --add-flags "$out/lib/node_modules/@maria_rcks/t1code/dist/index.mjs"
    ln -s t1code "$out/bin/t1"
  '';

  meta = {
    description = "Terminal-first T3 Code fork with an OpenTUI client";
    homepage = "https://github.com/maria-rcks/t1code";
    license = lib.licenses.mit;
    mainProgram = "t1code";
    platforms = lib.platforms.darwin;
  };
}
