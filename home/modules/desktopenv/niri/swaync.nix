{ ... }:
let
  # Same palette as waybar (niri/waybar.nix).
  bg = "rgba(43, 48, 59, 0.92)";
  bgHover = "rgba(64, 72, 88, 0.95)";
  fg = "#ffffff";
  fgDim = "rgba(255, 255, 255, 0.6)";
  accent = "#00ffff";
  urgent = "#eb4d4b";
in
{
  # Started from niri via spawn-at-startup (see niri.nix). Reload styling with
  # `swaync-client -R && swaync-client -rs`.
  xdg.configFile."swaync/config.json".text = builtins.toJSON {
    "$schema" = "/etc/xdg/swaync/configSchema.json";
    positionX = "right";
    positionY = "top";
    layer = "overlay";
    control-center-layer = "top";
    layer-shell = true;
    cssPriority = "user";
    control-center-margin-top = 8;
    control-center-margin-bottom = 8;
    control-center-margin-right = 8;
    control-center-width = 420;
    notification-window-width = 400;
    notification-icon-size = 48;
    notification-body-image-height = 120;
    notification-body-image-width = 200;
    timeout = 8;
    timeout-low = 4;
    timeout-critical = 0;
    fit-to-screen = true;
    hide-on-clear = true;
    hide-on-action = true;
    keyboard-shortcuts = true;
    image-visibility = "when-available";
    transition-time = 150;
    widgets = [
      "title"
      "dnd"
      "notifications"
      "mpris"
    ];
    widget-config = {
      title = {
        text = "Notifications";
        clear-all-button = true;
        button-text = "Clear";
      };
      dnd.text = "Do not disturb";
      mpris = {
        image-size = 64;
        image-radius = 8;
      };
    };
  };

  xdg.configFile."swaync/style.css".text = ''
    * {
      font-family: sans-serif;
      font-size: 13px;
    }

    /* popups and cards in the center */
    .notification-row {
      outline: none;
      background: transparent;
    }

    .notification-row .notification-background {
      padding: 4px 6px;
    }

    .notification-background .notification {
      background: ${bg};
      color: ${fg};
      border: 1px solid rgba(255, 255, 255, 0.12);
      border-radius: 12px;
      padding: 0;
    }

    .notification-background .notification.low {
      opacity: 0.85;
    }

    .notification-background .notification.critical {
      border: 2px solid ${urgent};
    }

    .notification-row:focus .notification,
    .notification-row:hover .notification {
      border-color: ${accent};
    }

    .notification-content {
      padding: 10px;
      background: transparent;
    }

    .summary {
      font-weight: bold;
      font-size: 14px;
      color: ${fg};
    }

    .time, .body {
      color: ${fgDim};
    }

    .body {
      color: ${fg};
    }

    .image {
      border-radius: 8px;
      margin-right: 10px;
    }

    .close-button {
      background: ${urgent};
      color: ${fg};
      border: none;
      border-radius: 50%;
      min-width: 20px;
      min-height: 20px;
      margin: 6px;
      padding: 0;
    }

    .notification-action {
      background: transparent;
      color: ${fg};
      border: none;
      border-top: 1px solid rgba(255, 255, 255, 0.12);
      border-radius: 0;
      padding: 6px;
    }

    .notification-action:hover {
      background: ${bgHover};
      color: ${accent};
    }

    /* notification center */
    .control-center {
      background: ${bg};
      color: ${fg};
      border: 1px solid rgba(255, 255, 255, 0.12);
      border-radius: 14px;
      padding: 6px;
    }

    .control-center .notification-row .notification-background {
      padding: 4px 4px;
    }

    .control-center .notification-background .notification {
      background: rgba(255, 255, 255, 0.06);
    }

    .control-center-list {
      background: transparent;
    }

    .widget-title {
      margin: 8px 10px 4px 10px;
      font-size: 16px;
      font-weight: bold;
    }

    .widget-title > button {
      background: rgba(255, 255, 255, 0.08);
      color: ${fg};
      border: none;
      border-radius: 8px;
      padding: 4px 12px;
    }

    .widget-title > button:hover {
      background: ${bgHover};
      color: ${accent};
    }

    .widget-dnd {
      margin: 4px 10px;
    }

    .widget-dnd > switch {
      background: rgba(255, 255, 255, 0.15);
      border-radius: 12px;
      border: none;
    }

    .widget-dnd > switch:checked {
      background: ${accent};
    }

    .widget-dnd > switch slider {
      background: ${fg};
      border-radius: 12px;
    }

    .widget-mpris {
      margin: 4px 10px;
      color: ${fg};
    }

    .control-center-list-placeholder,
    .notification-group-headers {
      color: ${fgDim};
    }
  '';
}
