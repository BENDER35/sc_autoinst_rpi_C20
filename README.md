# Mirror Status
- GitHub: https://github.com/BENDER35/sc_autoinst_rpi_C20
- GitLab: https://gitlab.com/BENDER_5000/sc_autoinst_rpi_C20

This project is mirrored between GitHub and GitLab for backup and accessibility.


Replica la estructura de los autoinstaladores `sc_autoinst_*_C20`, pero aplicada
a un **equipo Linux concreto de la red local**: Raspberry Pi (192.168.1.26).
instala en la Raspberry Pi un perfil ligero y portable de aplicaciones. El sistema de destino es **Raspberry Pi OS / Debian ARM (Raspberry Pi)** y el gestor de
paquetes es **APT**, por lo que funciona igual con GNOME, KDE, XFCE, LXQt, sway,
i3 o sin entorno gráfico.

**Idiomas:** [Español](README.md) · [English](README_EN.md) · [Asturianu](README_AST.md)

**Espejos:** [GitHub](https://github.com/BENDER35/sc_autoinst_rpi_C20) · [GitLab](https://gitlab.com/BENDER_5000/sc_autoinst_rpi_C20) · [Cómo funciona el espejo](docs/MIRROR.md)

---

## Qué hace

1. **Inventario.** [`inventory-linux.json`](inventory-linux.json) describe el
   equipo Raspberry Pi (aarch64, IP 192.168.1.26). El script puede regenerarlo
   con `tools/inventory_linux.sh`.
2. **Catálogo.** [`app-catalog.json`](app-catalog.json) contiene **40
   aplicaciones** mapeadas a paquetes `apt`, Flatpak o acciones manuales.
3. **Inspección de disco.**lee `lsblk` y `df`, muestra particiones y espacio libre.
4. **Verificación.** Consulta `apt-cache policy` y Flathub antes de instalar.
5. **Plan con espacio.** Reserva GB para el sistema y descarta lo que no cabe.
6. **Instalación por lotes.** Instala con `apt` y `flatpak`; si un lote falla,
   reintenta paquete por paquete. Nunca borra nada.
7. **Informes.** Escribe `BASE.json`, `BASE.log` y `BASE.tsv`.

## Requisitos

- Raspberry Pi OS / Debian ARM (Raspberry Pi) (cualquier escritorio o modo texto).
- `python3` (se instala automáticamente si falta).
- Conexión a Internet para consultar repositorios y Flathub.
- Permisos `sudo` para instalar paquetes.

## Uso rápido

```bash
# Ver las 40 aplicaciones del catálogo
./autoinstall_rpi.sh --list

# Ver disco, disponibilidad y plan SIN instalar nada
./autoinstall_rpi.sh --dry-run --report prueba

# Instalar todo lo que quepa
./autoinstall_rpi.sh --yes --report instalacion

# Solo navegación y comunicación, en simulación
./autoinstall_rpi.sh --category Navegacion,Comunicacion --dry-run

# Verificar otra partición y abortar si algo no cabe
./autoinstall_rpi.sh --volume /mnt/datos --reserve-gb 20 --strict-space --dry-run
```

### Parámetros

| Parámetro | Descripción |
|---|---|
| `--catalog RUTA` | Catálogo JSON (por defecto `app-catalog.json`). |
| `--volume RUTA` | Partición a comprobar (por defecto `/`). |
| `--reserve-gb N` | GB reservados para el sistema (15 por defecto; 4 en la Raspberry Pi). |
| `--category A,B` | Filtrar categorías (separadas por coma; repetible). |
| `--exclude ID,ID` | Omitir IDs concretos. |
| `--include-optional` | Incluir entradas grandes/opcionales. |
| `--dry-run` | Simular: no instala nada. |
| `--list` | Listar el catálogo y salir. |
| `--yes` | Sin preguntas interactivas. |
| `--force` | Reinstalar lo ya detectado. |
| `--strict-space` | Abortar si algo no cabe. |
| `--no-flatpak` | No instalar ni usar Flatpak. |
| `--no-verify` | No consultar repositorios (asume disponible). |
| `--enable-nonfree` | Habilita `contrib non-free non-free-firmware` en Debian. |
| `--report BASE` | Escribe `BASE.json`, `BASE.log` y `BASE.tsv`. |
| `--max-batch N` | Paquetes por lote (20 por defecto). |

Código de salida: `0` correcto · `2` fallos o falta de espacio con `--strict-space` · `3` requisito no cumplido.

## Formato del catálogo

```json
{
  "id": "vlc",
  "name": "VLC media player",
  "origin": "APT: vlc",
  "targetName": "VLC media player",
  "category": "Multimedia",
  "action": "install",
  "sizeMB": 250,
  "apt": ["vlc"],
  "flatpak": null,
  "arch": "any",
  "optional": false,
  "notes": ""
}
```

Para regenerar el inventario y validar el catálogo:

```bash
bash tools/inventory_linux.sh inventory-linux.json
python3 tools/verify_catalog.py app-catalog.json
```

## Independencia del escritorio

El script **nunca instala un entorno de escritorio** ni decide qué apps poner
según `XDG_CURRENT_DESKTOP`. Las aplicaciones se instalan con `apt` o Flatpak y
funcionan con cualquier gestor de ventanas o en modo texto.

## Espejo y release

Sincronización bidireccional automática GitHub ⇄ GitLab con GitHub Actions y
GitLab CI. Detalles en [`docs/MIRROR.md`](docs/MIRROR.md). Las releases se
publican en GitHub con un ZIP del árbol fuente.

## Licencia

MIT. Consulta [`LICENSE`](LICENSE).

## Uso en Windows / Android

- **WSL2:** `wsl --install` y ejecuta los scripts `.sh` como en Linux.
- **PowerShell nativo:** los scripts de espejo tienen versión `.ps1` en `scripts/`.
- **Termux:** usa los scripts con sufijo `.termux.sh` desde F-Droid.


## Versión Windows (.NET)

El espejo también está implementado en C#/.NET 10 en `dotnet/MirrorNet`:

```powershell
cd dotnet\MirrorNet
dotnet publish -c Release -r win-x64 --self-contained false
$env:GITLAB_TOKEN = "tu-token-de-gitlab"
.\bin\Release\net10.0\win-x64\publish\MirrorNet.exe --to=gitlab
$env:GH_TOKEN = "tu-token-de-github"
.\bin\Release\net10.0\win-x64\publish\MirrorNet.exe --to=github
```

Los repositorios de destino ya vienen configurados en `mirror.json`; también puedes indicarlos con `--repo=owner/name.git`.


## Uso en Android

- **Termux (recomendado):** instala Termux desde F-Droid y ejecuta `pkg update && pkg install git openssh`; después clona el repositorio con `git clone <url>`.
- **Scripts de espejo para Termux:** están en `scripts/` con el sufijo `.termux.sh`:

```bash
export GITLAB_TOKEN="tu-token-de-gitlab"
./scripts/mirror-to-gitlab.termux.sh
export GH_TOKEN="tu-token-de-github"
./scripts/mirror-to-github.termux.sh
```

- Los scripts `.sh` originales también funcionan en Termux. Si alguna herramienta requiere escritorio, usa `proot-distro install ubuntu`.
