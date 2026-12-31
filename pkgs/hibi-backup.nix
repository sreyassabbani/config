{
  lib,
  rustPlatform,
  source,
}:

# Hibi's backup engine without the app. After pushing ~/workflow/hibi:
#   nix flake update hibi-src
#   nix build .#hibi-backup
#   ./result/bin/hibi-backup --version
rustPlatform.buildRustPackage {
  pname = "hibi-backup";
  version = "0.0.0";
  src = source;
  # The lock file also covers the app, whose UI library comes from Git.
  cargoLock = {
    lockFile = "${source}/Cargo.lock";
    allowBuiltinFetchGit = true;
  };
  cargoBuildFlags = [
    "--package=hibi-workspace"
    "--bin=hibi-backup"
  ];
  # Its tests need Git, a remote and signals; they run in the Hibi repository.
  doCheck = false;

  meta = {
    description = "Commits and pushes a folder of notes, as Hibi does";
    mainProgram = "hibi-backup";
    platforms = lib.platforms.darwin;
  };
}
