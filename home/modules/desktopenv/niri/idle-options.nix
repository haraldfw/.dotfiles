{ lib, ... }:
{
  options.idle.externalMonitorsDim = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    default = [ ];
    example = [
      "PHL 346B1C"
      "P27h-20"
    ];
    description = ''
      EDID model names of external monitors to blank over DDC/CI (brightness 0) when idle.
      Used instead of power-off-monitors, which drops the video signal and makes a monitor
      with a built-in KVM/USB hub reset all the USB devices attached to it. When none of
      them is connected, idle falls back to power-off-monitors.
    '';
  };
}
