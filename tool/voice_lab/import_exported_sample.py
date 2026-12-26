"""Importa el ZIP guardado por el adulto sin ADB ni servicios externos."""
import argparse
from pathlib import Path
import tempfile
import time
import zipfile

from prepare_models import LAB
from voice_lab import validate_sample


def import_export(archive: Path, sample_root: Path = LAB / "samples") -> Path:
    sample_root.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="import-", dir=sample_root) as temporary:
        staged = Path(temporary)
        with zipfile.ZipFile(archive) as bundle:
            entries = bundle.infolist()
            limits = {"consent.json": 65536, "reference.wav": 1500000}
            if len(entries) != 2 or {entry.filename for entry in entries} != set(limits):
                raise ValueError("El ZIP debe contener solo reference.wav y consent.json")
            for entry in entries:
                if entry.is_dir() or entry.flag_bits & 1 or not 0 < entry.file_size <= limits[entry.filename]:
                    raise ValueError("Archivo cifrado o tamaño inesperado en la muestra")
                # Nombres fijos ya comprobados; no se extraen rutas proporcionadas por el ZIP.
                (staged / entry.filename).write_bytes(bundle.read(entry))
        validate_sample(staged)
        destination = sample_root / f"export-{time.time_ns()}"
        staged.rename(destination)
    return destination.resolve()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path)
    args = parser.parse_args()
    print(f"Muestra local verificada: {import_export(args.archive)}")


if __name__ == "__main__":
    main()
