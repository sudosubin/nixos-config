{
  aws-lc,
  fetchFromGitHub,
  installShellFiles,
  lib,
  nix-update-script,
  oniguruma,
  pkg-config,
  rustPlatform,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "grep-app-cli";
  version = "0.2.0";

  src = fetchFromGitHub {
    owner = "sudosubin";
    repo = "grep-app-cli";
    tag = "v${finalAttrs.version}";
    hash = "sha256-HlrnCADTvt76NEgGXQ4MzM3jqh93UY8V7YfMQpPfZS0=";
  };

  cargoHash = "sha256-z6uYS1LTm3yk2a2OhmGU+XhTUrFMY4s7RZnLXSkHS9o=";

  nativeBuildInputs = [
    installShellFiles
    pkg-config
  ];

  buildInputs = [
    aws-lc
    oniguruma
  ];

  postInstall = ''
    installShellCompletion --cmd grep-app-cli \
      --bash <($out/bin/grep-app-cli completion bash) \
      --fish <($out/bin/grep-app-cli completion fish) \
      --zsh <($out/bin/grep-app-cli completion zsh)
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "CLI for grep.app — search code across 1M+ public GitHub repos";
    homepage = "https://github.com/sudosubin/grep-app-cli";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ sudosubin ];
    platforms = lib.platforms.unix;
    mainProgram = "grep-app-cli";
  };
})
