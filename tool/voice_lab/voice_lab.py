"""Banco local. Inspect no usa voz; evaluate exige la autorización ligada al WAV.

Las cifras de este programa describen el proceso de la computadora, no Android.
"""
from __future__ import annotations

import argparse
import csv
import hashlib
import importlib.util
import json
import os
from pathlib import Path
import platform
import threading
import time
import wave

from prepare_models import LAB, MANIFEST, ROOT, prepare, digest

CONTRACT = Path(__file__).with_name("consent_contract.json")
CORPUS = Path(__file__).with_name("corpus_es.json")


def validate_sample(sample_dir: Path) -> tuple[Path, dict]:
    consent = json.loads((sample_dir / "consent.json").read_text(encoding="utf-8-sig"))
    contract = json.loads(CONTRACT.read_text(encoding="utf-8-sig"))
    required = {"adult_authorized": True, "owner_role": "father", "scope": "local_feasibility_test"}
    if consent.get("adult_authorized") is not True or any(consent.get(key) != value for key, value in required.items()):
        raise ValueError("La muestra no tiene la autorización adulta requerida")
    if (consent.get("terms_version") != contract["version"]
            or consent.get("terms_sha256") != contract["sha256"]
            or hashlib.sha256(consent.get("terms_text", "").encode()).hexdigest() != contract["sha256"]):
        raise ValueError("Las condiciones aceptadas no coinciden con esta prueba")
    path = sample_dir / "reference.wav"
    if digest(path) != consent.get("sample_sha256"):
        raise ValueError("La grabación no coincide con la muestra autorizada")
    with wave.open(str(path), "rb") as wav:
        if wav.getnchannels() != 1 or wav.getsampwidth() != 2:
            raise ValueError("Se necesita WAV mono PCM de 16 bits")
        duration = wav.getnframes() / wav.getframerate()
        if not 3 <= duration <= 15:
            raise ValueError("La duración no corresponde a la captura de esta prueba")
        if wav.getframerate() != consent.get("sample_rate"):
            raise ValueError("La frecuencia no coincide con el registro de la muestra")
        if (consent.get("channels") != 1 or consent.get("pcm_bits") != 16
                or abs(consent.get("duration_ms", -1) - duration * 1000) >= 1):
            raise ValueError("El formato o la duración no coincide con el registro")
    return path.resolve(), consent


class MemorySampler:
    def __init__(self):
        import psutil
        self.process = psutil.Process()
        self.peak = 0
        self.samples = 0
        self.stop_event = threading.Event()
        self.thread = threading.Thread(target=self._loop, daemon=True)

    def _loop(self):
        while not self.stop_event.is_set():
            self.peak = max(self.peak, self.process.memory_info().rss)
            self.samples += 1
            self.stop_event.wait(0.02)

    def __enter__(self):
        self.thread.start()
        return self

    def __exit__(self, *_):
        self.stop_event.set()
        self.thread.join()


def load_model(precision: str = "int8"):
    # No se consultan voces predefinidas ni servicios remotos durante la inferencia.
    os.environ["HF_HUB_OFFLINE"] = "1"
    os.environ["HF_DATASETS_OFFLINE"] = "1"
    manifest_path = MANIFEST if precision == "int8" else MANIFEST.with_name("model_manifest_fp32.json")
    manifest = json.loads(manifest_path.read_text(encoding="utf-8-sig"))
    prepare(LAB, manifest, False)
    module_path = LAB / "vendor" / "pocket_tts_onnx.py"
    spec = importlib.util.spec_from_file_location("pinned_pocket", module_path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    start = time.perf_counter()
    model = module.PocketTTSOnnx(models_dir=str(LAB / "models"), language="spanish", precision=precision, device="cpu")
    return model, manifest, (time.perf_counter() - start) * 1000


def inspect() -> None:
    import onnxruntime as ort
    with MemorySampler() as memory:
        model, manifest, load_ms = load_model()
        sessions = {}
        for name in ["flow_lm_main", "flow_lm_flow", "mimi_encoder", "mimi_decoder", "text_conditioner"]:
            session = getattr(model, name)
            sessions[name] = {"providers": session.get_providers(), "inputs": [
                {"name": node.name, "type": node.type, "shape": node.shape} for node in session.get_inputs()
            ], "outputs": [{"name": node.name, "type": node.type, "shape": node.shape} for node in session.get_outputs()]}
        tokens = [{"id": item["id"], "tokens": model.tokenizer.Encode(item["text"])}
                  for item in json.loads(CORPUS.read_text(encoding="utf-8"))]
    report = {"stage": "host_model_load_and_tokenizer_only", "device_kind": "computer",
              "model_revision": manifest["revision"], "python": platform.python_version(),
              "onnxruntime": ort.__version__, "load_ms": load_ms,
              "host_process_rss_peak_sampled_bytes": memory.peak, "memory_sampling_interval_ms": 20,
              "memory_samples": memory.samples, "sessions": sessions, "corpus_tokens": tokens,
              "voice_used": False, "speech_generated": False, "intelligibility": "not_evaluated"}
    output = LAB / "model_inspection.json"
    output.write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding="utf-8")
    print(json.dumps({"report": str(output), "loaded_sessions": len(sessions),
                      "tokenized_cases": len(tokens), "intelligibility": "not_evaluated"}, indent=2))


