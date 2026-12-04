#!/usr/bin/env python3
"""
Formats the 6 downloaded full-resolution AI-generated Opal-style Yuck ASO screenshots
into Apple App Store Connect 6.7" (1290x2796) and 6.1" (1179x2556) PNGs.
"""
import os
from PIL import Image

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW_DIR = os.path.join(BASE, "tools", "aso_ai_raw")
OUT_67 = os.path.join(BASE, "tools", "aso_screenshots_6_7")
OUT_61 = os.path.join(BASE, "tools", "aso_screenshots_6_1")

os.makedirs(OUT_67, exist_ok=True)
os.makedirs(OUT_61, exist_ok=True)

for i in range(1, 7):
    raw_p = os.path.join(RAW_DIR, f"slide_{i}.png")
    im = Image.open(raw_p).convert("RGB")
    for target_dir, tw, th, suffix in [
        (OUT_67, 1290, 2796, "67"),
        (OUT_61, 1179, 2556, "61"),
    ]:
        src_ratio = im.width / im.height
        dst_ratio = tw / th
        if src_ratio > dst_ratio:
            new_w = int(im.height * dst_ratio)
            left = (im.width - new_w) // 2
            cropped = im.crop((left, 0, left + new_w, im.height))
        else:
            new_h = int(im.width / dst_ratio)
            top = (im.height - new_h) // 2
            cropped = im.crop((0, top, im.width, top + new_h))
        final_im = cropped.resize((tw, th), Image.LANCZOS)
        out_path = os.path.join(target_dir, f"yuck_v4_aso_{suffix}_{i}.png")
        final_im.save(out_path, "PNG")
    print(f"Formatted Slide {i}: source={im.size} -> 1290x2796 & 1179x2556")
