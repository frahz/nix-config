{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib) mkDefault mkIf;
  inherit (lib.lists) singleton;
in
{
  services.oo7.enable = config.casa.profiles.graphical.enable;

  xdg.portal = {
    enable = mkDefault config.casa.profiles.graphical.enable;
    xdgOpenUsePortal = true;

    config.common = {
      default = [
        "hyprland"
        "gtk"
      ];
      "org.freedesktop.impl.portal.Secret" = mkIf config.services.oo7.enable (singleton "oo7-portal");
    };

    extraPortals = singleton pkgs.xdg-desktop-portal-gtk;
  };
}
