#!/usr/bin/env bash
# Autoinstalador para Raspberry Pi (192.168.1.26) a partir de su inventario.
# Funciona en GNOME, KDE Plasma, XFCE, LXQt, sway, i3 o sin entorno gráfico.
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
export SCRIPT_DIR

if ! command -v python3 >/dev/null 2>&1; then
  echo "python3 no está instalado. Instálalo con: sudo apt install -y python3" >&2
  if command -v apt >/dev/null 2>&1; then
    if [ "$(id -u)" -eq 0 ]; then apt install -y python3; else sudo apt install -y python3; fi
  else
    exit 3
  fi
fi

exec python3 - "$@" <<'PY'
from __future__ import annotations

import argparse
import datetime
import json
import os
import shlex
import shutil
import subprocess
import sys

CATALOG = os.path.join(os.environ.get("SCRIPT_DIR", "."), "app-catalog.json")
LOG_LINES: list[str] = []


def log(msg: str = "", level: str = "INFO") -> None:
    line = f"[{level}] {msg}" if msg else ""
    print(line)
    LOG_LINES.append(line)


def run(cmd: str, timeout: int = 300) -> subprocess.CompletedProcess:
    try:
        return subprocess.run(
            cmd, shell=True, text=True, capture_output=True, timeout=timeout
        )
    except subprocess.TimeoutExpired:
        return subprocess.CompletedProcess(cmd, 124, "", "timeout")


def sudo_prefix() -> str:
    return "" if os.geteuid() == 0 else "sudo "


def gib(n: float) -> float:
    return round(n / (1024 ** 3), 2)


def mib(n: float) -> float:
    return round(n / (1024 ** 2), 1)


def parse_args() -> argparse.Namespace:
    p = argparse.ArgumentParser(
        description="Autoinstala en Raspberry Pi las aplicaciones de su inventario (Debian/Ubuntu, APT).",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog="""Ejemplos:
  ./autoinstall_rpi.sh --list
  ./autoinstall_rpi.sh --dry-run --report prueba
  ./autoinstall_rpi.sh --yes --report instalacion
  ./autoinstall_rpi.sh --category Navegacion,Comunicacion --dry-run
  ./autoinstall_rpi.sh --include-optional --enable-nonfree --yes
""",
    )
    p.add_argument("--catalog", default=CATALOG, help="Ruta al catálogo JSON")
    p.add_argument("--volume", default="/", help="Partición a verificar (por defecto /)")
    p.add_argument("--reserve-gb", type=float, default=4, help="GB reservados para el sistema")
    p.add_argument("--category", action="append", default=[], help="Categorías (separadas por coma; repetible)")
    p.add_argument("--exclude", action="append", default=[], help="IDs a omitir (separados por coma; repetible)")
    p.add_argument("--include-optional", action="store_true", help="Incluir entradas grandes/opcionales")
    p.add_argument("--dry-run", action="store_true", help="Simular: no instala nada")
    p.add_argument("--list", action="store_true", help="Listar el catálogo y salir")
    p.add_argument("--yes", action="store_true", help="No preguntar confirmación")
    p.add_argument("--force", action="store_true", help="Reinstalar aunque ya esté detectado")
    p.add_argument("--strict-space", action="store_true", help="Abortar si alguna entrada no cabe")
    p.add_argument("--no-flatpak", action="store_true", help="No instalar ni usar Flatpak")
    p.add_argument("--no-verify", action="store_true", help="No consultar disponibilidad en repositorios")
    p.add_argument("--enable-nonfree", action="store_true", help="Habilitar componentes contrib/non-free en Debian")
    p.add_argument("--report", metavar="BASE", help="Prefijo de informes BASE.json/.log/.tsv")
    p.add_argument("--max-batch", type=int, default=10, help="Paquetes por lote de apt/flatpak")
    return p.parse_args(args=sys.argv[1:])


def load_catalog(path: str) -> dict:
    try:
        with open(path, encoding="utf-8") as fh:
            catalog = json.load(fh)
    except Exception as exc:
        log(f"No se pudo leer el catálogo {path}: {exc}", "ERROR")
        sys.exit(3)
    if catalog.get("schemaVersion") != 1 or not catalog.get("apps"):
        log("Catálogo no válido", "ERROR")
        sys.exit(3)
    return catalog


