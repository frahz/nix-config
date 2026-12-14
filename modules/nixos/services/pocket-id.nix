{
  self,
  lib,
  config,
  pkgs,
  ...
}:
let
  inherit (lib) mkIf;
  inherit (self.lib) mkServiceOption mkSecret;

  cfg = config.casa.services.pocket-id;
  rdomain = config.networking.domain;
  inherit (config.services.pocket-id) dataDir;
in
{
  options.casa.services.pocket-id = mkServiceOption "pocket-id" {
    port = 9018;
    domain = "id.${rdomain}";
  };

  config = mkIf cfg.enable {
    casa.backup.jobs.pocket-id = {
      paths = [ dataDir ];
      exclude = [
        "${dataDir}/data/pocket-id.db"
        "${dataDir}/data/pocket-id.db-*"
        "${dataDir}/data/GeoLite2-City.mmdb"
      ];
      # Restore staged pocket-id.db to dataDir/data/ with the original encryption key.
      # Verify that users and OIDC clients are readable.
      prepare = ''
        cd -- "$BACKUP_STAGING"
        ${lib.getExe pkgs.sqlite} -batch -readonly -cmd '.timeout 30000' \
          ${lib.escapeShellArg "${dataDir}/data/pocket-id.db"} '.backup pocket-id.db'
      '';
    };

    sops.secrets.pocket-id-encryption-key = mkSecret {
      file = "pocket-id";
      key = "encryption-key";
    };

    services.pocket-id = {
      enable = true;
      dataDir = "${cfg.storagePath}/pocket-id";
      credentials = {
        ENCRYPTION_KEY = config.sops.secrets.pocket-id-encryption-key.path;
      };
      settings = {
        ANALYTICS_DISABLED = true;
        APP_URL = "https://${cfg.domain}";
        HOST = cfg.host;
        PORT = cfg.port;
        TRUST_PROXY = true;
      };
    };

    services.caddy.virtualHosts.${cfg.domain} = {
      extraConfig = ''
        reverse_proxy http://${cfg.host}:${toString cfg.port}
      '';
    };
  };
}
