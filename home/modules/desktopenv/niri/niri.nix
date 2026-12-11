{
  config,
  lib,
  pkgs,
  ...
}:
let
  spawn = args: { spawn = args; };

  workspaces = [
    1
    2
    3
    4
    5
    6
    7
    8
    9
    10
  ];
  key = n: toString (if n == 10 then 0 else n);
  # Not purely numeric: niri's CLI treats an all-digit workspace reference as an index, not a name.
  wsName = n: "ws${toString n}";

  # Fixed, global workspaces (bspwm-style). Named workspaces always exist, and
  # are targeted by name, so Mod+N goes to workspace N on whichever monitor holds it.
  # Keys are zero-padded so declaration order is numeric.
  namedWorkspaces = builtins.listToAttrs (
    map (n: {
      name = (if n < 10 then "0" else "") + toString n;
      value.name = wsName n;
    }) workspaces
  );

  workspaceBinds = builtins.listToAttrs (
    builtins.concatMap (n: [
      {
        name = "Mod+${key n}";
        value.action.focus-workspace = wsName n;
      }
      {
        name = "Mod+Shift+${key n}";
        value.action.move-column-to-workspace = wsName n;
      }
    ]) workspaces
  );

  # Monitors, leftmost first. Each entry is a case-insensitive substring matched against
  # "<make> <model> <serial> <connector>" (see `niri msg outputs`), so "eDP" is any laptop panel.
  # Monitors not listed here (meeting rooms, etc.) go after all listed ones, ordered by connector name.
  monitorOrder = [
    "eDP"
    "AG352UCG"
    "CU34G4ZCA"
    "PHL 346B1C"
    "P27h-20"
  ];

  # Cycles focus through every window on the focused workspace: tiled windows left to right,
  # then floating ones, wrapping around. niri's own focus actions keep the two layers separate.
  cycleWindows = pkgs.writeShellApplication {
    name = "niri-cycle-windows";
    runtimeInputs = [
      pkgs.niri
      pkgs.jq
    ];
    text = ''
      step=''${1:-1}
      ws=$(niri msg --json workspaces | jq '.[] | select(.is_focused) | .id')
      target=$(niri msg --json windows | jq --argjson ws "$ws" --argjson step "$step" '
        [.[] | select(.workspace_id == $ws)]
        | (map(select(.is_floating | not)) | sort_by(.layout.pos_in_scrolling_layout))
          + (map(select(.is_floating)) | sort_by(.id)) as $all
        | ($all | length) as $n
        | if $n == 0 then empty else
            ($all | map(.is_focused) | index(true)) as $i
            | $all[if $i == null then 0 else ($i + $step + $n) % $n end].id
          end')
      [ -n "$target" ] && niri msg action focus-window --id "$target"
    '';
  };

  # Lays monitors out left to right in `monitorOrder` (positions are derived from each monitor's
  # logical width, so nothing hardcodes coordinates), then places workspaces by that order:
  # 1-2 -> leftmost, 3-4 -> next, 5-10 -> next; with fewer monitors the missing slots bubble left
  # onto the last available monitor. Works with unknown monitors, so hotplugging is fine.
  workspaceLayout = pkgs.writeShellApplication {
    name = "niri-workspace-layout";
    runtimeInputs = [
      pkgs.niri
      pkgs.jq
      pkgs.coreutils
    ];
    text = ''
      priority=${pkgs.lib.escapeShellArg (builtins.toJSON monitorOrder)}

      # Outputs in left-to-right order with their target x (cx/cy = current position).
      layout_json() {
        niri msg --json outputs | jq -c --argjson pri "$priority" '
          [.[] | select(.logical != null)
            | ("\(.make) \(.model) \(.serial // "") \(.name)" | ascii_downcase) as $id
            | { name, cx: .logical.x, cy: .logical.y, w: .logical.width,
                rank: ([$pri | to_entries[] | . as $e | select($id | contains($e.value | ascii_downcase)) | $e.key] | first // 1000) }]
          | sort_by(.rank, .name)
          | reduce .[] as $m ({x: 0, out: []}; .out += [$m + {x: .x}] | .x += $m.w)
          | .out'
      }

      apply() {
        local layout outs desired ws out idx i x mismatch tries=0

        # Fix output positions. niri resolves overlaps by bumping the output being moved (and may
        # shove others), so moving straight into an occupied slot fails. Park the misplaced outputs
        # far off to the side first, then place them in their (disjoint) slots, left to right.
        # Re-check afterwards in case niri shuffled something anyway.
        while :; do
          layout=$(layout_json)
          [ "$(jq 'length' <<<"$layout")" -gt 0 ] || return 0
          mismatch=$(jq -r '.[] | select(.cx != .x or .cy != 0) | "\(.name) \(.x)"' <<<"$layout")
          [ -n "$mismatch" ] || break
          tries=$((tries + 1))
          [ "$tries" -le 3 ] || break

          i=0
          while read -r out x; do
            niri msg output "$out" position set $((30000 + i * 10000)) 0 || true
            i=$((i + 1))
          done <<<"$mismatch"
          while read -r out x; do
            niri msg output "$out" position set "$x" 0 || true
          done <<<"$mismatch"
        done

        outs=$(jq -c 'map(.name)' <<<"$layout")

        # "<workspace> <output>" for workspaces 1..10
        desired=$(jq -r -n --argjson o "$outs" '
          range(1; 11) as $w
          | (if $w <= 2 then 0 elif $w <= 4 then 1 else 2 end) as $s
          | "ws\($w) \($o[[$s, ($o | length) - 1] | min])"')

        declare -A cur_out=()
        while read -r ws out; do cur_out[$ws]=$out; done < <(
          niri msg --json workspaces | jq -r '.[] | select(.name != null) | "\(.name) \(.output)"')

        while read -r ws out; do
          if [ "''${cur_out[$ws]:-}" != "$out" ]; then
            niri msg action move-workspace-to-monitor --reference "$ws" "$out" || true
          fi
        done <<<"$desired"

        # Keep each monitor's workspaces in numeric order.
        declare -A cur_idx=()
        while read -r ws idx; do cur_idx[$ws]=$idx; done < <(
          niri msg --json workspaces | jq -r '.[] | select(.name != null) | "\(.name) \(.idx)"')

        while read -r out; do
          i=0
          while read -r ws; do
            i=$((i + 1))
            if [ "''${cur_idx[$ws]:-}" != "$i" ]; then
              niri msg action move-workspace-to-index --reference "$ws" "$i" || true
            fi
          done < <(awk -v o="$out" '$2 == o { print $1 }' <<<"$desired")
        done < <(jq -r '.[]' <<<"$outs")
      }

      apply
      # Re-apply on workspace changes. apply is idempotent, so its own moves settle quickly.
      # Also re-apply every 10 s of quiet as a safety net: a monitor plugged in during sleep or
      # while niri is starting may rearrange outputs without a WorkspacesChanged event.
      niri msg --json event-stream | while :; do
        if read -r -t 10 line; then
          case $line in
            *WorkspacesChanged*)
              while read -r -t 0.5 _; do :; done
              apply
              ;;
          esac
        elif [ $? -gt 128 ]; then
          apply
        else
          break
        fi
      done
    '';
  };

  # Don't stack lockers if idle/sleep/keybind fire together.
  lock = "pidof hyprlock || ${pkgs.hyprlock}/bin/hyprlock";

  # Idle blanking for a host whose external monitors reset their KVM/USB hub when the video
  # signal drops (see idle.externalMonitorsDim). With any of those monitors connected: laptop
  # panel backlight off + each connected monitor's brightness to 0 over DDC/CI, so the signal
  # stays up. With none connected: plain DPMS off.
  idleBlank =
    models:
    pkgs.writeShellApplication {
      name = "niri-idle-blank";
      runtimeInputs = [
        pkgs.niri
        pkgs.brightnessctl
        pkgs.ddcutil
        pkgs.gnugrep
      ];
      text = ''
        models=(${lib.escapeShellArgs models})

        # capture first: with pipefail, grep -q exiting early could SIGPIPE niri and fail the check
        outputs=$(niri msg outputs)
        present=()
        for m in "''${models[@]}"; do
          if grep -qF -- "$m" <<<"$outputs"; then present+=("$m"); fi
        done

        state_dir=''${XDG_RUNTIME_DIR:-/tmp}/niri-idle-blank
        mkdir -p "$state_dir"

        # Brightness AND contrast to 0: some panels (the Philips 346B1C) ignore brightness alone.
        # The current values are saved first so waking restores them exactly.
        blank() {
          local m=$1 f vals b c
          f="$state_dir/$m"
          if [ ! -e "$f" ]; then
            vals=$(ddcutil --model "$m" --brief getvcp 10 12 2>/dev/null || true)
            b=$(awk '$2 == "10" { print $4 }' <<<"$vals")
            c=$(awk '$2 == "12" { print $4 }' <<<"$vals")
            # never save an already-blanked state (e.g. after an interrupted run)
            if [ "''${b:-0}" -gt 0 ] && [ "''${c:-0}" -gt 0 ]; then echo "$b $c" >"$f"; fi
          fi
          ddcutil --model "$m" --noverify setvcp 10 0 12 0 || true
        }

        unblank() {
          local m=$1 f b c
          f="$state_dir/$m"
          if [ -r "$f" ] && read -r b c <"$f"; then
            ddcutil --model "$m" --noverify setvcp 10 "$b" 12 "$c" || true
            rm -f "$f"
          else
            ddcutil --model "$m" --noverify setvcp 10 100 || true
          fi
        }

        # monitors one after the other: parallel ddcutil calls fight over the I2C bus locks
        case "$1" in
          off)
            if [ "''${#present[@]}" -gt 0 ]; then
              brightnessctl set 0
              for m in "''${present[@]}"; do blank "$m"; done
            else
              niri msg action power-off-monitors
            fi
            ;;
          on)
            niri msg action power-on-monitors
            brightnessctl -r
            for m in "''${present[@]}"; do unblank "$m"; done
            ;;
        esac
      '';
    };

  volume = delta: [
    "wpctl"
    "set-volume"
    "-l"
    "1.0"
    "@DEFAULT_AUDIO_SINK@"
    delta
  ];
in
{
  programs.niri.package = pkgs.niri;

  programs.hyprlock.enable = true;

  programs.niri.settings = {
    prefer-no-csd = true;

    animations.workspace-switch.enable = false;

    workspaces = namedWorkspaces;

    screenshot-path = "~/pictures/screenshots/%Y-%m-%d %H-%M-%S.png";

    input = {
      keyboard = {
        xkb = {
          layout = "us";
          variant = "altgr-intl";
        };
        repeat-delay = 300;
        repeat-rate = 50;
      };
      touchpad = {
        tap = true;
        natural-scroll = true;
        click-method = "clickfinger";
        accel-profile = "flat";
        accel-speed = -0.3;
      };
      mouse = {
        accel-profile = "flat";
        accel-speed = -0.3;
      };
    };

    # Keys are output names/descriptions.
    outputs = {
      # niri matches the full "<make> <model> <serial>" as printed by `niri msg outputs`
      # (note the make is "PNP(AOC)", not "AOC"), or the connector name. A name that doesn't
      # match is ignored and the monitor falls back to its preferred 60Hz mode.
      "PNP(AOC) CU34G4ZCA ZS3S7HA000052" = {
        mode = {
          width = 3440;
          height = 1440;
          refresh = 240.001;
        };
        focus-at-startup = true;
      };
      "AOC AG352UCG" = {
        mode = {
          width = 3440;
          height = 1440;
          refresh = 50.0;
        };
      };
      "LG Display 0x0778" = {
        mode = {
          width = 2880;
          height = 1800;
          refresh = 60.0;
        };
        scale = 2;
      };
    };

    layout = {
      gaps = 10;
      border = {
        enable = true;
        width = 2;
        active.gradient = {
          from = "#00ffff";
          to = "#00ff7f";
          angle = 45;
        };
        inactive.color = "#595959";
      };
      focus-ring.enable = false;
    };

    cursor = {
      theme = "Nordzy-cursors";
      size = 28;
    };

    environment = {
      NIXOS_OZONE_WL = "1";
      QT_QPA_PLATFORM = "wayland";
    };

    spawn-at-startup = [
      {
        argv = [
          "${pkgs.waybar}/bin/waybar"
          "-c"
          "${config.xdg.configHome}/waybar/niri.jsonc"
          "-s"
          "${config.xdg.configHome}/waybar/niri.css"
        ];
      }
      {
        argv = [
          "${pkgs.swaybg}/bin/swaybg"
          "-c"
          "#101010"
        ];
      }
      { argv = [ "${pkgs.swaynotificationcenter}/bin/swaync" ]; }
      { argv = [ "${workspaceLayout}/bin/niri-workspace-layout" ]; }
      {
        argv = [
          "${pkgs.swayidle}/bin/swayidle"
          "-w"
          "timeout"
          "150"
          "brightnessctl -s set 10"
          "resume"
          "brightnessctl -r"
          "timeout"
          "300"
          "(${lock}) &"
        ]
        # power-off-monitors drops the video signal, which makes a monitor with a built-in
        # KVM/USB hub reset all its USB devices (keyboard dead for seconds on wake).
        # Hosts with such monitors set idle.externalMonitorsDim to blank them over DDC instead.
        ++ (
          if config.idle.externalMonitorsDim != [ ] then
            [
              "timeout"
              "330"
              "${idleBlank config.idle.externalMonitorsDim}/bin/niri-idle-blank off"
              "resume"
              "${idleBlank config.idle.externalMonitorsDim}/bin/niri-idle-blank on"
            ]
          else
            [
              "timeout"
              "330"
              "niri msg action power-off-monitors"
              "resume"
              "niri msg action power-on-monitors"
            ]
        )
        ++ [
          "before-sleep"
          lock
        ];
      }
    ];

    binds = {
      "Mod+F1" = {
        action.show-hotkey-overlay = [ ];
        hotkey-overlay.title = "Show important hotkeys";
      };
      "Mod+Return" = {
        action = spawn [ "alacritty" ];
        hotkey-overlay.title = "Open terminal";
      };
      "Mod+W" = {
        action.close-window = [ ];
        hotkey-overlay.title = "Close window";
      };
      "Mod+E" = {
        action = spawn [ "dolphin" ];
        hotkey-overlay.title = "File manager";
      };
      "Mod+Space" = {
        action = spawn [
          "rofi"
          "-theme"
          "gruvbox-dark.rasi"
          "-show"
          "combi"
          "-modes"
          "combi"
        ];
        hotkey-overlay.title = "App launcher";
      };
      "Mod+S".action.toggle-window-floating = [ ];
      "Mod+F".action.fullscreen-window = [ ];
      "Mod+M".action.maximize-column = [ ];
      "Mod+R".action.switch-preset-column-width = [ ];
      "Mod+Minus".action.set-column-width = "-10%";
      "Mod+Equal".action.set-column-width = "+10%";

      "Mod+Left".action.focus-column-left = [ ];
      "Mod+Right".action.focus-column-right = [ ];
      "Mod+Up".action.focus-window-up = [ ];
      "Mod+Down".action.focus-window-down = [ ];
      "Mod+Tab" = {
        action = spawn [
          "${cycleWindows}/bin/niri-cycle-windows"
          "1"
        ];
        hotkey-overlay.title = "Focus next window";
      };
      "Mod+Shift+Tab" = {
        action = spawn [
          "${cycleWindows}/bin/niri-cycle-windows"
          "-1"
        ];
        hotkey-overlay.title = "Focus previous window";
      };

      # vim-style focus, alongside the arrow keys
      "Mod+H".action.focus-column-left = [ ];
      "Mod+J".action.focus-window-down = [ ];
      "Mod+K".action.focus-window-up = [ ];
      "Mod+L".action.focus-column-right = [ ];
      "Mod+Shift+H".action.move-column-left = [ ];
      "Mod+Shift+L".action.move-column-right = [ ];

      "Mod+Shift+Left".action.move-column-left = [ ];
      "Mod+Shift+Right".action.move-column-right = [ ];

      "Mod+WheelScrollDown" = {
        action.focus-column-right = [ ];
        cooldown-ms = 150;
      };
      "Mod+WheelScrollUp" = {
        action.focus-column-left = [ ];
        cooldown-ms = 150;
      };

      "Mod+N" = {
        action = spawn [
          "swaync-client"
          "-t"
          "-sw"
        ];
        hotkey-overlay.title = "Toggle notification center";
      };
      "Mod+Shift+N" = {
        action = spawn [
          "swaync-client"
          "-d"
          "-sw"
        ];
        hotkey-overlay.title = "Toggle do-not-disturb";
      };

      "Mod+Shift+S".action.screenshot = [ ];
      "Print".action.screenshot = [ ];

      "Mod+Alt+L" = {
        action = spawn [
          "sh"
          "-c"
          "wpctl set-mute @DEFAULT_AUDIO_SINK@ 1; ${lock}"
        ];
        hotkey-overlay.title = "Lock screen";
      };
      "Mod+Alt+Escape" = {
        action.quit = [ ];
        hotkey-overlay.title = "Quit niri";
      };

      "XF86AudioRaiseVolume" = {
        action = spawn (volume "5%+");
        allow-when-locked = true;
      };
      "XF86AudioLowerVolume" = {
        action = spawn (volume "5%-");
        allow-when-locked = true;
      };
      "XF86AudioMute" = {
        action = spawn [
          "wpctl"
          "set-mute"
          "@DEFAULT_AUDIO_SINK@"
          "toggle"
        ];
        allow-when-locked = true;
      };
      "XF86AudioMicMute" = {
        action = spawn [
          "wpctl"
          "set-mute"
          "@DEFAULT_AUDIO_SOURCE@"
          "toggle"
        ];
        allow-when-locked = true;
      };
      "XF86AudioPlay".action = spawn [
        "playerctl"
        "play-pause"
      ];
      "XF86AudioNext".action = spawn [
        "playerctl"
        "next"
      ];
      "XF86AudioPrev".action = spawn [
        "playerctl"
        "previous"
      ];
      "XF86MonBrightnessUp" = {
        action = spawn [
          "brightnessctl"
          "set"
          "5%+"
        ];
        allow-when-locked = true;
      };
      "XF86MonBrightnessDown" = {
        action = spawn [
          "brightnessctl"
          "set"
          "5%-"
        ];
        allow-when-locked = true;
      };
    }
    // workspaceBinds;
  };
}
