# Autoinstalador Raspberry Pi (`sc_autoinst_rpi_C20`)

Esti proyeutu sigue la mesma estructura que los autoinstaladores
`sc_autoinst_*_C20`, pero aplicáu a un **equipu Linux concretu de la rede llocal**:
Raspberry Pi (192.168.1.26). instala na Raspberry Pi un perfil llixeru y portable d'aplicaciones. El sistema de destino ye **Raspberry Pi OS / Debian ARM (Raspberry Pi)**
y el xestor de paquetes ye **APT**, polo que funciona igual con GNOME, KDE,
XFCE, LXQt, sway, i3 o ensin escritoriu.

**Idiomes:** [Español](README.md) · [English](README_EN.md) · [Asturianu](README_AST.md)

**Espeyos:** [GitHub](https://github.com/BENDER35/sc_autoinst_rpi_C20) · [GitLab](https://gitlab.com/BENDER_5000/sc_autoinst_rpi_C20) · [Cómo funciona l'espeyu](docs/MIRROR.md)

---

## Qué fai

1. **Inventariu.** [`inventory-linux.json`](inventory-linux.json) describe l'equipu
   Raspberry Pi (aarch64, 192.168.1.26). Puede rexenerase con `tools/inventory_linux.sh`.
2. **Catálogu.** [`app-catalog.json`](app-catalog.json) tien **40 aplicaciones**
   mapeades a paquetes `apt`, Flatpak o aiciones manuales.
3. **Inspección del discu.** Llee `lsblk` y `df`, amuesa particiones y espaciu llibre.
4. **Verificación.** Consulta `apt-cache policy` y Flathub enantes d'instalar.
5. **Plan con espaciu.** Reserva espaciu pal sistema y refuga lo que nun cabe.
6. **Instalación por llotes.** Instala con `apt` y `flatpak`; si un llote falla,
   vuelve intentalo paquete per paquete. Nunca borra nada.
7. **Informes.** Escribe `BASE.json`, `BASE.log` y `BASE.tsv`.

## Requisitos

- Raspberry Pi OS / Debian ARM (Raspberry Pi) (cualquier escritoriu o mou testu).
- `python3` (instálase automáticamente si falta).
- Conexión a Internet pa consultar repositorios y Flathub.
- Permisos `sudo` pa instalar paquetes.

## Usu rápidu

```bash
./autoinstall_rpi.sh --list
./autoinstall_rpi.sh --dry-run --report prueba
./autoinstall_rpi.sh --yes --report instalacion
./autoinstall_rpi.sh --category Navegacion,Comunicacion --dry-run
```

| Opción | Descripción |
|---|---|
| `--volume RUTA` | Partición a comprobar (por defectu `/`). |
| `--reserve-gb N` | GB reservaos pal sistema (15 por defectu; 4 na Raspberry Pi). |
| `--category A,B` | Filtrar categoríes. |
| `--include-optional` | Incluyir entraes grandes/opcionales. |
| `--dry-run` | Simular: nun instala nada. |
| `--yes` | Ensin entrugues interactives. |
| `--strict-space` | Abortar si daqué nun cabe. |
| `--enable-nonfree` | Habilita `contrib non-free non-free-firmware` en Debian. |

Códigu de salida: `0` correutu · `2` fallos o falta d'espaciu · `3` requisitu nun cumplíu.

## Espeyu y release

Sincronización bidireccional automática GitHub ⇄ GitLab con GitHub Actions y
GitLab CI. Detalles en [`docs/MIRROR.md`](docs/MIRROR.md). Les releases publíquense
en GitHub con un ZIP del árbol fuente.

## Llicencia

MIT. Mira [`LICENSE`](LICENSE).


## Versión de Windows (.NET)

L’espeyu tamién ta implementáu en C#/.NET 10 en `dotnet/MirrorNet`:

```powershell
cd dotnet\MirrorNet
dotnet publish -c Release -r win-x64 --self-contained false
$env:GITLAB_TOKEN = "el-to-token-de-gitlab"
.\bin\Release\net10.0\win-x64\publish\MirrorNet.exe --to=gitlab
$env:GH_TOKEN = "el-to-token-de-github"
.\bin\Release\net10.0\win-x64\publish\MirrorNet.exe --to=github
```

Los repositorios de destino vienen configuraos en `mirror.json`; tamién puedes indicar `--repo=owner/name.git`.


## Usu en Windows

- **WSL2 (recomendáu):** executar `wsl --install`, abrir Ubuntu y executar los scripts `.sh` como en Linux.
- **PowerShell nativu:** los scripts d’espeyu tienen versión `.ps1` en `scripts/`:

```powershell
$env:GITLAB_TOKEN = "el-to-token-de-gitlab"
.\scripts\mirror-to-gitlab.ps1
$env:GH_TOKEN = "el-to-token-de-github"
.\scripts\mirror-to-github.ps1
```

- Si’l script principal ye solo Bash, executalu dende WSL o Git Bash.


## Usu n'Android

- **Termux (recomendáu):** instala Termux dende F-Droid y executa `pkg update && pkg install git openssh`; dempués clona’l repositoriu con `git clone <url>`.
- **Scripts d’espeyu pa Termux:** tan en `scripts/` col sufixu `.termux.sh`:

```bash
export GITLAB_TOKEN="el-to-token-de-gitlab"
./scripts/mirror-to-gitlab.termux.sh
export GH_TOKEN="el-to-token-de-github"
./scripts/mirror-to-github.termux.sh
```

- Los scripts `.sh` orixinales tamién funcionen en Termux. Si una ferramienta rique escritoriu, usa `proot-distro install ubuntu`.
