# Guía didáctica: autoinstalador pa Raspberry Pi

Proyeutu `sc_autoinst_rpi_C20` cola mesma estructura que `sc_autoinst_*_C20`.

## Objetivu

Reinstalar el software de Raspberry Pi (192.168.1.26) de forma reproducible, ensin
depender del escritoriu y comprobando discu y disponibilidad enantes d'instalar.

## Estructura

- `autoinstall_rpi.sh`: orquestador principal.
- `app-catalog.json`: 40 aplicaciones mapeades a `apt`/Flatpak.
- `inventory-linux.json`: inventariu del equipu.
- `tools/`: rexeneración y validación del inventariu.
- `scripts/`, `.github/workflows/`, `.gitlab-ci.yml`: espeyu bidireccional.

## Práctica

```bash
python3 tools/verify_catalog.py app-catalog.json
./autoinstall_rpi.sh --list
./autoinstall_rpi.sh --dry-run --report prueba
./autoinstall_rpi.sh --yes --report instalacion
```

`--dry-run` ye seguru. Pa más detalle, mira la [guía completa](../GUIA_DIDACTICA_AST.md).
