# Read-Only Infrastructure Monitoring

The monitoring suite runs inside the Hermes container and audits configured
hosts over a dedicated unprivileged SSH account. It is **read-only forever**:
it reports findings, never remediates, and never receives write credentials.

## Systems currently covered

- `lp01` — NixOS 27.05 (Axolotl), kernel 6.18.67, generation 122 at onboarding.
  Access: `monitor` system user (see `modules/nixos/optional/monitor.nix`),
  key-only, no sudo/wheel, group `systemd-journal`, restricted authorized key.
  Verified read-only on 2027-01-01: `id` shows only `monitor` and
  `systemd-journal`; `sudo -n true` fails; `/etc` write is denied; `/nix/store`
  is read-only. The same checks passed for `cloud01`, `lxc01` and `lxc02` on
  2027-01-02 (journalctl/systemctl/nixos-rebuild list-generations work; home
  `/var/lib/monitor` persisted and writable).

- `cloud01` — NixOS 26.11 (Zokor), kernel 6.18.67, generation 161.
- `lxc01` — NixOS 26.11, kernel 6.17.13-2-pve, generation 78.
- `lxc02` — NixOS 26.11, kernel 6.17.13-2-pve, generation 64.

The `monitor` user is enrolled on `lp01`, `ws02`, `cloud01`, `hpx360`,
`lxc01`, `lxc02`. `lp01` was verified 2027-01-01. `cloud01`, `lxc01` and
`lxc02` were verified 2027-01-02 and are enabled: they enable Tailscale SSH
(`extraUpFlags --ssh`), so the tailnet SSH policy allows `ssh` as user
`monitor` from the Hermes host (`src` the owner's login, `dst: tag:server`,
action `accept`); their host keys are the Tailscale-managed keys distributed
by the control plane, not the OpenSSH keys committed under
`modules/hosts/<host>/`. `ws02` and `hpx360` are not yet verified or enabled
(offline in the tailnet at the time of the rollout).

## Suite layout (Hermes container)

- Code and inventory: `/opt/data/projects/infra-monitor`
- Inventory: `/opt/data/projects/infra-monitor/inventory.json`
- Cron entry point: `/opt/data/scripts/infra-monitor.sh` → runs the suite and
  prints only the phone digest (empty when healthy).
- Reports (one JSON + one text rendering per run, plus `latest.*`):
  `/opt/data/projects/infra-monitor/reports/`
- Retention: keep last 30 runs (`inventory.json` → `retention.keep_runs`).
- Schedule: Hermes cron job `infra-monitor`, every 30 minutes, delivery to the
  owner's Telegram DM; no-agent watchdog mode (empty stdout sends nothing).

## Checks implemented

| Name | What it does | Alert behaviour |
|------|--------------|-----------------|
| `disk` | `df -T -B1 -P` over SSH; ignores pseudo filesystems (`tmpfs`, `efivarfs`, ...) and groups mounts by backing device. | `WARN` ≥ `warn_percent` (80), `CRIT` ≥ `crit_percent` (90). One finding per filesystem. |
| `services` | `systemctl is-system-running` and failed service units. | `CRIT` for failed service units (aggregated); `WARN` for non-running state without failed units. |
| `nixos` | `nixos-rebuild list-generations --json` and the closure of `/run/current-system`. | `INFO` when the current generation changes (system updated/new store paths); baseline established silently on first run; `INFO` if the store changes without a generation change. |
| `intrusion` | Failed SSH login count since boot (delta) and listening TCP endpoints (set diff). | `WARN` for new failed SSH attempts (delta, counter resets on reboot are silent); `WARN` for newly opened TCP listening endpoints. Per-system `check_options.intrusion.ignore_failed_ssh_delta` suppresses the failed-SSH delta alarm while keeping the metric and listening-port alerts; enabled on `cloud01` (public VPS with continuous internet scans). |
| `cve` | Reads `/run/current-system` closure over SSH and matches installed package name/version against the public Nixpkgs security tracker digest (`nixkeeper/digest-vulnerabilities`). Only published issues with issue status `affected` are considered; version constraints from the tracker suggestions are evaluated. | First run establishes a baseline silently (`OK` finding in report body). A newly appearing affected package/CVE is `CRIT` if high/critical, `WARN` otherwise. An unchanged set is silent; a resolved item is `INFO`. Digest unreachable → `CRIT` check failure. |

Severity levels: `CRIT` / `WARN` / `INFO` reach the phone digest; `OK` lines
stay in the report body only.

## Output contract

- One JSON document per run: stable top-level `findings` and `metrics`;
  non-contract data lives under `details`; a `retention` object reports what
  was kept/removed.
- Text report is a rendering of the JSON, with one section per system.
- Exit codes mean "did it run": `0` = run completed (read the report),
  non-zero = the run genuinely failed. Severity is never an exit code.
- A failed check, missing credential, unreachable host, unknown check name or
  a system with no checks produces a visible `CRIT` finding rather than a
  silent skip.
- An unavailable measurement is omitted, never written as 0.

## Deliberately not checked yet / known limitations

- Backups: no backup job targets are configured or checked yet.
- CVEs: coverage depends on the third-party `nixkeeper/digest-vulnerabilities` snapshot (Nixpkgs security tracker); it is not a direct NVD/OSV scan. Package matching is by store-path name against tracker package names, and versions are compared with a simple Nix-ish version comparator against the tracker's affected-version constraints. As of onboarding on `lp01` (2027-01-01) the baseline is 122 affected package/CVE pairs across 51 packages.
- Intrusion: only failed SSH logins and new TCP listening ports are checked;
  no file-integrity monitoring, no UDP socket tracking, no auth-success anomaly
  detection, no network IDS.
- Services: only failed systemd service units; no expected-unit allowlist.
- Other hosts: `ws02` and `hpx360` have the monitor account in config but are
  offline in the tailnet and not yet verified/enabled. `cloud01`, `lxc01` and
  `lxc02` are verified and enabled (see above).
- The Hermes container has `/nix/store` readable but `/nix/var/nix` is absent,
  so Nix falls back to a chroot store at `~/.local/share/nix/root` for any
  local evaluation; monitoring itself only reads the remote host.

## Secrets handling

No secrets are stored in this repository. The monitoring SSH private key and
GitHub token live in `/opt/data/.env` inside the Hermes container (mode 600,
outside git). The public key only is committed in
`modules/nixos/optional/monitor.pub`. Long term these should move to the
existing sops-nix `hermes-env` secret used by `modules/nixos/optional/hermes/`.
