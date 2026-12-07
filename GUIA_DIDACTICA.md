# Guía didáctica — Autoinstalador Raspberry Pi

Esta guía acompaña a [`sc_autoinst_rpi_C20`](README.md), un autoinstalador con la misma
estructura que los proyectos `sc_autoinst_*_C20`, orientado al equipo
**Raspberry Pi** de la red local (192.168.1.26).

## 1. Objetivo

Aprender a reinstalar de forma reproducible el software de un equipo Linux sin
depender del escritorio, comprobando antes si los paquetes existen y si caben en
el disco.

## 2. Piezas del proyecto

| Archivo | Función |
|---|---|
| `autoinstall_rpi.sh` | Orquestador: inventario → disco → catálogo → plan → instalación → informes. |
| `app-catalog.json` | 40 aplicaciones con equivalencias `apt`/Flatpak. |
| `inventory-linux.json` | Estado del equipo Raspberry Pi (aarch64). |
| `tools/inventory_linux.sh` | Regenera el inventario (solo lectura). |
| `tools/verify_catalog.py` | Valida el catálogo sininstalar nada. |
| `scripts/mirror-*.sh` | Espejo manual de GitHub ⇄ GitLab. |
| `.github/workflows/` | Espejo automático GitHub → GitLab y validación CI. |
| `.gitlab-ci.yml` | Validación y espejo automático GitLab → GitHub. |

## 3. Primer contacto (sin riesgo)

```bash
cd sc_autoinst_rpi_C20
python3 tools/verify_catalog.py app-catalog.json
./autoinstall_rpi.sh --list | head -20
./autoinstall_rpi.sh --dry-run --report prueba
cat prueba.tsv
```

`--dry-run` no instala nada: solo muestra disco, particiones, disponibilidad y
el plan resultante.

## 4. Comprobar el disco

El script lee `lsblk -f -b -J` y `df -B1`. Muestra el disco físico, su modelo,
cada partición y el espacio libre. La reserva por defecto es de 15 GB (4 GB en
la Raspberry Pi porque suele usar una tarjeta pequeña). Con `--strict-space`,
si una aplicación no cabe, el script aborta con código `2`.

## 5. Instalar

```bash
./autoinstall_rpi.sh --yes --report instalacion
```

Por seguridad, sin `--yes` se pide confirmación. Los paquetes se instalan en
lotes de 20 (10 en la Raspberry Pi); si un lote falla, se reintenta uno por uno
para aislar el error. Los informes `instalacion.json/.log/.tsv` dejan constancia.

## 6. Espejo y release

1. GitHub → GitLab: `.github/workflows/mirror-to-gitlab.yml` (secreto `GL_TOKEN`).
2. GitLab → GitHub: `.gitlab-ci.yml` (variable `GH_TOKEN`).
3. Manual: `scripts/mirror-to-github.sh` y `scripts/mirror-to-gitlab.sh`.
4. Release: `git tag v1.0.0 && git push --tags` genera el ZIP en GitHub.

## 7. Lo que NO hace

- No borra paquetes ni archivos del equipo.
- No instala escritorios ni cambia el gestor de arranque.
- No modifica `/etc` salvo `--enable-nonfree` en Debian.
- No accede a otros equipos de la red.

## 8. Ejercicios

1. Cambia `--reserve-gb` y observa cómo cambia el plan.
2. Filtra por `--category Redes` y compara los informes.
3. Añade una entrada al catálogo y valida con `verify_catalog.py`.
4. Regenera el inventario en el equipo real y vuelve a ejecutar `--dry-run`.


## Apéndice: versión Windows (.NET)

1. Instala el SDK de .NET 10 y abre PowerShell en `dotnet/MirrorNet`.
2. Compila con `dotnet publish -c Release -r win-x64 --self-contained false`.
3. Define `GITLAB_TOKEN` o `GH_TOKEN` y ejecuta `MirrorNet.exe --to=gitlab` o `--to=github`.
4. El programa comprueba cada código de salida de `git` y avisa si falla algo.


## Apéndice: Windows

1. Instala WSL2 con `wsl --install` y trabaja desde la distro Ubuntu.
2. Para sincronizar espejos desde PowerShell, define `GITLAB_TOKEN` o `GH_TOKEN` y ejecuta el `.ps1` correspondiente en `scripts/`.
3. Comprueba el resultado con `git status` y con `git ls-remote` en ambas plataformas.


## Apéndice: Android

1. Instala Termux desde F-Droid (no desde Google Play) y ejecuta `pkg update && pkg install git openssh`.
2. Clona el repositorio y entra en él: `git clone <url> && cd <repo>`.
3. Para sincronizar espejos desde el móvil, define `GITLAB_TOKEN` o `GH_TOKEN` y ejecuta `scripts/mirror-to-gitlab.termux.sh` o `scripts/mirror-to-github.termux.sh`.
4. Verifica con `git status`, `git ls-remote` y comprobando que los cambios aparecen en la otra plataforma.
