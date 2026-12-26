import unittest
import numpy as np
from prompt_pause import end_on_pause


class PromptPauseTests(unittest.TestCase):
    def test_fades_speech_and_appends_pause_without_mutating_reference(self):
        audio = np.ones((1, 1, 24000), dtype=np.float32)
        before = audio.copy()
        result = end_on_pause(audio, 24000)
        np.testing.assert_array_equal(audio, before)
        self.assertEqual(result.shape, (1, 1, 25920))
        self.assertEqual(result[0, 0, 23999], 0)
        self.assertEqual(result[0, 0, 23520], 1)
        self.assertTrue(np.all(result[..., -1920:] == 0))

    def test_replaces_long_trailing_silence_with_reference_pause(self):
        audio = np.concatenate([np.ones(24000), np.zeros(24000)]).astype(np.float32)[None, None]
        result = end_on_pause(audio, 24000)
        self.assertEqual(result.shape[-1], 25920)

    def test_short_input_is_copied(self):
        audio = np.ones((1, 1, 100), dtype=np.float32)
        result = end_on_pause(audio, 24000)
        np.testing.assert_array_equal(result, audio)
        self.assertIsNot(result, audio)


if __name__ == "__main__":
    unittest.main()
