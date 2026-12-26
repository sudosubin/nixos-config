{
  inputs,
  lib,
  pkgs,
  ...
}:

let
  inherit (pkgs.stdenvNoCC.hostPlatform) isDarwin isLinux;

in
{
  home-manager.sharedModules = [
    # sops-nix (nix flake input)
    inputs.sops-nix.homeManagerModules.sops

    # accounts (local)
    ./accounts/gh

    # local programs (local)
    ./programs/1password
    ./programs/act
    ./programs/agent-browser
    ./programs/agent-slack
    ./programs/caffeinate
    ./programs/clop
    ./programs/figma-agent
    ./programs/hammerspoon2
    ./programs/homerow
    ./programs/music-decoy
    ./programs/orbstack
    ./programs/paseo
    ./programs/paseo-desktop
    ./programs/rscode
    ./programs/snapzy
    ./programs/sqlit

    # os systems
    (lib.mkIf isDarwin ./systems/darwin)
    (lib.mkIf isLinux ./systems/linux)
  ];
}
