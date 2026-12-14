# Hosts

## Systems

| Host Name  | Description                                                                                                              | Status        |
| ---------- | ------------------------------------------------------------------------------------------------------------------------ | ------------- |
| `inari`    | Main server for media and bulk storage.                                                                                  | ✅ Active     |
| `chibi`    | Mini server for AdGuard Home, Caddy, Forgejo, Home Assistant, Immich, Navidrome, and Miniflux.                           | ✅ Active     |
| `shintaku` | ARM64 Oracle Cloud server for Linkding bookmarks and Pocket ID authentication.                                           | ✅ Active     |
| `anmoku`   | Mini PC for experimenting with a NixOS desktop running Hyprland.                                                         | ✅ Active     |
| `desktop`  | NixOS under WSL for development.                                                                                         | ✅ Active     |
| `kaze`     | M1 MacBook Air running nix-darwin.                                                                                       | ✅ Active     |
| `yanai`    | Former main server. Its services moved to `inari`. (Wasn't NixOS.)                                                       | Discontinued  |
| `kumo`     | Former [DigitalOcean](https://www.digitalocean.com/) VPS. Its Discord bot and RSS feed moved to `chibi`. (Wasn't NixOS.) | Discontinued  |

## Backups

The [shared backup module](../modules/nixos/backup.nix) runs each enabled job
daily. Each job has its own Restic repository on Backblaze B2 at
`s3:https://s3.us-west-004.backblazeb2.com/frahz-backups/<hostname>/<job>`.

### Enable backups on a host

Service modules define what to back up. Set `casa.backup.enable = true;` on
the host and enable each job with `casa.backup.jobs.<job>.enable = true;`.
Currently, only [`shintaku`](shintaku/default.nix) enables backups, with jobs
for [Linkding](../modules/nixos/services/linkding.nix) and
[Pocket ID](../modules/nixos/services/pocket-id.nix).

SOPS installs two secrets under `/run/secrets` for Restic.

- **Shared B2 credentials** — The `env` key in `secrets/services/backups.yaml`
  contains shell assignments for `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`,
  and `AWS_DEFAULT_REGION=us-west-004`. The application key needs permission
  to read, write, and prune all configured repositories.
- **Per-host password** — The `restic-password` key in `secrets/<hostname>.yaml`
  supplies the password for all repositories on that host. Keep a copy somewhere
  accessible if the host is lost.

### Manage a job

On the deployed host, replace `<job>` with the job name, such as `linkding` or
`pocket-id`. NixOS generates a `restic-<job>` command with the repository and
credentials configured. Use the systemd service to run the full backup,
including preparation and pruning.

| Task                                  | Command                                             |
| ------------------------------------- | --------------------------------------------------- |
| Initialize a new repository once      | `sudo restic-<job> init`                            |
| Run a backup on demand                | `sudo systemctl start restic-backups-<job>.service` |
| List snapshots                        | `sudo restic-<job> snapshots`                       |

### Test a restore

Set `job` to the job you want to test and restore into a fresh directory.

```sh
job=linkding
target=$(mktemp -d)
sudo "restic-$job" restore latest --target "$target"
```

Restic recreates the original paths under `$target`. Jobs with a preparation
step also store staged files in `$target/var/cache/restic-backups-$job/staging/`.
For staged SQLite databases, confirm that `PRAGMA integrity_check;` returns `ok`
before following the restore notes in the service module.
