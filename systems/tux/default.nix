{
  config,
  lib,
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
  services.xserver = {
    xkb = {
      layout = "us";
      variant = "altgr-intl";
    };
    videoDrivers = [ "nvidia" ];
  };

  boot.loader.systemd-boot.enable = true;

  networking.useDHCP = lib.mkDefault true;
  networking.hostName = "tux";
  networking.networkmanager.enable = true;

  hardware.graphics = {
    enable = true;
  };

  powerManagement.cpuFreqGovernor = "performance";

  # Compressed swap in RAM, so memory pressure doesn't get the session OOM-killed
  zramSwap = {
    enable = true;
    memoryPercent = 50;
  };

  # On-disk swap file, needed for hibernate (zram can't hold the image).
  # zram has higher priority, so this is only used for hibernation and overflow.
  # Hibernate manually with `systemctl hibernate`.
  swapDevices = [
    {
      device = "/var/lib/swapfile";
      size = 32 * 1024;
    }
  ];
  boot.resumeDevice = "/dev/disk/by-uuid/0519ed4b-b133-48af-94a6-eaa2d48a5edd";
  # Physical offset of the swap file; re-check with
  #   sudo filefrag -v /var/lib/swapfile | awk 'NR==4{print $4}' | tr -d .
  # if the file is ever recreated.
  boot.kernelParams = [ "resume_offset=214296576" ];

  hardware.nvidia = {
    modesetting.enable = true;
    powerManagement.enable = true;
    powerManagement.finegrained = false;
    open = true;
    nvidiaSettings = true;
    package = config.boot.kernelPackages.nvidiaPackages.stable;
  };

  # do not change
  system.stateVersion = "25.05";
}
