{ rustPlatform, fetchFromGitHub }:

# Keep the converter used by the searchable slide PDFs after its Nixpkgs removal.
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "svg2pdf";
  version = "0.13.0";

  src = fetchFromGitHub {
    owner = "typst";
    repo = "svg2pdf";
    rev = "v${finalAttrs.version}";
    hash = "sha256-A3lUX2q5D1Z5Q3sZOl2uvaOLTuLRdtJyR9tmfPkE7TI=";
  };

  cargoHash = "sha256-Fr4UC12WpJiIkLKcxk9D7AdBD+VSyS4NQVfqn/p6NqM=";
  cargoBuildFlags = [ "-p=svg2pdf-cli" ];
})
