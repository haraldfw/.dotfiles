{
  lib,
  pkgs,
  username,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix
    ../modules/additional-packages.nix
    ../modules/fonts.nix
    ../modules/linux-specific.nix
    ../modules/niri.nix
    ../modules/nix-settings.nix
    ../modules/pipewire.nix
    ../modules/steam.nix
    ../modules/user.nix
  ];

  time.timeZone = "Europe/Oslo";
  i18n.defaultLocale = "en_US.UTF-8";

  # Caps Lock -> Escape, same as tuxollini
  services.kanata = {
    enable = true;
    keyboards = {
      "internal".config = ''
        ;; defsrc is still necessary
        (defsrc)
        (deflayermap (base-layer)
          caps esc)
      '';
    };
  };

  # DDC/CI access (ddcutil) to the external monitor: loads i2c-dev and creates the i2c group
  hardware.i2c.enable = true;
  users.users.${username}.extraGroups = [ "i2c" ];

  # kanata exits if a device vanishes mid-read (e.g. unplugging a dock), so restart it
  systemd.services.kanata-internal.serviceConfig = {
    Restart = "on-failure";
    RestartSec = 2;
  };

  hardware.uinput.enable = true;

  # Let apps (e.g. Teams/Entra login) talk to the YubiKey over FIDO2
  services.udev.packages = [ pkgs.libfido2 ];
  services.xserver.xkb = {
    layout = "us";
    variant = "altgr-intl";
  };

  # Webcam tuning: backlight compensation keeps the face exposed against a lamp,
  # saturation counters the washed-out look it causes. Applied whenever a camera
  # capture node appears (v4l2-ctl just errors on nodes lacking a control).
  services.udev.extraRules = ''
    ACTION=="add", SUBSYSTEM=="video4linux", ENV{ID_V4L_CAPABILITIES}=="*:capture:*", \
      RUN+="${pkgs.v4l-utils}/bin/v4l2-ctl -d $devnode --set-ctrl=saturation=70,backlight_compensation=2"
  '';

  boot.loader.systemd-boot.enable = true;

  networking = {
    useDHCP = lib.mkDefault true;
    hostName = "work";
    networkmanager.enable = true;
  };

  # TODO: fill in once the hardware is known (see tuxollini for an Intel example):
  #  - services.xserver.videoDrivers
  #  - hardware.graphics (extraPackages) and, for Intel, environment.sessionVariables.LIBVA_DRIVER_NAME
  #  - services.power-profiles-daemon.enable
  #  - swapDevices (tuxollini has a 32 GiB swap file)

  environment.systemPackages = with pkgs; [
    qemu_kvm
  ];

  # do not change after the first install; set it to the NixOS version you install with
  system.stateVersion = "26.05";
}
