# Teaching guide — Raspberry Pi autoinstaller

Companion to [`sc_autoinst_rpi_C20`](README.md), built with the same structure as the
`sc_autoinst_*_C20` projects for the host **Raspberry Pi** (192.168.1.26).

## 1. Goal

Learn to reinstall a Linux host's software reproducibly, independently of the
desktop, checking package availability and disk space first.

## 2. Pieces

| File | Purpose |
|---|---|
| `autoinstall_rpi.sh` | Orchestrator: inventory → disk → catalog → plan → install → reports. |
| `app-catalog.json` | 40 applications mapped to `apt`/Flatpak. |
| `inventory-linux.json` | Inventory of Raspberry Pi (aarch64). |
| `tools/inventory_linux.sh` | Regenerates inventory (read-only). |
| `tools/verify_catalog.py` | Validates catalog without installing. |
| `scripts/mirror-*.sh` | Manual GitHub ⇄ GitLab mirror. |
| `.github/workflows/` | Automatic GitHub → GitLab mirror and CI. |
| `.gitlab-ci.yml` | Validation and GitLab → GitHub mirror. |

## 3. Safe first run

```bash
python3 tools/verify_catalog.py app-catalog.json
./autoinstall_rpi.sh --list | head -20
./autoinstall_rpi.sh --dry-run --report test
cat test.tsv
```

`--dry-run` installs nothing: it only reports disk, availability and plan.

## 4. Disk and install

The script reads `lsblk` and `df`, reserves 15 GB by default (4 GB on the
Raspberry Pi) and aborts with code `2` under `--strict-space` if something does
not fit. `./autoinstall_rpi.sh --yes --report install` applies the plan in batches,
retrying one package at a time on failure.

## 5. Mirror and release

1. GitHub → GitLab: `.github/workflows/mirror-to-gitlab.yml` (`GL_TOKEN`).
2. GitLab → GitHub: `.gitlab-ci.yml` (`GH_TOKEN`).
3. Manual: `scripts/mirror-to-github.sh`, `scripts/mirror-to-gitlab.sh`.
4. Release: `git tag v1.0.0 && git push --tags` creates the GitHub ZIP.

## 6. What it does NOT do

It never deletes packages, installs a desktop, changes the bootloader or
accesses other machines on the network.


## Appendix: Windows (.NET) version

1. Install the .NET 10 SDK and open PowerShell in `dotnet/MirrorNet`.
2. Publish with `dotnet publish -c Release -r win-x64 --self-contained false`.
3. Set `GITLAB_TOKEN` or `GH_TOKEN` and run `MirrorNet.exe --to=gitlab` or `--to=github`.
4. The program checks every `git` exit code and reports failures.


## Appendix: Android

1. Install Termux from F-Droid (not Google Play) and run `pkg update && pkg install git openssh`.
2. Clone the repository: `git clone <url> && cd <repo>`.
3. To sync mirrors from your phone, set `GITLAB_TOKEN` or `GH_TOKEN` and run `scripts/mirror-to-gitlab.termux.sh` or `scripts/mirror-to-github.termux.sh`.
4. Verify with `git status`, `git ls-remote` and by checking the changes on the other platform.
