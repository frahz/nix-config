{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib.lists) singleton;
  cfg = config.casa.profiles.graphical;
  afterNoctalia = lib.optional config.casa.programs.noctalia.enable "noctalia.service";
in
{
  config = lib.mkIf cfg.enable {
    hjem.users.frahz = {
      extraDependencies = builtins.attrValues {
        inherit (pkgs) tailscale udiskie;
      };

      xdg.config.files."udiskie/config.yml" = {
        generator = (pkgs.formats.yaml { }).generate "udiskie-config.yml";
        value.program_options = {
          automount = true;
          notify = true;
          tray = false;
        };
      };

      systemd.services = {
        tailscale-systray = {
          description = "Official Tailscale systray application for Linux";
          wantedBy = singleton "graphical-session.target";
          partOf = singleton "graphical-session.target";
          after = singleton "graphical-session.target" ++ afterNoctalia;
          serviceConfig.ExecStart = "${lib.getExe pkgs.tailscale} systray";
        };
        udiskie = {
          description = "udiskie mount daemon";
          wantedBy = singleton "graphical-session.target";
          partOf = singleton "graphical-session.target";
          after = singleton "graphical-session.target";
          serviceConfig.ExecStart = lib.getExe pkgs.udiskie;
        };
      };
    };
  };
}
