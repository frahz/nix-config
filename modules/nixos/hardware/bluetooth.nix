{
  lib,
  config,
  ...
}:
let
  inherit (lib.modules) mkIf;
  inherit (lib.options) mkEnableOption mkOption;
  inherit (lib.types) bool;

  sys = config.casa.system;
in
{
  options.casa = {
    hardware.capabilities.bluetooth = mkOption {
      type = bool;
      default = true;
      description = "Whether or not the system has bluetooth support";
    };
    system.bluetooth = {
      enable = mkEnableOption "Bluetooth support";
      experimental = mkEnableOption "Enable experimental features in Bluez";
    };
  };

  config = mkIf sys.bluetooth.enable {
    hardware.bluetooth = {
      enable = true;
      settings = {
        General = {
          Experimental = sys.bluetooth.experimental;
        };
      };
    };
  };
}
