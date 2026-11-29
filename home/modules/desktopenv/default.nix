{ pkgs, username, ... }:
{
  imports = [
    ./niri
    ./waybar.nix
    ./xdg.nix
  ];
}
