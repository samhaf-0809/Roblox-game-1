"""Makes out/ripples.png: soft wave crests on clear, joining up at the edges."""
import numpy as np, os
from PIL import Image
N = 512
y, x = np.mgrid[0:N, 0:N] / N * 2 * np.pi
rng = np.random.default_rng(4)
# Bend the space a little, then add waves that all fit a whole number of times.
u = x + 0.35 * np.sin(2 * y + 1) + 0.2 * np.sin(3 * x + y)
v = y + 0.35 * np.sin(2 * x) + 0.2 * np.sin(3 * y - x)
wave = np.zeros((N, N))
for _ in range(14):
    a, b = rng.integers(-7, 8, 2)
    wave += np.sin(a * u + b * v + rng.uniform(0, 6.28)) / (1 + 0.12 * np.hypot(a, b))
wave /= np.abs(wave).max()
crest = np.clip(1 - np.abs(wave) * 5.5, 0, 1) ** 1.6
dark = np.clip(-wave, 0, 1) * 0.35
alpha = np.maximum(crest * 0.85, dark)
tone = np.where(crest * 0.85 >= dark, 255, 20)
out = np.dstack([tone, tone, tone, alpha * 255]).astype("uint8")
Image.fromarray(out, "RGBA").save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "out", "ripples.png"))
