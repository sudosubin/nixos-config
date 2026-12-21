{
  buildGoModule,
  fetchFromGitHub,
  lib,
  nix-update-script,
  go_1_27,
}:

(buildGoModule.override { go = go_1_27; }) (finalAttrs: {
  pname = "gh-attach";
  version = "0.5.2";

  src = fetchFromGitHub {
    owner = "sudosubin";
    repo = "gh-attach";
    rev = "v${finalAttrs.version}";
    hash = "sha256-E9Xzv6H4Kh5EEf4kPwEcYUjc2LUcJF+7VC5UNcGZl7Y=";
  };

  vendorHash = "sha256-ILtE20+vymW5Yl/+qDxja5mGvwIkdN/dlif1qgJjkDk=";

  subPackages = [ "cmd/gh-attach" ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "GitHub user attachment upload CLI for gh (GitHub CLI)";
    homepage = "https://github.com/sudosubin/gh-attach";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ sudosubin ];
    platforms = lib.platforms.unix;
    mainProgram = "gh-attach";
  };
})
