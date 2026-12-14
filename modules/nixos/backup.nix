{
  config,
  lib,
  pkgs,
  self,
  ...
}:
let
  inherit (lib)
    mkEnableOption
    mkIf
    mkOption
    types
    ;
  inherit (self.lib) mkSecret;

  cfg = config.casa.backup;
  jobs = lib.filterAttrs (_: job: job.enable) cfg.jobs;
  stagingPath = name: "/var/cache/restic-backups-${name}/staging";
in
{
  options.casa.backup = {
    enable = mkEnableOption "off-host backups with Restic";

    repository = mkOption {
      type = types.str;
      default = "s3:https://s3.us-west-004.backblazeb2.com/frahz-backups";
      description = "Shared Restic bucket URL. Each job appends the hostname and job name.";
    };

    onFailure = mkOption {
      type = types.listOf types.str;
      default = [ ];
      description = "Systemd units to start when a backup fails.";
    };

    jobs = mkOption {
      default = { };
      description = "Service backup jobs that can be enabled on each host.";
      type = types.attrsOf (
        types.submodule {
          options = {
            enable = mkEnableOption "this backup job";

            paths = mkOption {
              type = types.listOf types.str;
              default = [ ];
              description = "Paths to include in the snapshot.";
            };

            exclude = mkOption {
              type = types.listOf types.str;
              default = [ ];
              description = "Restic exclude patterns for this job.";
            };

            prepare = mkOption {
              type = types.lines;
              default = "";
              description = "Shell commands that write backup files to BACKUP_STAGING before the snapshot.";
            };
          };
        }
      );
    };
  };

  config = mkIf cfg.enable {
    assertions = lib.mapAttrsToList (name: job: {
      assertion = job.paths != [ ] || job.prepare != "";
      message = "Backup job ${name} needs paths or a preparation script.";
    }) jobs;

    sops.secrets = {
      restic-environment = mkSecret {
        file = "backups";
        key = "env";
      };
      restic-password.sopsFile = "${self}/secrets/${config.networking.hostName}.yaml";
    };

    services.restic.backups = lib.mapAttrs (
      name: job:
      {
        inherit (job) exclude;
        environmentFile = config.sops.secrets.restic-environment.path;
        passwordFile = config.sops.secrets.restic-password.path;
        repository = "${lib.removeSuffix "/" cfg.repository}/${config.networking.hostName}/${name}";
        paths = job.paths ++ lib.optional (job.prepare != "") (stagingPath name);

        timerConfig = {
          OnCalendar = "daily";
          Persistent = true;
          RandomizedDelaySec = "45m";
        };

        pruneOpts = [
          "--group-by=host"
          "--keep-daily=7"
          "--keep-weekly=4"
          "--keep-monthly=6"
        ];
      }
      // lib.optionalAttrs (job.prepare != "") {
        backupPrepareCommand = ''
          #!${pkgs.runtimeShell}
          set -eu
          umask 077
          export BACKUP_STAGING=${lib.escapeShellArg (stagingPath name)}
          rm -rf -- "$BACKUP_STAGING"
          mkdir -- "$BACKUP_STAGING"
          ${job.prepare}
        '';

        backupCleanupCommand = ''
          #!${pkgs.runtimeShell}
          rm -rf -- ${lib.escapeShellArg (stagingPath name)}
        '';
      }
    ) jobs;

    systemd.services = lib.mapAttrs' (
      name: job:
      lib.nameValuePair "restic-backups-${name}" {
        inherit (cfg) onFailure;
        unitConfig.RequiresMountsFor = job.paths;
        serviceConfig.UMask = "0077";
      }
    ) jobs;
  };
}
