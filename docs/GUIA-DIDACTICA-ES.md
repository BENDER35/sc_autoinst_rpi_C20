# Guía didáctica: autoinstalador para Raspberry Pi

Proyecto `sc_autoinst_rpi_C20` con la misma estructura que `sc_autoinst_*_C20`.

## Objetivo

Reinstalar el software de Raspberry Pi (192.168.1.26) de forma reproducible, sin
depender del escritorio y verificando disco y disponibilidad antes de instalar.

## Estructura

- `autoinstall_rpi.sh`: orquestador principal.
- `app-catalog.json`: 40 aplicaciones mapeadas a `apt`/Flatpak.
- `inventory-linux.json`: inventario del equipo.
- `tools/inventory_linux.sh` y `tools/verify_catalog.py`: regeneración y validación.
- `scripts/`, `.github/workflows/` y `.gitlab-ci.yml`: espejo bidireccional.

## Práctica

```bash
python3 tools/verify_catalog.py app-catalog.json
./autoinstall_rpi.sh --list
./autoinstall_rpi.sh --dry-run --report prueba
./autoinstall_rpi.sh --yes --report instalacion
```

El modo `--dry-run` es seguro: no instala nada. Los informes `.json`, `.log` y
`.tsv` permiten revisar qué se habría instalado o qué falló.

Para más detalle, consulta la [guía completa](../GUIA_DIDACTICA.md).
