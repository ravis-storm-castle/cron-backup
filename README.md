# cron-backup

Cron-friendly tar backup for webhook payload drops. Reads one TOML file, writes a timestamped archive, keeps the newest N, and refuses to overlap runs.

## Quick start

```sh
install -m 0755 bin/cron-backup /usr/local/bin/cron-backup
/usr/local/bin/cron-backup --config config/backup.toml
```

Crontab:

```cron
17 2 * * * /usr/local/bin/cron-backup --config /etc/cron-backup.toml >> /var/log/cron-backup.log 2>&1
```

Dry run prints resolved settings and exits before tar:

```sh
bin/cron-backup --dry-run
```

## Config

`config/backup.toml`:

```toml
[backup]
name = "webhook-payloads"
source = "/srv/webhook-payloads"
destination = "/var/backups/webhook-payloads"
retain = 7
lock_file = "/tmp/cron-backup.lock"
```

## Flags

| Flag | Meaning |
| --- | --- |
| `-c`, `--config PATH` | TOML file to load. Default: `config/backup.toml`. |
| `--dry-run` | Print resolved values, then exit 0. |
| `-h`, `--help` | Print usage and exit 0. |

## Exit codes

| Code | Meaning |
| --- | --- |
| 0 | Archive written, dry run completed, or help shown. |
| 1 | Bad config, missing command, lock held, tar failure. |

## Output

The script writes `NAME-YYYYMMDDTHHMMSSZ.tar.gz` under `destination`. It stores the source directory's basename as the archive root.

```text
2026-02-14T02:17:01Z archiving /srv/webhook-payloads
2026-02-14T02:17:02Z wrote /var/backups/webhook-payloads/webhook-payloads-20260214T021701Z.tar.gz
2026-02-14T02:17:02Z pruned 1 archive
```

The lock uses `LOCK_FILE.d` as the atomic directory and `LOCK_FILE` for the PID. A stale PID is removed; a live PID aborts the run.

## Tests

```sh
tests/run-tests.sh
```

Tests need bash, tar, find, and coreutils. No network access.
