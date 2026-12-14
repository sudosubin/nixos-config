{
  lib,
  pkgs,
  ...
}:

{
  programs.rofi = {
    enable = true;
    theme = "Arc-Dark";
    settings = {
      font = "mono 12";
      terminal = lib.getExe pkgs.wezterm;
      cycle = true;
      modi = "window,run";
    };
  };
}
