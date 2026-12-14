{
  fetchFromGitHub,
  lib,
  maturin,
  nix-update-script,
  python3Packages,
  rustPackages_1_100,
}:

let
  inherit (rustPackages_1_100) rustPlatform;
in
python3Packages.buildPythonPackage rec {
  pname = "pyproject-fmt";
  version = "2.31.5";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "tox-dev";
    repo = "toml-fmt";
    rev = "${pname}/${version}";
    sha256 = "sha256-ZyBxv+kZ4NejxDYPr36ACgsNepy3xLJJTmF2577uGnE=";
  };

  sourceRoot = "${src.name}/pyproject-fmt";
  cargoRoot = "..";

  postPatch = ''
    substituteInPlace tests/test_pyproject_toml_fmt.py \
      --replace-fail "Path(sys.executable).parent" "Path(\"$out/bin\")"
  '';

  # maturinBuildHook builds the wheel directly, so run upstream's vendoring step.
  postBuild = ''
    export PYTHONPATH="${maturin.src}''${PYTHONPATH:+:$PYTHONPATH}"
    python build_backend.py dist
  '';

  cargoDeps = rustPlatform.fetchCargoVendor {
    inherit
      pname
      version
      src
      ;
    hash = "sha256-J5OhKMJGbzXx4vl+owrcGZpDP/rX2/aI0O6lfYGhT8U=";
  };

  env = {
    CARGO_TARGET_DIR = "./target";
  };

  pythonImportsCheck = [ "pyproject_fmt.__main__" ];

  nativeBuildInputs = [
    rustPlatform.cargoSetupHook
    # The hook otherwise propagates nixpkgs' default Rust.
    (rustPlatform.maturinBuildHook.overrideAttrs {
      propagatedBuildInputs = [
        maturin
        rustPackages_1_100.cargo
        rustPackages_1_100.rustc
      ];
    })
  ];

  nativeCheckInputs = with python3Packages; [
    pytest-cov
    pytest-mock
    pytestCheckHook
    trove-classifiers
  ];

  passthru.updateScript = nix-update-script {
    extraArgs = [
      "--version-regex=pyproject-fmt/(.+)"
    ];
  };

  meta = {
    description = "Format your pyproject.toml file";
    homepage = "https://github.com/tox-dev/toml-fmt/tree/main/pyproject-fmt";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ sudosubin ];
    mainProgram = "pyproject-fmt";
  };
}