def evaluate(sample_dir: Path, repeats: int, minimum_eos_frames: int = 0,
             precision: str = "int8", case_ids: list[str] | None = None,
             normalize_prompt_end: bool = False) -> None:
    import numpy as np
    import soundfile as sf
    sample, consent = validate_sample(sample_dir)
    corpus = json.loads(CORPUS.read_text(encoding="utf-8"))
    if case_ids:
        requested = set(case_ids)
        known = {item["id"] for item in corpus}
        if requested - known:
            raise ValueError("Hay identificadores de casos desconocidos")
        corpus = [item for item in corpus if item["id"] in requested]
    run = LAB / "runs" / f"host-{time.time_ns()}"
    run.mkdir(parents=True)
    results = []
    with MemorySampler() as memory:
        model, manifest, load_ms = load_model(precision)
        if minimum_eos_frames:
            from eos_guard import EarlyEosGuard
            model.flow_lm_main = EarlyEosGuard(model.flow_lm_main, minimum_eos_frames)
        start = time.perf_counter()
        preprocessing = {"method": "none"}
        if normalize_prompt_end:
            from prompt_pause import end_on_pause
            audio = model._load_audio(sample)
            processed = end_on_pause(audio, model.sample_rate)
            embeddings = model.mimi_encoder.run(None, {"audio": processed})[0]
            voice_state = model.prepare_voice_state(embeddings)
            preprocessing = {"method": "end_on_pause_numpy", "pause_sec": 0.08,
                "fade_sec": 0.02, "floor_db": 35.0, "input_samples": audio.shape[-1],
                "processed_samples": processed.shape[-1],
                "processed_float32_sha256": hashlib.sha256(processed.tobytes()).hexdigest()}
        else:
            voice_state = model.prepare_voice_state(str(sample))
        # Reutilizar exactamente este acondicionamiento sin buscar voces por red.
        model._voice_state_cache[str(sample)] = model._clone_state(voice_state)
        conditioning_ms = (time.perf_counter() - start) * 1000
        for repeat in range(repeats):
            for item in corpus:
                seed = 1000 + repeat
                np.random.seed(seed)
                chunks, arrivals = [], []
                started = time.perf_counter()
                for chunk in model.stream(item["text"], voice=str(sample), max_frames=300):
                    if not np.isfinite(chunk).all():
                        raise ValueError(f"Audio no finito: {item['id']}")
                    chunks.append(chunk)
                    arrivals.append((time.perf_counter() - started) * 1000)
                elapsed_ms = (time.perf_counter() - started) * 1000
                if not chunks:
                    raise ValueError(f"Audio vacío: {item['id']}")
                audio = np.concatenate(chunks)
                name = f"{item['id']}-{repeat+1}.wav"
                sf.write(run / name, audio, model.sample_rate, subtype="PCM_16")
                results.append({"id": item["id"], "repeat": repeat+1, "text": item["text"],
                    "critical": item["critical"], "seed": seed, "wav": name,
                    "wav_sha256": digest(run / name), "first_chunk_ready_ms": arrivals[0],
                    "generation_ms": elapsed_ms, "audio_duration_ms": len(audio) * 1000 / model.sample_rate,
                    "chunk_arrivals_ms": arrivals, "acoustic_onset_ms": None,
                    "audible_dropouts": None, "content_review": "pending",
                    "eos_trace": getattr(model.flow_lm_main, "trace", None)})
                print(f"Generado {name}; revisión de contenido pendiente", flush=True)
                report = {"stage": "host_generation_pending_human_review", "model_revision": manifest["revision"],
                    "sample_sha256": consent["sample_sha256"], "terms_sha256": consent["terms_sha256"],
                    "runtime_variant": ("fp32_" if precision == "fp32" else "") +
                        ("early_eos_guard" if minimum_eos_frames else "exporter_unmodified") +
                        ("_paused_prompt" if normalize_prompt_end else ""),
                    "reference_preprocessing": preprocessing,
                    "minimum_eos_frames": minimum_eos_frames,
                    "generation_settings": {"precision": precision, "temperature": model.temperature,
                        "lsd_steps": model.lsd_steps, "max_frames": 300},
                    "load_ms": load_ms, "voice_conditioning_ms": conditioning_ms,
                    "host_process_rss_peak_sampled_bytes": memory.peak,
                    "memory_sampling_interval_ms": 20, "audio_playback_measured": False,
                    "android_measurements": None, "integration_approved": False, "cases": results}
                (run / "results.json").write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding="utf-8")
    with (run / "human_review.csv").open("w", newline="", encoding="utf-8-sig") as stream:
        writer = csv.DictWriter(stream, fieldnames=["id", "repeat", "wav", "expected_text", "critical",
                                                    "heard_text", "content_ok", "voice_similarity_ok", "notes"])
        writer.writeheader()
        for result in results:
            writer.writerow({"id": result["id"], "repeat": result["repeat"], "wav": result["wav"],
                             "expected_text": result["text"], "critical": result["critical"]})
    print(f"Audios y hoja de revisión: {run}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)
    sub.add_parser("inspect")
    evaluation = sub.add_parser("evaluate")
    evaluation.add_argument("--sample-dir", type=Path, required=True)
    evaluation.add_argument("--repeats", type=int, choices=range(1, 6), default=2)
    evaluation.add_argument("--minimum-eos-frames", type=int, choices=[0, 6], default=0,
                            help="0: exportador original; 6: protección experimental del inicio")
    evaluation.add_argument("--precision", choices=["int8", "fp32"], default="int8")
    evaluation.add_argument("--case-id", action="append", help="Limitar la comparación a casos del corpus")
    evaluation.add_argument("--normalize-prompt-end", action="store_true")
    args = parser.parse_args()
    if args.command == "inspect": inspect()
    else: evaluate(args.sample_dir, args.repeats, args.minimum_eos_frames, args.precision,
                   args.case_id, args.normalize_prompt_end)


if __name__ == "__main__":
    main()
