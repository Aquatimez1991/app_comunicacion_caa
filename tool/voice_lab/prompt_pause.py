"""Pausa final equivalente a end_on_pause de Pocket TTS, expresada en NumPy.

Parámetros de referencia del runtime original, consultados el 2026-11-01:
https://github.com/kyutai-labs/pocket-tts/blob/main/pocket_tts/data/audio_utils.py
No sobrescribe la grabación ni altera su registro de autorización.
"""
import numpy as np


def end_on_pause(audio, sample_rate, pause_sec=0.08, fade_sec=0.02, floor_db=35.0):
    frame = max(1, int(0.02 * sample_rate))
    count = audio.shape[-1] // frame
    if count == 0:
        return audio.copy()
    windows = audio[..., :count * frame].reshape(-1, count, frame)
    rms = np.sqrt(np.mean(windows ** 2, axis=(0, 2)))
    db = 20 * np.log10(rms + 1e-12)
    loud = np.flatnonzero(db > db.max() - floor_db)
    end = (int(loud[-1]) + 1) * frame
    result = audio[..., :end].copy()
    fade = min(int(fade_sec * sample_rate), end)
    if fade:
        result[..., end - fade:] *= np.linspace(1, 0, fade, dtype=result.dtype)
    pause = np.zeros((*result.shape[:-1], int(pause_sec * sample_rate)), dtype=result.dtype)
    return np.concatenate([result, pause], axis=-1)
