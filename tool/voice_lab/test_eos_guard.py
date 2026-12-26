import unittest
import numpy as np
from eos_guard import EarlyEosGuard


class FakeSession:
    def __init__(self):
        self.outputs = [np.zeros((1, 1, 32)), np.array([[-1.0]], dtype=np.float32)]

    def run(self, *_args, **_kwargs):
        return self.outputs


class EosGuardTests(unittest.TestCase):
    def test_ignores_first_six_logits_without_modifying_session_output(self):
        session = FakeSession()
        guard = EarlyEosGuard(session)
        inputs = {"sequence": np.zeros((1, 1, 32)), "text_embeddings": np.zeros((1, 0, 1024))}
        for _ in range(6):
            self.assertTrue(np.isneginf(guard.run(None, inputs)[1][0][0]))
        self.assertEqual(guard.run(None, inputs)[1][0][0], -1.0)
        self.assertEqual(session.outputs[1][0][0], -1.0)
        self.assertEqual(len(guard.trace), 7)

    def test_prefill_resets_guard_for_next_sentence(self):
        guard = EarlyEosGuard(FakeSession())
        step = {"sequence": np.zeros((1, 1, 32)), "text_embeddings": np.zeros((1, 0, 1024))}
        for _ in range(7):
            guard.run(None, step)
        prefill = {"sequence": np.zeros((1, 0, 32)), "text_embeddings": np.zeros((1, 5, 1024))}
        self.assertEqual(guard.run(None, prefill)[1][0][0], -1.0)
        self.assertEqual(guard.step, 0)
        self.assertTrue(np.isneginf(guard.run(None, step)[1][0][0]))


if __name__ == "__main__":
    unittest.main()
