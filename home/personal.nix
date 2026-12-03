{ ... }:
{
  # shared packages only for non-work systems
  imports = [
    ./linux-common.nix
    ./modules/gaming
    ./modules/gamedev
  ];
}
