"""Strip solid studio backgrounds from all 48 Yuck! illustration PNGs -> clean alpha cutouts
with border flood-fill + anti-aliased halo decontamination + verification contact sheets."""

from collections import deque
import glob
import os
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
ASSETS_DIR = os.path.join(REPO_ROOT, "ios_swift", "Yuck", "Resources", "Assets.xcassets")
OUT_VERIFY_DIR = r"C:\Users\zyad1\.gemini\antigravity\brain\772bda82-e3f8-4596-a48d-76076251e482\scratch"


def strip_background(im: Image.Image) -> Image.Image:
    rgba = im.convert("RGBA")
    arr = np.array(rgba, dtype=np.float32)
    h, w, _ = arr.shape
    rgb = arr[:, :, :3]

    # Sample top, bottom, left, right 10px border to find dominant studio backdrop RGB
    border = np.concatenate([
        rgb[:10, :, :].reshape(-1, 3),
        rgb[-10:, :, :].reshape(-1, 3),
        rgb[:, :10, :].reshape(-1, 3),
        rgb[:, -10:, :].reshape(-1, 3),
    ], axis=0)
    bg_rgb = np.median(border, axis=0)

    # Distance to detected backdrop + saturation guard (only fill low-chroma light studio background)
    diff = np.linalg.norm(rgb - bg_rgb, axis=2)
    sat = rgb.max(axis=2) - rgb.min(axis=2)
    lum = rgb.mean(axis=2)
    is_bg_candidate = (diff <= 34.0) & (sat <= 34.0) & (lum >= 185.0)

    # BFS flood-fill starting from all image perimeter pixels that look like background
    visited = np.zeros((h, w), dtype=bool)
    q = deque()

    for x in range(w):
        if is_bg_candidate[0, x]:
            visited[0, x] = True
            q.append((0, x))
        if is_bg_candidate[h - 1, x] and not visited[h - 1, x]:
            visited[h - 1, x] = True
            q.append((h - 1, x))
    for y in range(h):
        if is_bg_candidate[y, 0] and not visited[y, 0]:
            visited[y, 0] = True
            q.append((y, 0))
        if is_bg_candidate[y, w - 1] and not visited[y, w - 1]:
            visited[y, w - 1] = True
            q.append((y, w - 1))

    while q:
        cy, cx = q.popleft()
        for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
            if 0 <= ny < h and 0 <= nx < w and not visited[ny, nx] and is_bg_candidate[ny, nx]:
                visited[ny, nx] = True
                q.append((ny, nx))

    # Build alpha channel: 0 on flood-filled background, 255 inside subject
    alpha = np.where(visited, 0.0, 255.0).astype(np.float32)

    # Feather a 2px transition ring adjacent to background to eliminate light fringe halos
    visited_u8 = (visited.astype(np.uint8) * 255)
    dilated = np.array(Image.fromarray(visited_u8).filter(ImageFilter.MaxFilter(5))) > 0
    edge_band = dilated & (~visited)

    edge_t = np.clip((diff - 14.0) / 36.0, 0.0, 1.0)
    # Only fade out neutral-ish pixels close to bg color on the 2px rim; keep saturated dark outlines solid
    low_sat_rim = edge_band & (diff <= 48.0) & (sat <= 42.0) & (lum >= 170.0)
    alpha = np.where(low_sat_rim, edge_t * 255.0, alpha)

    # Decontaminate residual studio backdrop color from partially transparent rim pixels
    a_norm = np.clip(alpha / 255.0, 0.0, 1.0)
    partial = (a_norm > 0.05) & (a_norm < 0.99)
    decontam_rgb = rgb.copy()
    for c in range(3):
        decontam_rgb[:, :, c] = np.where(
            partial,
            np.clip((rgb[:, :, c] - (1.0 - a_norm) * bg_rgb[c]) / np.maximum(a_norm, 0.08), 0.0, 255.0),
            rgb[:, :, c],
        )

    out_arr = np.dstack([decontam_rgb, alpha]).astype(np.uint8)
    cutout = Image.fromarray(out_arr, mode="RGBA")

    # Tight square re-centering with 6% padding so illustrations look bold at any SwiftUI size
    alpha_mask = cutout.split()[3]
    bbox = alpha_mask.getbbox()
    if bbox:
        cropped = cutout.crop(bbox)
        cw, ch = cropped.size
        side = int(max(cw, ch) * 1.12)
        square = Image.new("RGBA", (side, side), (0, 0, 0, 0))
        square.paste(cropped, ((side - cw) // 2, (side - ch) // 2), cropped)
        cutout = square.resize((768, 768), Image.Resampling.LANCZOS)

    return cutout


def make_contact_sheet(paths: list[str], bg_hex: tuple[int, int, int, int], out_path: str) -> None:
    cols = 8
    rows = (len(paths) + cols - 1) // cols
    cell = 180
    sheet = Image.new("RGBA", (cols * cell, rows * cell), bg_hex)
    draw = ImageDraw.Draw(sheet)
    for idx, p in enumerate(paths):
        r, c = divmod(idx, cols)
        im = Image.open(p).convert("RGBA").resize((140, 140), Image.Resampling.LANCZOS)
        x = c * cell + 20
        y = r * cell + 12
        sheet.paste(im, (x, y), im)
        name = os.path.basename(p).replace("art_", "").replace(".png", "")[:18]
        text_col = (255, 255, 255, 220) if bg_hex[0] < 100 else (19, 94, 75, 220)
        draw.text((c * cell + 12, r * cell + 156), name, fill=text_col)
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    sheet.convert("RGB").save(out_path, quality=92)


def main() -> int:
    paths = sorted(glob.glob(os.path.join(ASSETS_DIR, "art_*.imageset", "*.png")))
    if not paths:
        print(f"ERROR: no art PNGs found under {ASSETS_DIR}")
        return 1

    print(f"Processing {len(paths)} art assets...")
    for p in paths:
        im = Image.open(p)
        cutout = strip_background(im)
        cutout.save(p, format="PNG", optimize=True)

    make_contact_sheet(paths, (19, 94, 75, 255), os.path.join(OUT_VERIFY_DIR, "cutout_verify_dark.png"))
    make_contact_sheet(paths, (244, 247, 246, 255), os.path.join(OUT_VERIFY_DIR, "cutout_verify_light.png"))
    print("Done. Saved contact sheets to scratch/.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
