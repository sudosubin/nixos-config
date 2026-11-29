{
  buildPythonPackage,
  fetchFromGitHub,
  filelock,
  hatchling,
  httpx,
  keyring,
  lib,
  msgpack,
  nix-update-script,
  protobuf,
  pywebview,
  sqlparse,
}:

buildPythonPackage (finalAttrs: {
  pname = "sqlit-provider-querypie";
  version = "0.1.0";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "sudosubin";
    repo = "sqlit-provider-querypie";
    tag = "v${finalAttrs.version}";
    hash = "sha256-hv+sBxh6mqDB7U8qY1zxprMFNmMje4SsSTm3T96RRhg=";
  };

  build-system = [ hatchling ];

  dependencies = [
    filelock
    httpx
    keyring
    msgpack
    protobuf
    pywebview
    sqlparse
  ];

  # Importing deeper modules needs sqlit, which depends on this package.
  pythonImportsCheck = [ "sqlit_provider_querypie" ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "QueryPie provider for sqlit with automatic WebView authentication";
    homepage = "https://github.com/sudosubin/sqlit-provider-querypie";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ sudosubin ];
  };
})
