{
  buildPythonPackage,
  fetchFromGitHub,
  hatchling,
  lib,
  nix-update-script,
  redis,
}:

buildPythonPackage (finalAttrs: {
  pname = "sqlit-provider-redis";
  version = "0.1.0";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "sudosubin";
    repo = "sqlit-provider-redis";
    tag = "v${finalAttrs.version}";
    hash = "sha256-HA30SGVahuvsRbUNWngqVO1PJnQGpCMlwuOdRzIG0EE=";
  };

  build-system = [ hatchling ];

  dependencies = [ redis ];

  # Importing deeper modules needs sqlit, which depends on this package.
  pythonImportsCheck = [ "sqlit_provider_redis" ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Redis and Valkey command console provider for sqlit";
    homepage = "https://github.com/sudosubin/sqlit-provider-redis";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ sudosubin ];
  };
})