def disk_info(volume: str) -> dict:
    df = run(f"df -B1 --output=source,size,used,avail,pcent,target {shlex.quote(volume)}")
    lines = [x for x in df.stdout.splitlines() if x.strip()]
    if len(lines) < 2:
        log(f"No se pudo inspeccionar {volume}: {df.stderr.strip()}", "ERROR")
        sys.exit(3)
    cols = lines[1].split()
    source, size_b, used_b, avail_b, pct = cols[0], int(cols[1]), int(cols[2]), int(cols[3]), cols[4]
    target = cols[5] if len(cols) > 5 else volume

    partitions: list[dict] = []
    disk = {"name": "desconocido", "model": "desconocido", "sizeGB": None}
    ls = run("lsblk -f -b -J -o NAME,TYPE,SIZE,FSTYPE,MOUNTPOINT,MODEL,PKNAME")
    if ls.returncode == 0:
        try:
            nodes = json.loads(ls.stdout).get("blockdevices", [])
        except Exception:
            nodes = []
        flat: list[dict] = []
        def walk(items: list[dict], parent: str = "") -> None:
            for it in items:
                node = {k.lower(): v for k, v in it.items()}
                node["pkname"] = node.get("pkname") or parent
                flat.append(node)
                walk(node.get("children") or [], node.get("name", ""))
        walk(nodes)
        for p in flat:
            if p.get("type") == "part":
                partitions.append({
                    "name": p.get("name", ""),
                    "sizeGB": gib(int(p.get("size") or 0)),
                    "fstype": p.get("fstype") or "-",
                    "mountpoint": p.get("mountpoint") or "-",
                })
        src = os.path.basename(source)
        current = next((p for p in flat if p.get("name") == src), None)
        if current:
            pk = current.get("pkname") or ""
            parent = next((p for p in flat if p.get("name") == pk), None)
            if parent:
                disk = {
                    "name": parent.get("name", pk),
                    "model": (parent.get("model") or "desconocido").strip(),
                    "sizeGB": gib(int(parent.get("size") or 0)),
                }

    return {
        "volume": target,
        "source": source,
        "disk": disk,
        "sizeGB": gib(size_b),
        "usedGB": gib(used_b),
        "freeGB": gib(avail_b),
        "usedPercent": pct,
        "freeBytes": avail_b,
        "partitions": partitions,
    }


def show_disk(d: dict) -> None:
    log(f"Disco detectado : {d['disk']['name']} ({d['disk']['model']}) — {d['disk']['sizeGB']} GB")
    log(f"Partición       : {d['source']} montada en {d['volume']} — {d['sizeGB']} GB")
    log(f"Usado / libre   : {d['usedGB']} GB / {d['freeGB']} GB ({d['usedPercent']})")
    if d["partitions"]:
        log("Particiones del sistema:")
        for p in d["partitions"]:
            log(f"  {p['name']:<12} {p['sizeGB']:>8} GB  {p['fstype']:<8} {p['mountpoint']}")


def installed_sets() -> tuple[set[str], set[str], bool, bool]:
    deb_names: set[str] = set()
    q = run("dpkg-query -W -f='${binary:Package}\\n'", timeout=120)
    deb_names = {x.split(":")[0].strip() for x in q.stdout.splitlines() if x.strip()}
    fp_ids: set[str] = set()
    if shutil.which("flatpak"):
        q = run("flatpak list --app --columns=application", timeout=120)
        fp_ids = {x.strip() for x in q.stdout.splitlines() if x.strip()}
    return deb_names, fp_ids, bool(shutil.which("apt")), bool(shutil.which("flatpak"))


def verify_apt(names: set[str], has_apt: bool, no_verify: bool) -> tuple[set[str], str]:
    if not has_apt:
        return set(), "apt no está disponible (script pensado para Debian/Ubuntu)"
    if no_verify or not names:
        return set(names), "sin verificación (--no-verify)"
    found: set[str] = set()
    # apt-cache policy es de solo lectura y muestra los candidatos disponibles.
    for start in range(0, len(names), 40):
        batch = sorted(names)[start:start + 40]
        out = run("apt-cache policy " + " ".join(shlex.quote(n) for n in batch), timeout=300)
        for line in out.stdout.splitlines():
            if line and not line[0].isspace() and line.rstrip().endswith(":"):
                found.add(line.split(":")[0].strip())
    return found, "consultado con apt-cache policy"


