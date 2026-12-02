{ lib, ... }:
{
  programs.git = {
    enable = true;
    settings = {
      user = {
        name = "Harald Floor Wilhelmsen";
        # Personal address everywhere; hosts/work.nix overrides it (and carves out ~/.dotfiles).
        email = lib.mkDefault "haraldfw@gmail.com";
      };
      push.autoSetupRemote = true;
      pull.rebase = true;
      init.defaultBranch = "master";
    };
  };
}
