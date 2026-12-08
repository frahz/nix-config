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
      hjem.users.frahz.packages = [ pkgs.paseo-desktop ];
    })
  ];
}
