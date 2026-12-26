"""Adaptación experimental: ignorar EOS en los primeros seis frames.

Referencia de comportamiento, no copia del runtime PyTorch:
https://github.com/kyutai-labs/pocket-tts/blob/main/pocket_tts/models/tts_model.py
TTSModel._MIN_FRAMES_BEFORE_EOS y _autoregressive_generation.
No modifica los archivos fijados del exportador ni sus pesos.
"""
import numpy as np


class EarlyEosGuard:
    def __init__(self, session, minimum_frames=6):
        self.session = session
        self.minimum_frames = minimum_frames
        self.step = 0
        self.trace = []

    def __getattr__(self, name):
        return getattr(self.session, name)

    def run(self, output_names, inputs, *args, **kwargs):
        outputs = self.session.run(output_names, inputs, *args, **kwargs)
        sequence = inputs["sequence"]
        text = inputs["text_embeddings"]
        if text.shape[1] > 0:
            self.step = 0
            self.trace = []
        elif sequence.shape[1] > 0:
            logit = float(outputs[1][0][0])
            suppressed = self.step < self.minimum_frames
            self.trace.append({"step": self.step, "original_eos_logit": logit,
                               "eos_suppressed": suppressed})
            if suppressed:
                outputs = list(outputs)
                outputs[1] = np.full_like(outputs[1], -np.inf)
            self.step += 1
        return outputs
