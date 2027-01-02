{
  lib,
  rustPlatform,
  fetchFromGitHub,
  git,
}:

rustPlatform.buildRustPackage {
  pname = "diffbandit";
  # Pinned past v0.3.0 for the lazygit graphics fix, move to a tag once released
  # https://github.com/CoreyKaylor/diffbandit/pull/4
  version = "0.3.0-unstable-2026-12-30";

  src = fetchFromGitHub {
    owner = "CoreyKaylor";
    repo = "diffbandit";
    rev = "f2539eeb49083a1b60d0df84feb745fa71532036";
    hash = "sha256-7zr6pESA5OtHE6pLPpvw9Je0wniwjNj51UBBo1MJv7o=";
  };

  # Upstream doesn't commit a lockfile. Regenerate with `cargo generate-lockfile`
  # in a checkout when bumping the version
  cargoLock.lockFile = ./Cargo.lock;
  postPatch = ''
    ln -s ${./Cargo.lock} Cargo.lock
  '';

  cargoBuildFlags = [
    "-p"
    "diffbandit"
  ];
  cargoTestFlags = [
    "-p"
    "diffbandit"
  ];
  nativeCheckInputs = [ git ];

  meta = {
    description = "Interactive terminal diff, 3-way merge, and Git workbench";
    homepage = "https://github.com/CoreyKaylor/diffbandit";
    license = lib.licenses.asl20;
    mainProgram = "diffbandit";
  };
}