def verify_flatpak(ids: set[str], has_flatpak: bool, no_verify: bool, yes: bool) -> tuple[set[str], str, bool]:
    """Devuelve (ids disponibles, detalle, remote añadido)."""
    if not has_flatpak or not ids:
        return set(), "flatpak no disponible", False
    added = False
    remotes = run("flatpak remotes --columns=name", timeout=60).stdout.split()
    if "flathub" not in remotes:
        if not yes:
            return set(), "Flathub no configurado (se añadirá al instalar)", False
        r = run("flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo", timeout=300)
        added = r.returncode == 0
        if not added:
            return set(), f"No se pudo añadir Flathub: {r.stderr.strip()[:150]}", added
    if no_verify:
        return set(ids), "sin verificación (--no-verify)", added
    out = run("flatpak remote-ls --app --columns=application flathub", timeout=600)
    found = {x.strip() for x in out.stdout.splitlines() if x.strip()}
    if not found:
        return set(ids), "no se pudo consultar Flathub; se asume disponible", added
    return found, "consultado con Flathub", added


def enable_nonfree(yes: bool) -> bool:
    """Habilita contrib/non-free/non-free-firmware en Debian (no aplica en Ubuntu)."""
    sources = "/etc/apt/sources.list.d/debian.sources"
    if not os.path.exists(sources):
        log("No se encontró debian.sources; nada que habilitar", "WARN")
        return True
    txt = open(sources, encoding="utf-8", errors="replace").read()
    if "non-free-firmware" in txt:
        log("Los componentes non-free ya están habilitados")
        return True
    if not yes:
        log("Falta --yes para habilitar componentes non-free", "WARN")
        return False
    new = txt.replace("main", "main contrib non-free non-free-firmware")
    r = run(f"{sudo_prefix()}tee {shlex.quote(sources)} >/dev/null <<'EOF'\n{new}\nEOF", timeout=60)
    ok = r.returncode == 0
    if ok:
        run(f"{sudo_prefix()}apt update", timeout=600)
    log("Componentes non-free habilitados" if ok else "No se pudieron habilitar los componentes non-free",
        "INFO" if ok else "WARN")
    return ok


def write_reports(base: str, result: dict) -> None:
    with open(base + ".json", "w", encoding="utf-8") as fh:
        json.dump(result, fh, ensure_ascii=False, indent=2)
        fh.write("\n")
    with open(base + ".log", "w", encoding="utf-8") as fh:
        fh.write("\n".join(LOG_LINES) + "\n")
    with open(base + ".tsv", "w", encoding="utf-8") as fh:
        fh.write("id\testado\tgestor\tMB\tnotas\n")
        for a in result["apps"]:
            fh.write("\t".join(str(a.get(k, "") or "") for k in
                               ("id", "status", "manager", "sizeMB", "notes")) + "\n")
    log(f"Informes escritos: {base}.json, {base}.log, {base}.tsv")


def install_batch(kind: str, items: list[str], results: dict[str, str], max_batch: int) -> None:
    for start in range(0, len(items), max_batch):
        batch = items[start:start + max_batch]
        if kind == "apt":
            cmd = f"DEBIAN_FRONTEND=noninteractive {sudo_prefix()}apt install -y " + " ".join(shlex.quote(x) for x in batch)
        else:
            cmd = "flatpak install -y flathub " + " ".join(shlex.quote(x) for x in batch)
        log(f"Instalando con {kind}: {', '.join(batch)}")
        r = run(cmd, timeout=1800)
        if r.returncode == 0:
            for x in batch:
                results[x] = "ok"
        else:
            log(f"Lote falló ({kind}), probando uno por uno: {r.stderr.strip()[:200]}", "WARN")
            for x in batch:
                if kind == "apt":
                    one = f"DEBIAN_FRONTEND=noninteractive {sudo_prefix()}apt install -y {shlex.quote(x)}"
                else:
                    one = f"flatpak install -y flathub {shlex.quote(x)}"
                rr = run(one, timeout=900)
                results[x] = "ok" if rr.returncode == 0 else "fallo"
                if rr.returncode != 0:
                    log(f"Falló {x}: {rr.stderr.strip()[:200]}", "ERROR")


