{ pkgs, ... }:
{
  imports = [ ./linux-common.nix ];

  # Monitors with a built-in KVM/USB hub (Philips 346B1C, Lenovo P27h-20): blank them over DDC
  # when idle instead of powering them off, which makes the hub reset its USB devices
  idle.externalMonitorsDim = [
    "PHL 346B1C"
    "P27h-20"
  ];

  # Work address by default; the dotfiles repo is personal, so it uses the personal address.
  programs.git = {
    settings.user.email = "harald.wilhelmsen@sikt.no";
    includes = [
      {
        condition = "gitdir:~/.dotfiles/";
        contents.user.email = "haraldfw@gmail.com";
      }
    ];
  };

  xdg.mimeApps.defaultApplications = {
    "x-scheme-handler/mailto" = [ "thunderbird.desktop" ];
    "message/rfc822" = [ "thunderbird.desktop" ];
  };

  programs.niri.settings.input.trackpoint = {
    accel-profile = "flat";
    accel-speed = 0.0;
  };

  waybar.vpnIndicator.enable = true;

  # Packages and programs that should only exist on the work laptop go here.
  home.packages = with pkgs; [
    teams-for-linux
    eduvpn-client
    slack
    (thunderbird.override {
      extraPolicies.DontCheckDefaultClient = true;
    })
  ];
}
