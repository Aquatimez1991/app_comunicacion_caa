"""Verifica la revisión contra los WAV y resume valoraciones, sin reinterpretarlas."""
import argparse
from collections import Counter
import json
from pathlib import Path
import time

from prepare_models import LAB, digest

CONTENT = {"pending", "correct", "negation_error", "need_error", "cut", "unintelligible", "other_error"}


def summarize(review: dict, runs_root: Path = LAB / "runs") -> dict:
    if review.get("kind") != "human_review" or not isinstance(review.get("cases"), list):
        raise ValueError("Formato de revisión no reconocido")
    runs_root = runs_root.resolve()
    reports, groups, seen = {}, {}, set()
    for row in review["cases"]:
        run_name = row["run"]
        run = (runs_root / run_name).resolve()
        if run.parent != runs_root:
            raise ValueError("Ruta de ensayo no válida")
        if run_name not in reports:
            reports[run_name] = json.loads((run / "results.json").read_text(encoding="utf-8"))
            groups[run_name] = {"variant": reports[run_name].get("runtime_variant", "exporter_unmodified"),
                "content": Counter(), "similarity": Counter(), "critical_total": 0,
                "critical_reviewed": 0, "critical_correct": 0, "failures": []}
        key = (run_name, row["id"], row["repeat"])
        if key in seen:
            raise ValueError("Caso duplicado en la revisión")
        seen.add(key)
        originals = [item for item in reports[run_name]["cases"]
                     if (item["id"], item["repeat"]) == key[1:]]
        if len(originals) != 1:
            raise ValueError("Caso no reconocido en el ensayo")
        original = originals[0]
        audio = (run / original["wav"]).resolve()
        if audio.parent != run:
            raise ValueError("Ruta de audio no válida")
        if row["wav_sha256"] != original["wav_sha256"] or digest(audio) != row["wav_sha256"]:
            raise ValueError("La valoración no corresponde al WAV original")
        if row["content"] not in CONTENT or row["similarity"] not in {"pending", "yes", "no"}:
            raise ValueError("Valoración desconocida")
        if any(not isinstance(row.get(name), str) or len(row[name]) > 4096 for name in ["heard", "notes"]):
            raise ValueError("Texto de revisión no válido")
        group = groups[run_name]
        group["content"][row["content"]] += 1
        group["similarity"][row["similarity"]] += 1
        if original["critical"]:
            group["critical_total"] += 1
            group["critical_reviewed"] += row["content"] != "pending"
            group["critical_correct"] += row["content"] == "correct"
        if row["content"] not in {"pending", "correct"}:
            group["failures"].append({"id": row["id"], "repeat": row["repeat"],
                "critical": original["critical"], "expected": original["text"],
                "heard_by_reviewer": row["heard"], "category": row["content"], "notes": row["notes"]})
    for run_name, report in reports.items():
        expected = {(run_name, item["id"], item["repeat"]) for item in report["cases"]}
        if not expected.issubset(seen):
            raise ValueError("Faltan casos: deben conservarse también los pendientes")
        group = groups[run_name]
        group["content_gate"] = "failed" if group["failures"] else (
            "pending" if group["content"].get("pending", 0) else "reviewer_marked_all_correct")
    return {"review_kind": "user_supplied_human_review", "saved_at": review.get("saved_at"),
        "verified_case_count": len(seen), "wav_integrity_verified": True,
        "integration_approved": False, "android_generation_verified": False, "runs": groups}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("review", type=Path)
    args = parser.parse_args()
    if args.review.stat().st_size > 4 * 1024 * 1024:
        raise ValueError("Archivo de revisión demasiado grande")
    raw = args.review.read_bytes()
    summary = summarize(json.loads(raw.decode("utf-8-sig")))
    directory = LAB / "reviews" / f"human-{time.time_ns()}"
    directory.mkdir(parents=True)
    (directory / "review.json").write_bytes(raw)
    (directory / "summary.json").write_text(json.dumps(summary, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"Revisión verificada y conservada: {directory}")
    for name, group in summary["runs"].items():
        print(name, dict(group["content"]), "gate:", group["content_gate"])


if __name__ == "__main__":
    main()
