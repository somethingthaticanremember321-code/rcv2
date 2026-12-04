#!/usr/bin/env python3
"""
Slices 12 (2x2 quadrant) editorial botanical illustration sheets into 48 crisp
Xcode Assets.xcassets imagesets for Yuck! v4.0.0.
Uses a 3% inner trim per quadrant so any thin grid divider lines or edge bleed are excluded.
"""
import json
import os
import sys
from PIL import Image

SHEET_MANIFEST = {
    "sheet_01_onboarding_hero": [
        "art_ob_welcome_botanical",
        "art_ob_label_magnifying",
        "art_ob_shield_calibrate",
        "art_ob_pantry_glow",
    ],
    "sheet_02_goals": [
        "art_goal_clean_eat",
        "art_goal_radiant_skin",
        "art_goal_gut_balance",
        "art_goal_family_safe",
    ],
    "sheet_03_diets": [
        "art_diet_wholefood",
        "art_diet_plantbased",
        "art_diet_lowsugar",
        "art_diet_glutenfree",
    ],
    "sheet_04_skin_types": [
        "art_skin_oily_drop",
        "art_skin_dry_petal",
        "art_skin_sensitive_leaf",
        "art_skin_balanced_dew",
    ],
    "sheet_05_toxin_shields": [
        "art_shield_seed_oil",
        "art_shield_synthetic_dye",
        "art_shield_endocrine",
        "art_shield_ultra_proc",
    ],
    "sheet_06_verdict_moods": [
        "art_verdict_excellent",
        "art_verdict_good",
        "art_verdict_poor",
        "art_verdict_bad",
    ],
    "sheet_07_categories_food": [
        "art_cat_snacks",
        "art_cat_drinks",
        "art_cat_breakfast",
        "art_cat_pantry",
    ],
    "sheet_08_categories_care": [
        "art_cat_skincare",
        "art_cat_haircare",
        "art_cat_bodycare",
        "art_cat_dairy",
    ],
    "sheet_09_scanner_modes": [
        "art_scan_barcode_beam",
        "art_scan_ocr_lens",
        "art_scan_compare_scale",
        "art_scan_camera_warmup",
    ],
    "sheet_10_checklist_swaps": [
        "art_swap_upgrade_arrow",
        "art_swap_winner_crown",
        "art_swap_basket_clean",
        "art_swap_celebration",
    ],
    "sheet_11_dietitian_reports": [
        "art_ai_dietitian_emblem",
        "art_ai_chemist_flask",
        "art_report_trend_leaf",
        "art_report_pantry_grade",
    ],
    "sheet_12_paywall_empty": [
        "art_paywall_pro_botanical",
        "art_empty_pantry_jar",
        "art_empty_checklist_sprout",
        "art_share_crest",
    ],
}

def slice_all(sheets_dir: str, assets_dir: str, out_size: int = 768) -> int:
    count = 0
    for sheet_key, names in SHEET_MANIFEST.items():
        # Match png or jpg/webp
        src_path = None
        for ext in (".png", ".jpg", ".jpeg", ".webp"):
            candidate = os.path.join(sheets_dir, f"{sheet_key}{ext}")
            if os.path.isfile(candidate):
                src_path = candidate
                break
        if not src_path:
            print(f"MISSING sheet: {sheet_key} in {sheets_dir}", file=sys.stderr)
            continue

        img = Image.open(src_path).convert("RGBA")
        w, h = img.size
        qw, qh = w // 2, h // 2
        pad_x = int(qw * 0.035)
        pad_y = int(qh * 0.035)

        coords = [
            (pad_x, pad_y, qw - pad_x, qh - pad_y),                 # Top-Left
            (qw + pad_x, pad_y, w - pad_x, qh - pad_y),             # Top-Right
            (pad_x, qh + pad_y, qw - pad_x, h - pad_y),             # Bottom-Left
            (qw + pad_x, qh + pad_y, w - pad_x, h - pad_y),         # Bottom-Right
        ]

        for name, box in zip(names, coords):
            crop = img.crop(box).resize((out_size, out_size), Image.LANCZOS)
            imageset_dir = os.path.join(assets_dir, f"{name}.imageset")
            os.makedirs(imageset_dir, exist_ok=True)
            out_png = os.path.join(imageset_dir, f"{name}.png")
            crop.save(out_png, "PNG")
            contents = {
                "images": [
                    {
                        "filename": f"{name}.png",
                        "idiom": "universal",
                        "scale": "1x",
                    }
                ],
                "info": {"author": "xcode", "version": 1},
            }
            with open(os.path.join(imageset_dir, "Contents.json"), "w", encoding="utf-8") as f:
                json.dump(contents, f, indent=2)
            count += 1
            print(f"Sliced {name} <- {sheet_key} ({box})")

    print(f"Total sliced assets: {count} / 48")
    return count

if __name__ == "__main__":
    base = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    sheets_dir = os.path.join(base, "tools", "quadrant_sheets")
    assets_dir = os.path.join(base, "ios_swift", "Yuck", "Resources", "Assets.xcassets")
    sliced = slice_all(sheets_dir, assets_dir)
    sys.exit(0 if sliced == 48 else 1)
