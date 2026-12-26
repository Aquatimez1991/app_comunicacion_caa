"""Muestrea memoria y sensores reales. No ejecuta ni puntúa el modelo.

Usar durante una prueba de inferencia Android identificada; las cifras de una
captura o una app ociosa no son un benchmark de generación.
"""
import argparse
import json
import os
from pathlib import Path
import re
import subprocess
import time

from prepare_models import LAB


def parse_temperature(text):
    match = re.search(r"^\s*temperature:\s*(-?\d+)", text, re.MULTILINE)
    return int(match[1]) / 10 if match else None


def parse_pss(text):
    match = re.search(r"TOTAL PSS:\s*(\d+)", text)
    if not match:
        match = re.search(r"^\s*TOTAL\s+(\d+)", text, re.MULTILINE)
    return int(match[1]) * 1024 if match else None


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--serial", required=True)
    parser.add_argument("--run-id", required=True)
    parser.add_argument("--duration", type=int, default=60)
    parser.add_argument("--adb", default=str(Path(os.environ.get("LOCALAPPDATA", "")) / "Android/sdk/platform-tools/adb.exe"))
    args = parser.parse_args()
    if args.duration < 1:
        raise ValueError("Duración inválida")
    def shell(*command):
        result = subprocess.run([args.adb, "-s", args.serial, "shell", *command], capture_output=True, text=True, timeout=20)
        return result.stdout if result.returncode == 0 else ""
    if shell("getprop", "ro.kernel.qemu").strip() == "1":
        raise ValueError("La medición de rendimiento requiere un equipo físico")
    abi = shell("getprop", "ro.product.cpu.abilist").strip()
    if "arm64-v8a" not in abi:
        raise ValueError("No se detectó un equipo ARM64 físico autorizado")
    result = {"run_id": args.run_id, "model": shell("getprop", "ro.product.model").strip(),
              "android": shell("getprop", "ro.build.version.release").strip(), "abi": abi,
              "kind": "external_device_sampler", "sampled_pss_peak_bytes": None,
              "first_sound_ms": None, "audible_dropouts": None, "inference_run_verified": False,
              "samples": []}
    LAB.mkdir(parents=True, exist_ok=True)
    path = LAB / f"android-metrics-{time.time_ns()}.json"
    started = time.monotonic()
    while time.monotonic() - started < args.duration:
        mem = shell("dumpsys", "meminfo", "com.caa.app_comunicacion_caa")
        battery = shell("dumpsys", "battery")
        thermal = shell("dumpsys", "thermalservice")
        pss = parse_pss(mem)
        status = re.search(r"Thermal Status:\s*(\d+)", thermal)
        result["samples"].append({"elapsed_ms": (time.monotonic()-started)*1000,
            "process_pss_bytes": pss, "battery_temperature_c": parse_temperature(battery),
            "thermal_status": int(status[1]) if status else None,
            "thermal_sensor_report": thermal or None})
        if pss is not None:
            result["sampled_pss_peak_bytes"] = max(result["sampled_pss_peak_bytes"] or 0, pss)
        path.write_text(json.dumps(result, ensure_ascii=False, indent=2), encoding="utf-8")
        time.sleep(1)
    print(path)


if __name__ == "__main__":
    main()
