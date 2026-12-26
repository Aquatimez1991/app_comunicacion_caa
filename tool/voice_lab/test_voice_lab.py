"""Pruebas del vínculo autorización/audio con WAV sintético; no evalúan voces."""
import hashlib
import json
from pathlib import Path
import re
import tempfile
import unittest
import wave
import zipfile

from collect_android_metrics import parse_pss, parse_temperature
from prepare_models import ROOT, digest
from voice_lab import CONTRACT, validate_sample
from import_exported_sample import import_export


def current_terms():
    dart = (ROOT / "lib/features/voice_lab/voice_sample_service.dart").read_text(encoding="utf-8")
    block = re.search(r"const voiceTerms =\s*(.*?);\s*class VoiceSampleStatus", dart, re.S)[1]
    return "".join(re.findall(r"'([^']*)'", block))


class ConsentTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.directory = Path(self.temp.name)
        with wave.open(str(self.directory / "reference.wav"), "wb") as wav:
            wav.setnchannels(1)
            wav.setsampwidth(2)
            wav.setframerate(24000)
            wav.writeframes(bytes(24000 * 2 * 3))
        terms = current_terms()
        self.consent = {"adult_authorized": True, "owner_role": "father",
            "scope": "local_feasibility_test", "terms_version": "1", "terms_text": terms,
            "terms_sha256": hashlib.sha256(terms.encode()).hexdigest(),
            "sample_sha256": digest(self.directory / "reference.wav"),
            "sample_rate": 24000, "channels": 1, "pcm_bits": 16, "duration_ms": 3000}
        self.write_consent()

    def write_consent(self):
        (self.directory / "consent.json").write_text(json.dumps(self.consent), encoding="utf-8")

    def test_contract_matches_full_flutter_terms(self):
        contract = json.loads(CONTRACT.read_text(encoding="utf-8-sig"))
        self.assertEqual(contract["sha256"], self.consent["terms_sha256"])
        self.assertIn("las copias que yo haya exportado", current_terms())
        validate_sample(self.directory)

    def test_refuses_audio_modified_after_authorization(self):
        with (self.directory / "reference.wav").open("ab") as stream:
            stream.write(b"modified")
        with self.assertRaisesRegex(ValueError, "no coincide"):
            validate_sample(self.directory)

    def test_refuses_absent_or_false_adult_authorization(self):
        for value in [None, False, 1, "true"]:
            with self.subTest(value=value):
                self.consent["adult_authorized"] = value
                self.write_consent()
                with self.assertRaisesRegex(ValueError, "autorización adulta"):
                    validate_sample(self.directory)

    def test_refuses_changed_terms_even_with_original_hash(self):
        self.consent["terms_text"] += " modified"
        self.write_consent()
        with self.assertRaisesRegex(ValueError, "condiciones"):
            validate_sample(self.directory)

    def test_refuses_mismatched_audio_metadata(self):
        self.consent["duration_ms"] = 15000
        self.write_consent()
        with self.assertRaisesRegex(ValueError, "duración"):
            validate_sample(self.directory)

    def exported_zip(self, extra=None):
        archive = self.directory / "export.zip"
        with zipfile.ZipFile(archive, "w", compression=zipfile.ZIP_DEFLATED) as bundle:
            for name in ["reference.wav", "consent.json"]:
                bundle.write(self.directory / name, arcname=name)
            if extra:
                bundle.writestr(extra, "unexpected")
        return archive

    def test_imports_exported_pair_without_adb(self):
        root = self.directory / "samples"
        imported = import_export(self.exported_zip(), root)
        self.assertEqual(imported.parent, root)
        self.assertEqual(digest(imported / "reference.wav"), self.consent["sample_sha256"])
        self.assertTrue((self.directory / "reference.wav").is_file())

    def test_refuses_zip_paths_and_unexpected_contents(self):
        for extra in ["../outside.txt", "other-profile.wav"]:
            with self.subTest(extra=extra):
                with self.assertRaisesRegex(ValueError, "solo"):
                    import_export(self.exported_zip(extra), self.directory / "samples")
        self.assertFalse((self.directory / "outside.txt").exists())

    def test_invalid_authorization_leaves_no_imported_sample(self):
        self.consent["adult_authorized"] = False
        self.write_consent()
        root = self.directory / "samples"
        with self.assertRaisesRegex(ValueError, "autorización adulta"):
            import_export(self.exported_zip(), root)
        self.assertEqual(list(root.iterdir()), [])


class MeasurementParsingTests(unittest.TestCase):
    def test_pss_is_bytes_and_missing_is_not_zero(self):
        self.assertEqual(parse_pss(" TOTAL PSS: 12345 TOTAL RSS: 56789"), 12345 * 1024)
        self.assertEqual(parse_pss("     TOTAL    23456    999"), 23456 * 1024)
        self.assertIsNone(parse_pss("No process found"))

    def test_battery_temperature_is_separate_from_cpu(self):
        self.assertEqual(parse_temperature("  temperature: 317\n"), 31.7)
        self.assertIsNone(parse_temperature("Thermal Status: 0"))


if __name__ == "__main__":
    unittest.main()
