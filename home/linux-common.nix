{ pkgs, username, ... }:
{
  imports = [
    ./modules/desktopenv
    ./modules/gaming
    ./modules/gamedev

    ./modules/additional-packages.nix
    ./modules/development/additional-packages.nix
    ./modules/development/neovim
    ./modules/development/vscodium
    ./modules/glide-browser
    ./modules/zsh
    ./modules/alacritty.nix
    ./modules/claude-code.nix
    ./modules/git.nix
    ./modules/tmux.nix
    ./modules/librewolf.nix
    ./modules/obsidian
  ];

  home.stateVersion = "25.11";
  home.username = "${username}";
  home.homeDirectory = "/home/${username}";
  programs.home-manager.enable = true;
}
