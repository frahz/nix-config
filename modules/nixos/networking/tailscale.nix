{
  lib,
  pkgs,
  config,
  utils,
  ...
}:
let
  inherit (lib) mkIf mkOption mkEnableOption;
  inherit (lib.types) bool nullOr path;

  cfg = config.casa.networking.tailscale;
  lanInterface = config.casa.networking.interfaces."10-lan" or "";
  lanDevice = "sys-subsystem-net-devices-${utils.escapeSystemdPath lanInterface}.device";
in
{
  options.casa.networking.tailscale = {
    enable = mkEnableOption "Enable tailscale services" // {
      default = true;
    };
    isClient = mkOption {
      type = bool;
      default = false;
      description = ''
        Whether the target host should utilize Tailscale client features
      '';
    };
    authKeyFile = mkOption {
      type = nullOr path;
      default = null;
      description = "A file containing the Tailscale authentication key";
    };
    exitNode = {
      enable = mkEnableOption "Enable use as exit node";
    };
  };

  config = mkIf cfg.enable {
    networking.firewall.trustedInterfaces = [ config.services.tailscale.interfaceName ];

    services.tailscale = {
      enable = true;
      package = pkgs.tailscale;
      authKeyFile = cfg.authKeyFile;
      extraUpFlags = [
        "--stateful-filtering=false"
        "--operator=frahz"
      ]
      ++ lib.optional cfg.exitNode.enable "--advertise-exit-node";
      # TODO: change this to take actual username
      extraSetFlags = [ "--operator=frahz" ] ++ lib.optional cfg.exitNode.enable "--advertise-exit-node";
      useRoutingFeatures =
        if cfg.exitNode.enable && cfg.isClient then
          "both"
        else if cfg.exitNode.enable then
          "server"
        else
          mkIf cfg.isClient "client";
    };

    systemd.services.tailscale-udp-gro = mkIf (cfg.exitNode.enable && lanInterface != "") {
      description = "Configure UDP receive offload for the Tailscale exit node";
      wantedBy = [ lanDevice ];
      after = [ lanDevice ];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = utils.escapeSystemdExecArgs [
          (lib.getExe pkgs.ethtool)
          "-K"
          lanInterface
          "rx-udp-gro-forwarding"
          "on"
          "rx-gro-list"
          "off"
        ];
      };
    };
  };
}
