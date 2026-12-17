{ pkgs, ... }:
{
  programs.lutris = {
    enable = true;
    steamPackage = pkgs.steam;

    # Run Wine games (Battle.net, and WoW launched from it) inside gamescope. Gamescope runs
    # its own Xwayland with a fixed virtual screen, so Wine no longer sees "no outputs" when
    # the monitor disconnects (KVM input switch, monitor sleep), which freezes Wine windows
    # under niri's xwayland-satellite. Applies to every Lutris Wine game that doesn't override it.
    runners.wine.settings.system = {
      gamescope = true;
      # borderless, not "-f": Battle.net is a normal window, not a fullscreen game. (Windowed
      # is "" in Lutris, which Home Manager would drop from the file, falling back to "-f".)
      gamescope_window_mode = "-b";
      gamescope_output_res = "3440x1440";
    };
  };
}
