"""Copia por USB únicamente el par WAV/autorización de un perfil conocido."""
import argparse
import json
import os
from pathlib import Path
import subprocess
import time

from prepare_models import LAB
from voice_lab import validate_sample


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--serial", required=True)
    parser.add_argument("--profile-id", required=True, type=int)
    parser.add_argument("--adb", default=str(Path(os.environ.get("LOCALAPPDATA", "")) / "Android/sdk/platform-tools/adb.exe"))
    args = parser.parse_args()
    if args.profile_id <= 0:
        raise ValueError("Perfil inválido")
    destination = LAB / "samples" / f"profile-{args.profile_id}-{time.time_ns()}"
    destination.mkdir(parents=True)
    for name in ["consent.json", "reference.wav"]:
        command = [args.adb, "-s", args.serial, "exec-out", "run-as", "com.caa.app_comunicacion_caa",
                   "cat", f"files/voice_lab/{args.profile_id}/{name}"]
        result = subprocess.run(command, capture_output=True, timeout=30, check=True)
        if name == "consent.json":
            consent = json.loads(result.stdout)
            if consent.get("adult_authorized") is not True or consent.get("owner_role") != "father":
                raise ValueError("No se copiará audio sin autorización adulta")
        (destination / name).write_bytes(result.stdout)
    validate_sample(destination)
    print(f"Muestra local verificada: {destination}")


if __name__ == "__main__":
    main()
