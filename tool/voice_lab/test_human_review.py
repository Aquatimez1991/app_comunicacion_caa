import copy
import hashlib
import json
from pathlib import Path
import tempfile
import unittest

from import_human_review import summarize


class HumanReviewTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        run = self.root / "host-test"
        run.mkdir()
        payload = b"Synthetic fixture; not voice"
        (run / "no.wav").write_bytes(payload)
        self.digest = hashlib.sha256(payload).hexdigest()
        (run / "results.json").write_text(json.dumps({"cases": [{"id": "no", "repeat": 1,
            "wav": "no.wav", "wav_sha256": self.digest, "critical": True, "text": "No."}]}), encoding="utf-8")
        self.review = {"kind": "human_review", "integration_approved": True, "cases": [{
            "run": "host-test", "id": "no", "repeat": 1, "wav_sha256": self.digest,
            "content": "cut", "similarity": "yes", "heard": "ruido", "notes": "corte"}]}

    def test_failed_content_is_not_overridden_by_similarity_or_approval_flag(self):
        summary = summarize(self.review, self.root)
        self.assertEqual(summary["runs"]["host-test"]["content_gate"], "failed")
        self.assertEqual(summary["runs"]["host-test"]["critical_correct"], 0)
        self.assertFalse(summary["integration_approved"])

    def test_pending_review_is_not_a_failure_or_a_pass(self):
        self.review["cases"][0]["content"] = "pending"
        result = summarize(self.review, self.root)["runs"]["host-test"]
        self.assertEqual(result["content_gate"], "pending")
        self.assertEqual(result["critical_reviewed"], 0)

    def test_refuses_changed_audio(self):
        (self.root / "host-test/no.wav").write_bytes(b"modified")
        with self.assertRaisesRegex(ValueError, "WAV original"):
            summarize(self.review, self.root)

    def test_refuses_duplicate_review(self):
        self.review["cases"].append(copy.deepcopy(self.review["cases"][0]))
        with self.assertRaisesRegex(ValueError, "duplicado"):
            summarize(self.review, self.root)


if __name__ == "__main__":
    unittest.main()
