{
  self,
  lib,
  config,
  ...
}:
let
  inherit (lib) mkIf;
  inherit (self.lib) mkServiceOption mkSecret;

  cfg = config.casa.services.kavita;
  inherit (config.casa.profiles.server) storage;

  rdomain = config.networking.domain;
in
{
  options.casa.services.kavita = mkServiceOption "kavita" {
    port = 5000;
    domain = "kavita.${rdomain}";
  };

  config = mkIf cfg.enable {
    sops.secrets.kavita = mkSecret {
      file = "kavita";
      key = "token";
    };

    users.users.kavita.extraGroups = [ "media" ];

    services.kavita = {
      enable = true;
      dataDir = "${storage}/containers/kavita";
      credentials.token_key = config.sops.secrets.kavita.path;
      settings = {
        TokenKey = "@token_key@";
        Port = cfg.port;
        IpAddresses = cfg.host;
      };
    };

    services.caddy.virtualHosts.${cfg.domain} = {
      extraConfig = ''
        reverse_proxy http://${cfg.host}:${toString cfg.port}
      '';
    };
  };
}
