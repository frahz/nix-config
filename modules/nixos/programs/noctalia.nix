{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.casa.programs.noctalia;

  settings = {
    theme = {
      mode = "dark";
      source = "builtin";
      builtin = "Catppuccin";
    };

    shell = {
      font_family = "Berkeley Mono";
      launch_apps_as_systemd_services = true;
      clipboard_enabled = false;

      launcher = {
        categories = false;
        layout = "simple";
      };

      panel = {
        # Floating panels keep their own fill over the transparent bar.
        transparency_mode = "solid";
        borders = false;
        floating_offset = 8;
        control_center_placement = "floating";
        control_center_position = "auto";
        open_near_click_control_center = false;
        wallpaper_placement = "floating";
        session_placement = "floating";
      };
    };

    wallpaper.enabled = true;

    lockscreen_widgets = {
      enabled = true;
      widget = {
        date = {
          type = "clock";
          output = "HDMI-A-1";
          cx = 1280.0;
          cy = 80.0;
          box_width = 480.0;
          box_height = 32.0;
          settings = {
            format = "{:%A, %B %-d}";
            font_family = "Noto Sans";
            color = "on_surface_variant";
            background = false;
            center_text = true;
          };
        };

        clock = {
          type = "clock";
          output = "HDMI-A-1";
          cx = 1280.0;
          cy = 186.0;
          box_width = 420.0;
          box_height = 172.0;
          settings = {
            format = "{:%-I:%M}";
            font_family = "Noto Serif Display";
            color = "secondary";
            background = false;
            center_text = true;
          };
        };
      };
    };

    bar.main = {
      position = "top";
      thickness = 30;
      background_opacity = 0.0;
      compositor_blur = false;
      shadow = false;
      margin_edge = 10;
      margin_ends = 8;
      padding = 0;
      widget_spacing = 12;
      font_weight = 500;

      capsule = true;
      capsule_fill = "surface";
      capsule_border = "#00000099";
      capsule_border_width = 1.0;
      capsule_radius = 5;
      capsule_thickness = 1.0;
      capsule_padding = 6;

      start = [ "workspaces" ];
      center = [ "media" ];
      end = [
        "tray"
        "group:status"
        "clock"
      ];
      capsule_group = [
        {
          id = "status";
          fill = "surface";
          border = "#00000099";
          border_width = 1.0;
          padding = 6;
          members = [
            "network"
            "bluetooth"
            "volume"
            "notifications"
            "control-center"
          ];
        }
      ];
    };

    widget.active_window = {
      display = "text_only";
      color = "on_surface_variant";
    };

    widget.clock.format = "{:%I:%M %p} · {:%a, %b %d}";
    widget.media.hide_when_no_media = true;
    widget.tray.hide_passive = false;

    widget.network = {
      show_label = false;
      vpn_status = "hidden";
    };
    widget.bluetooth.show_label = false;
    widget.volume.show_label = false;
    widget.control-center.glyph = "noctalia";

    widget.workspaces = {
      style = "minimal";
      label_source = "name";
      focused_color = "primary";
      occupied_color = "#F2F0E5";
      empty_color = "on_surface_variant";
    };

    idle.behavior = {
      lock = {
        enabled = true;
        action = "lock";
        timeout = 1400;
      };
      screen-off = {
        enabled = true;
        action = "screen_off";
        timeout = 1600;
      };
      suspend = {
        action = "lock_and_suspend";
        timeout = 2800;
      };
    };
  };
in
{
  options.casa.programs.noctalia.enable = lib.mkEnableOption "the Noctalia desktop shell";

  config = lib.mkIf cfg.enable {
    services = {
      upower.enable = lib.mkDefault true;
      power-profiles-daemon.enable = lib.mkDefault (!config.services.tuned.enable);
    };

    hjem = {
      extraModules = [ inputs.noctalia.hjemModules.default ];

      users.frahz = {
        programs.noctalia = {
          enable = true;
          package = pkgs.noctalia;
          systemd.enable = true;
          inherit settings;
        };

        systemd.services.noctalia.unitConfig.ConditionEnvironment = "WAYLAND_DISPLAY";
      };
    };
  };
}