def main() -> None:
    args = parse_args()
    catalog = load_catalog(args.catalog)

    if args.list:
        print(f"{'ID':<24}{'CATEGORÍA':<15}{'ACCIÓN':<10}{'MB':>6}  GESTOR")
        for a in catalog["apps"]:
            mgr = ",".join(a.get("apt") or []) if a.get("apt") else (a.get("flatpak") or "-")
            print(f"{a['id']:<24}{a['category']:<15}{a['action']:<10}{a['sizeMB']:>6}  {mgr}")
        return

    log("=" * 72)
    log("Autoinstalador Raspberry Pi — inventario local -> Raspberry Pi OS / Debian ARM (Raspberry Pi)")
    log(f"Generado: {datetime.datetime.now().astimezone().isoformat(timespec='seconds')}")
    log("=" * 72)

    d = disk_info(args.volume)
    show_disk(d)
    usable_mb = max(0.0, d["freeGB"] * 1024 - args.reserve_gb * 1024)
    log(f"Reserva del sistema: {args.reserve_gb} GB -> espacio usable: {round(usable_mb, 1)} MB ({gib(usable_mb * 1024 ** 2)} GB)")

    deb_names, fp_ids, has_apt, has_flatpak = installed_sets()
    log(f"Paquetes Debian instalados: {len(deb_names)} | Flatpaks instalados: {len(fp_ids)}")
    if not has_apt:
        log("apt no detectado: las entradas Debian no se pueden instalar en este equipo.", "WARN")

    if args.no_flatpak:
        has_flatpak = False
    if has_apt and not has_flatpak and not args.no_flatpak and not args.dry_run:
        r = run(f"{sudo_prefix()}apt install -y flatpak", timeout=600)
        has_flatpak = r.returncode == 0
        log("Flatpak instalado para poder usar Flathub" if has_flatpak else "No se pudo instalar Flatpak", "INFO" if has_flatpak else "WARN")

    if args.enable_nonfree and has_apt and not args.dry_run:
        enable_nonfree(args.yes)

    cats = {c.strip().lower() for arg in args.category for c in arg.split(",") if c.strip()}
    excludes = {x.strip() for arg in args.exclude for x in arg.split(",") if x.strip()}
    machine = os.uname().machine

    apt_names = {p for a in catalog["apps"] if a.get("apt") for p in a["apt"]}
    fp_names = {a["flatpak"] for a in catalog["apps"] if a.get("flatpak")}
    avail_apt, apt_detail = verify_apt(apt_names, has_apt, args.no_verify)
    avail_fp, fp_detail, _ = verify_flatpak(fp_names, has_flatpak, args.no_verify, args.yes)
    log(f"Disponibilidad apt: {len(avail_apt)}/{len(apt_names)} ({apt_detail})")
    log(f"Disponibilidad Flatpak: {len(avail_fp)}/{len(fp_names)} ({fp_detail})")

    candidates: list[dict] = []
    statuses: list[dict] = []
    for a in catalog["apps"]:
        item = dict(a)
        item["status"] = ""
        item["manager"] = "apt" if a.get("apt") else ("flatpak" if a.get("flatpak") else "-")
        if a["id"] in excludes:
            item["status"] = "omitido"
        elif cats and a["category"].lower() not in cats:
            item["status"] = "fuera-categoria"
        elif a["action"] == "skip":
            item["status"] = "omitido"
        elif a["action"] == "native":
            item["status"] = "nativo"
        elif a["action"] == "manual":
            item["status"] = "manual"
        elif a["optional"] and not args.include_optional:
            item["status"] = "opcional"
        elif a.get("arch", "any") not in ("any", machine):
            item["status"] = "arquitectura"
        else:
            pkgs = a.get("apt") or []
            fid = a.get("flatpak")
            if fid:
                item["manager"] = f"flatpak:{fid}"
                if not has_flatpak:
                    item["status"] = "sin-gestor"
                elif fid not in avail_fp:
                    item["status"] = "no-disponible"
                elif fid in fp_ids and not args.force:
                    item["status"] = "ya-instalado"
                else:
                    candidates.append(item)
            elif pkgs:
                item["manager"] = "apt:" + ",".join(pkgs)
                if not has_apt:
                    item["status"] = "sin-gestor"
                elif any(p not in avail_apt for p in pkgs):
                    item["status"] = "no-disponible"
                elif all(p in deb_names for p in pkgs) and not args.force:
                    item["status"] = "ya-instalado"
                else:
                    candidates.append(item)
            else:
                item["status"] = "no-disponible"
        statuses.append(item)

    candidates.sort(key=lambda x: (bool(x.get("optional")), x["sizeMB"], x["id"]))
    plan: list[dict] = []
    remaining = usable_mb
    for item in candidates:
        if item["sizeMB"] <= remaining:
            item["status"] = "instalar"
            item["estimatedMB"] = item["sizeMB"]
            remaining -= item["sizeMB"]
            plan.append(item)
        else:
            item["status"] = "sin-espacio"
            item["estimatedMB"] = item["sizeMB"]

    no_space = [a for a in statuses if a["status"] == "sin-espacio"]
    log(f"Plan: {len(plan)} entradas instalables | {len(no_space)} sin espacio | "
        f"{sum(1 for a in statuses if a['status']=='ya-instalado')} ya instaladas")
    log(f"Espacio estimado del plan: {sum(a['sizeMB'] for a in plan)} MB | libre tras instalar: {round(remaining, 1)} MB")
    if no_space:
        log("Omitidas por espacio: " + ", ".join(a["id"] for a in no_space[:20]) +
            ("..." if len(no_space) > 20 else ""), "WARN")
    if args.strict_space and no_space:
        log("Abortando: --strict-space y hay entradas que no caben", "ERROR")
        sys.exit(2)

    if args.dry_run:
        log("Modo simulación: no se instala nada")
    elif plan:
        if not args.yes:
            resp = input(f"¿Instalar {len(plan)} entradas? [s/N] ").strip().lower()
            if resp not in ("s", "si", "sí", "y", "yes"):
                log("Instalación cancelada por el usuario")
                args.dry_run = True

        if not args.dry_run:
            apt_pkgs: list[str] = []
            fp_apps: list[str] = []
            for item in plan:
                if item.get("apt"):
                    apt_pkgs.extend(item["apt"])
                elif item.get("flatpak"):
                    fp_apps.append(item["flatpak"])
            results: dict[str, str] = {}
            install_batch("apt", list(dict.fromkeys(apt_pkgs)), results, args.max_batch)
            if fp_apps:
                if "flathub" not in run("flatpak remotes --columns=name", timeout=60).stdout.split():
                    r = run("flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo", timeout=300)
                    log("Flathub configurado" if r.returncode == 0 else "No se pudo configurar Flathub", "INFO" if r.returncode == 0 else "WARN")
                install_batch("flatpak", list(dict.fromkeys(fp_apps)), results, args.max_batch)
            for item in plan:
                keys = item.get("apt") or ([item["flatpak"]] if item.get("flatpak") else [])
                states = [results.get(k, "fallo") for k in keys]
                item["status"] = "instalado" if states and all(s == "ok" for s in states) else "fallo"

    counts: dict[str, int] = {}
    for a in statuses:
        counts[a["status"]] = counts.get(a["status"], 0) + 1
    log("Resumen: " + ", ".join(f"{k}={v}" for k, v in sorted(counts.items())))

    result = {
        "generatedAt": datetime.datetime.now().astimezone().isoformat(timespec="seconds"),
        "catalog": args.catalog,
        "options": {k: v for k, v in vars(args).items()},
        "disk": d,
        "reserveGB": args.reserve_gb,
        "usableMB": round(usable_mb, 1),
        "availability": {"apt": apt_detail, "flatpak": fp_detail},
        "summary": counts,
        "apps": statuses,
    }
    if args.report:
        write_reports(args.report, result)
    failures = counts.get("fallo", 0)
    if failures:
        log(f"{failures} entradas fallaron", "ERROR")
        sys.exit(2)


if __name__ == "__main__":
    main()
PY
