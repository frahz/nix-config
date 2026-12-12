{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (config.casa.profiles) development graphical;
in
{
  config = lib.mkMerge [
    (lib.mkIf development.enable {
      hjem.users.frahz.packages = builtins.attrValues {
        inherit (pkgs) codex pi-coding-agent;
      };
    })
    (lib.mkIf graphical.enable {
      environment.sessionVariables.PASEO_HOME = "$HOME/.local/state/paseo";
      hjem.users.frahz.packages = [ pkgs.paseo-desktop ];
    })
  ];
}
