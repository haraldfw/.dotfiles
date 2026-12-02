{ pkgs, ... }:
{
  imports = [ ../linux-common.nix ];

  # Monitors with a built-in KVM/USB hub (Philips 346B1C, Lenovo P27h-20): blank them over DDC
  # when idle instead of powering them off, which makes the hub reset its USB devices
  idle.externalMonitorsDim = [
    "PHL 346B1C"
    "P27h-20"
  ];

  # Packages and programs that should only exist on the work laptop go here.
  home.packages = with pkgs; [
    teams-for-linux
    slack
  ];
}
