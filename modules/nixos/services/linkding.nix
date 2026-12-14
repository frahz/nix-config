{
  self,
  inputs',
  lib,
  config,
  pkgs,
  ...
}:
let
  inherit (lib) mkIf optionalAttrs removeSuffix;
  inherit (self.lib) mkServiceOption mkSecret;

  cfg = config.casa.services.linkding;
  rdomain = config.networking.domain;
  issuer = removeSuffix "/" cfg.oidc.discoveryEndpoint;
  inherit (config.services.linkding) dataDir;
in
{
  options.casa.services.linkding =
    mkServiceOption "linkding" {
      port = 9090;
      domain = "links.${rdomain}";
      oidc.discoveryEndpoint = "https://${config.casa.services.pocket-id.domain}";
    }
    // {
      enableSnapshots = lib.mkEnableOption "server-side bookmark snapshots";
    };

  config = mkIf cfg.enable {
    casa.backup.jobs.linkding = {
      paths = [ dataDir ];
      exclude = [
        "${dataDir}/db.sqlite3"
        "${dataDir}/db.sqlite3-*"
        "${dataDir}/tasks.sqlite3"
        "${dataDir}/tasks.sqlite3-*"
      ];
      # Restore staged db.sqlite3 and tasks.sqlite3 (if present) to dataDir.
      # Verify by opening a saved snapshot.
      prepare = ''
        cd -- "$BACKUP_STAGING"
        ${lib.getExe pkgs.sqlite} -batch -readonly -cmd '.timeout 30000' \
          ${lib.escapeShellArg "${dataDir}/db.sqlite3"} '.backup db.sqlite3'
        if [ -f ${lib.escapeShellArg "${dataDir}/tasks.sqlite3"} ]; then
          ${lib.getExe pkgs.sqlite} -batch -readonly -cmd '.timeout 30000' \
            ${lib.escapeShellArg "${dataDir}/tasks.sqlite3"} '.backup tasks.sqlite3'
        fi
      '';
    };

    sops.secrets.linkding = mkSecret {
      file = "linkding";
      key = "env";
    };

    services.linkding = {
      enable = true;
      address = cfg.host;
      inherit (cfg) port;
      dataDir = "${cfg.storagePath}/linkding";
      environmentFile = config.sops.secrets.linkding.path;
      settings = {
        TZ = config.time.timeZone;
        LD_ENABLE_OIDC = "True";
        LD_DISABLE_LOGIN_FORM = "True";
        LD_CSRF_TRUSTED_ORIGINS = "https://${cfg.domain}";

        # Let Django generate HTTPS callback URLs behind Caddy.
        UWSGI_ROUTE_IF = "equal:\${HTTP_X_FORWARDED_PROTO};https addvar:HTTPS=on";

        OIDC_OP_AUTHORIZATION_ENDPOINT = "${issuer}/authorize";
        OIDC_OP_TOKEN_ENDPOINT = "${issuer}/api/oidc/token";
        OIDC_OP_USER_ENDPOINT = "${issuer}/api/oidc/userinfo";
        OIDC_OP_JWKS_ENDPOINT = "${issuer}/.well-known/jwks.json";
      }
      // optionalAttrs (cfg.oidc.clientId != "") {
        OIDC_RP_CLIENT_ID = cfg.oidc.clientId;
      }
      // optionalAttrs cfg.enableSnapshots {
        LD_ENABLE_SNAPSHOTS = "True";
        LD_SINGLEFILE_PATH = lib.getExe inputs'.paquetes.packages.single-file-cli;
        # Clear the default arguments for the Docker image's bundled extension.
        LD_SINGLEFILE_UBLOCK_OPTIONS = "";
        LD_SINGLEFILE_OPTIONS = "--browser-headless --browser-executable-path=${lib.getExe pkgs.chromium}";
      };
    };

    services.caddy.virtualHosts.${cfg.domain} = {
      extraConfig = ''
        reverse_proxy http://${cfg.host}:${toString cfg.port}
      '';
    };
  };
}
