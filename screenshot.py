#!/usr/bin/env -S uv run --script
# /// script
# dependencies = ["pillow", "numpy"]
# ///
"""Cut out the middle of a wide screenshot, leaving a thin diagonal transparent slice."""

import argparse

import numpy as np
from PIL import Image

p = argparse.ArgumentParser(description=__doc__)
p.add_argument("src")
p.add_argument("dst", nargs="?", help="defaults to overwriting src")
p.add_argument("--keep", type=int, default=640, help="width to keep on each side")
p.add_argument("--gap", type=float, default=10, help="width of the transparent slice")
p.add_argument("--slant", type=float, default=40, help="horizontal lean from top to bottom")
args = p.parse_args()

a = np.asarray(Image.open(args.src).convert("RGBA")).astype(float)
h, w, _ = a.shape
assert 2 * args.keep <= w, f"image is only {w}px wide"
y, x = np.mgrid[0:h, 0 : 2 * args.keep].astype(float)
line = args.keep + args.slant * (0.5 - y / (h - 1))  # "/" diagonal
cov_l = np.clip(line - args.gap / 2 - x + 0.5, 0, 1)  # antialiased edge coverage
cov_r = np.clip(x - (line + args.gap / 2) + 0.5, 0, 1)
yi, xi = y.astype(int), x.astype(int)
left, right = a[yi, xi], a[yi, xi + w - 2 * args.keep]
out = np.where((cov_l > 0)[..., None], left, right)
out[..., 3] = left[..., 3] * cov_l + right[..., 3] * cov_r
Image.fromarray(out.round().astype(np.uint8)).save(args.dst or args.src, optimize=True)
