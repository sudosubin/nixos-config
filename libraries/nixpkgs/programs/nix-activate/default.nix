{
  fetchFromGitHub,
  lib,
  libgit2,
  nix-update-script,
  openssl,
  pkg-config,
  rustPlatform,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "nix-activate";
  version = "0.1.1";

  src = fetchFromGitHub {
    owner = "sudosubin";
    repo = finalAttrs.pname;
    tag = "v${finalAttrs.version}";
    hash = "sha256-6RcPKBHxekkNKdnXd4TDLB9SnI2nXbwcSl/aY9eKBEY=";
  };

  cargoHash = "sha256-twZuB7gZABMYiavw89L+/Ov/s6QsdGKfb7TZHNy7g0o=";

  nativeBuildInputs = [ pkg-config ];
  buildInputs = [
    libgit2
    openssl
  ];

  passthru.updateScript = nix-update-script { };

  meta = with lib; {
    description = "A simple script to enable nix flake direnv from current directory or external flake repository";
    homepage = "https://github.com/sudosubin/nix-activate";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ sudosubin ];
    platforms = lib.platforms.unix;
    mainProgram = "nix-activate";
  };
})
