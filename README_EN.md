# Raspberry Pi autoinstaller (`sc_autoinst_rpi_C20`)

This follows the same structure as the `sc_autoinst_*_C20` autoinstallers, but
targets a **specific Linux host on the local network**: Raspberry Pi (192.168.1.26).
installs a light, portable application profile on the Raspberry Pi. The target system is **Raspberry Pi OS / Debian ARM (Raspberry Pi)** and the package manager is
**APT**, so it works with GNOME, KDE, XFCE, LXQt, sway, i3 or no desktop at all.

**Languages:** [Español](README.md) · [English](README_EN.md) · [Asturianu](README_AST.md)

**Mirrors:** [GitHub](https://github.com/BENDER35/sc_autoinst_rpi_C20) · [GitLab](https://gitlab.com/BENDER_5000/sc_autoinst_rpi_C20) · [Mirror details](docs/MIRROR.md)

---

## What it does

1. **Inventory.** [`inventory-linux.json`](inventory-linux.json) describes
   Raspberry Pi (aarch64, 192.168.1.26); regenerate it with `tools/inventory_linux.sh`.
2. **Catalog.** [`app-catalog.json`](app-catalog.json) maps **40 apps** to
   `apt` packages, Flatpak IDs or manual actions.
3. **Disk check.** Reads `lsblk`/`df`, shows partitions and free space.
4. **Verification.** Queries `apt-cache policy` and Flathub before installing.
5. **Space-aware plan.** Reserves system space and drops what does not fit.
6. **Batch install.** Uses `apt` and `flatpak`, retrying package by package on failure.
7. **Reports.** Writes `BASE.json`, `BASE.log` and `BASE.tsv`.

## Requirements

- Raspberry Pi OS / Debian ARM (Raspberry Pi) (any desktop or text mode).
- `python3` (installed automatically if missing).
- Internet access to query repositories and Flathub.
- `sudo` rights to install packages.

## Quick start

```bash
./autoinstall_rpi.sh --list
./autoinstall_rpi.sh --dry-run --report test
./autoinstall_rpi.sh --yes --report install
./autoinstall_rpi.sh --category Navegacion,Comunicacion --dry-run
```

| Option | Meaning |
|---|---|
| `--volume PATH` | Partition to check (default `/`). |
| `--reserve-gb N` | GB kept free (15 by default; 4 on the Raspberry Pi). |
| `--category A,B` | Filter categories. |
| `--include-optional` | Include large/optional entries. |
| `--dry-run` | Simulate; install nothing. |
| `--yes` | No interactive confirmation. |
| `--strict-space` | Abort if an entry does not fit. |
| `--enable-nonfree` | Enable Debian `contrib non-free non-free-firmware`. |

Exit codes: `0` ok · `2` install failures / no space · `3` unmet requirement.

## Mirror and release

Bidirectional GitHub ⇄ GitLab sync via GitHub Actions + GitLab CI; see
[`docs/MIRROR.md`](docs/MIRROR.md). Releases publish a source ZIP on GitHub.

## License

MIT. See [`LICENSE`](LICENSE).


## Windows (.NET) version

The mirror is also implemented in C#/.NET 10 under `dotnet/MirrorNet`:

```powershell
cd dotnet\MirrorNet
dotnet publish -c Release -r win-x64 --self-contained false
$env:GITLAB_TOKEN = "your-gitlab-token"
.\bin\Release\net10.0\win-x64\publish\MirrorNet.exe --to=gitlab
$env:GH_TOKEN = "your-github-token"
.\bin\Release\net10.0\win-x64\publish\MirrorNet.exe --to=github
```

Target repositories are preconfigured in `mirror.json`; you can also pass `--repo=owner/name.git`.


## Windows usage

- **WSL2 (recommended):** run `wsl --install`, open Ubuntu and use the `.sh` scripts as on Linux.
- **Native PowerShell:** the mirror scripts have `.ps1` versions in `scripts/`:

```powershell
$env:GITLAB_TOKEN = "your-gitlab-token"
.\scripts\mirror-to-gitlab.ps1
$env:GH_TOKEN = "your-github-token"
.\scripts\mirror-to-github.ps1
```

- If the main script is Bash-only, run it from WSL or Git Bash.


## Android usage

- **Termux (recommended):** install Termux from F-Droid, run `pkg update && pkg install git openssh`, then clone the repository with `git clone <url>`.
- **Termux mirror scripts:** available in `scripts/` with the `.termux.sh` suffix:

```bash
export GITLAB_TOKEN="your-gitlab-token"
./scripts/mirror-to-gitlab.termux.sh
export GH_TOKEN="your-github-token"
./scripts/mirror-to-github.termux.sh
```

- The original `.sh` scripts also work in Termux. If a tool needs a desktop environment, use `proot-distro install ubuntu`.
