# Guía didáctica — Autoinstalador Raspberry Pi

Esta guía acompaña a [`sc_autoinst_rpi_C20`](README.md), cola mesma estructura que los
proyeutos `sc_autoinst_*_C20`, pa l'equipu **Raspberry Pi** de la rede llocal
(192.168.1.26).

## 1. Objetivu

Aprender a reinstalar de forma reproducible el software d'un equipu Linux, ensin
depender del escritoriu y comprobando enantes los paquetes y l'espaciu del discu.

## 2. Les pieces

| Ficheru | Función |
|---|---|
| `autoinstall_rpi.sh` | Orquestador: inventariu → discu → catálogu → plan → instalación → informes. |
| `app-catalog.json` | 40 aplicaciones con equivalencies `apt`/Flatpak. |
| `inventory-linux.json` | Inventariu de Raspberry Pi (aarch64). |
| `tools/inventory_linux.sh` | Rexenera l'inventariu (namás llectura). |
| `tools/verify_catalog.py` | Valida'l catálogu ensin instalar nada. |
| `scripts/mirror-*.sh` | Espeyu manual GitHub ⇄ GitLab. |
| `.github/workflows/` | Espeyu automáticu GitHub → GitLab y CI. |
| `.gitlab-ci.yml` | Validación y espeyu automáticu GitLab → GitHub. |

## 3. Primer contautu (sin riesgu)

```bash
python3 tools/verify_catalog.py app-catalog.json
./autoinstall_rpi.sh --list | head -20
./autoinstall_rpi.sh --dry-run --report prueba
cat prueba.tsv
```

`--dry-run` nun instala nada: namás amuesa discu, disponibilidad y plan.

## 4. Discu ya instalación

El script llee `lsblk` y `df`, reserva 15 GB por defectu (4 GB na Raspberry Pi)
y aborta con códigu `2` con `--strict-space` si daqué nun cabe.
`./autoinstall_rpi.sh --yes --report instalacion` aplica'l plan por llotes.

## 5. Espeyu y release

1. GitHub → GitLab: `.github/workflows/mirror-to-gitlab.yml` (`GL_TOKEN`).
2. GitLab → GitHub: `.gitlab-ci.yml` (`GH_TOKEN`).
3. Release: `git tag v1.0.0 && git push --tags` crea'l ZIP en GitHub.

## 6. Lo que NO fai

Nun borra paquetes, nun instala escritorios, nun cambia'l cargador d'arranque
y nun accede a otros equipos de la rede.


## Apéndiz: versión de Windows (.NET)

1. Instala’l SDK de .NET 10 y abre PowerShell en `dotnet/MirrorNet`.
2. Compila con `dotnet publish -c Release -r win-x64 --self-contained false`.
3. Define `GITLAB_TOKEN` o `GH_TOKEN` y executa `MirrorNet.exe --to=gitlab` o `--to=github`.
4. El programa comprueba cada códigu de salida de `git` y avisa si da fallu daqué.


## Apéndiz: Windows

1. Instala WSL2 con `wsl --install` y trabaya dende la distro Ubuntu.
2. Pa sincronizar espeyos dende PowerShell, define `GITLAB_TOKEN` o `GH_TOKEN` y executa’l `.ps1` correspondiente en `scripts/`.
3. Comprueba’l resultáu con `git status` y `git ls-remote` en dambes plataformes.


## Apéndiz: Android

1. Instala Termux dende F-Droid (non de Google Play) y executa `pkg update && pkg install git openssh`.
2. Clona’l repositoriu: `git clone <url> && cd <repo>`.
3. Pa sincronizar espeyos dende’l móvil, define `GITLAB_TOKEN` o `GH_TOKEN` y executa `scripts/mirror-to-gitlab.termux.sh` o `scripts/mirror-to-github.termux.sh`.
4. Comprueba con `git status`, `git ls-remote` y viendo los cambios na otra plataforma.
