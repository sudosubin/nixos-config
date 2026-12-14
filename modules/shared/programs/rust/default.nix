{ config, ... }:

{
  home.sessionVariables.RUSTUP_HOME = "${config.xdg.dataHome}/rustup";

  programs.cargo = {
    enable = true;
    package = null;
    cargoHome = "${config.xdg.dataHome}/cargo";
    settings.profile.dev = {
      debug = "line-tables-only";
      package."*".debug = false;
    };
  };
}
