"""Descarga solo archivos públicos fijados y verifica tamaño/SHA256.

No recibe muestras de voz ni transmite datos del perfil. No ejecuta el wrapper.
"""
from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path
import urllib.request


ROOT = Path(__file__).resolve().parents[2]
LAB = ROOT / ".artifacts" / "voice-lab"
MANIFEST = Path(__file__).with_name("model_manifest.json")


def digest(path: Path) -> str:
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def verified(path: Path, entry: dict) -> bool:
    return (path.is_file() and path.stat().st_size == entry["bytes"]
            and digest(path) == entry["sha256"])


def prepare(destination: Path, manifest: dict, download: bool) -> dict:
    destination = destination.resolve()
    destination.mkdir(parents=True, exist_ok=True)
    inventory = []
    for entry in manifest["files"]:
        target = (destination / entry["local_path"]).resolve()
        if not target.is_relative_to(destination):
            raise ValueError("Ruta de modelo fuera del laboratorio")
        if not verified(target, entry):
            if not download:
                raise ValueError(f"Archivo ausente o inválido: {entry['local_path']}")
            target.parent.mkdir(parents=True, exist_ok=True)
            partial = target.with_suffix(target.suffix + ".partial")
            url = (f"https://huggingface.co/{manifest['repository']}/resolve/"
                   f"{manifest['revision']}/{entry['path']}")
            print(f"Descargando {entry['path']}", flush=True)
            request = urllib.request.Request(url, headers={"User-Agent": "TukiVoiceLab/1"})
            with urllib.request.urlopen(request, timeout=90) as response, partial.open("wb") as out:
                while chunk := response.read(1024 * 1024):
                    out.write(chunk)
            if not verified(partial, entry):
                raise ValueError(f"Integridad incorrecta: {entry['path']}")
            partial.replace(target)
        inventory.append({"file": entry["local_path"], "bytes": entry["bytes"],
                          "sha256": entry["sha256"]})
    result = {"repository": manifest["repository"], "revision": manifest["revision"],
              "files": inventory, "weights_executed": False}
    (destination / "verified_inventory.json").write_text(
        json.dumps(result, ensure_ascii=False, indent=2), encoding="utf-8")
    return result


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--verify-only", action="store_true")
    parser.add_argument("--manifest", type=Path, default=MANIFEST)
    args = parser.parse_args()
    manifest = json.loads(args.manifest.read_text(encoding="utf-8-sig"))
    result = prepare(LAB, manifest, not args.verify_only)
    print(json.dumps({"verified_files": len(result["files"]),
                      "revision": result["revision"]}, indent=2))


if __name__ == "__main__":
    main()
