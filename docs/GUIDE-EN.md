# Guide: Raspberry Pi autoinstaller

Project `sc_autoinst_rpi_C20` with the same structure as `sc_autoinst_*_C20`.

## Goal

Reinstall Raspberry Pi's software (192.168.1.26) reproducibly, desktop-independent,
checking disk and availability before installing.

## Structure

- `autoinstall_rpi.sh`: main orchestrator.
- `app-catalog.json`: 40 apps mapped to `apt`/Flatpak.
- `inventory-linux.json`: host inventory.
- `tools/`: inventory regeneration and catalog validation.
- `scripts/`, `.github/workflows/`, `.gitlab-ci.yml`: bidirectional mirror.

## Practice

```bash
python3 tools/verify_catalog.py app-catalog.json
./autoinstall_rpi.sh --list
./autoinstall_rpi.sh --dry-run --report test
./autoinstall_rpi.sh --yes --report install
```

`--dry-run` is safe. See the [full guide](../GUIA_DIDACTICA_EN.md).
