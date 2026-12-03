{
  config,
  lib,
  pkgs,
  inputs,
  username,
  ...
}:
{
  imports = [ inputs.home-manager.nixosModules.home-manager ];

  users = {
    defaultUserShell = pkgs.zsh;
    users.${username} = {
      isNormalUser = true;
      description = "${username}";
      extraGroups = [
        "networkmanager"
        "wheel"
        "uinput" # needed for kanata
      ]
      # the gamemode group only exists when gamemode is enabled (not on the work laptop)
      ++ lib.optional config.programs.gamemode.enable "gamemode";
      shell = pkgs.zsh;
    };
  };

  environment.shells = with pkgs; [ zsh ];
  programs.zsh.enable = true;

  nix.settings.allowed-users = [ "${username}" ];
}
