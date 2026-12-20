{
  config,
  lib,
  modulesPath,
  pkgs,
  ...
}:

let
  mkVscodeModule = import "${modulesPath}/programs/vscode/mkVscodeModule.nix";
  configDir =
    if pkgs.stdenv.hostPlatform.isDarwin then
      "${config.home.homeDirectory}/Library/Application Support"
    else
      config.xdg.configHome;
in
{
  imports = [
    (mkVscodeModule {
      modulePath = [
        "programs"
        "rscode"
      ];
      name = "RSCode";
      nameShort = "RSCode";
      packageName = "rscode";
      dataFolderName = ".rscode";
    })
  ];

  # RSCode reads the Home Manager profile through ~/.rscode/User.
  home.file.".rscode/User" = lib.mkIf config.programs.rscode.enable {
    source = config.lib.file.mkOutOfStoreSymlink "${configDir}/RSCode/User";
  };
}
