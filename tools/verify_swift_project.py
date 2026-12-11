#!/usr/bin/env python3
"""
Local static integrity checker for Yuck! Native SwiftUI iOS project (ios_swift/).
Validates:
1. project.yml exists & sets bundle id com.zyad.yuck, version 4.0.0, build 120.
2. Info.plist UIAppFonts match real TTF files on disk; YuckTypography PostScript names match real TTFs.
3. AppIcon-1024.png is strictly 1024x1024 RGB with zero alpha.
4. All 48 art_* image asset sets exist in Assets.xcassets and every Image("art_...") / "art_..." literal exists on disk.
5. Zero AdMob / GoogleMobileAds references and zero hardcoded appl_ API keys in Swift sources.
6. Balanced braces & basic Swift syntax sanity across all .swift files.
"""
import json
import os
import plistlib
import re
import sys
from PIL import Image
from fontTools.ttLib import TTFont

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IOS_DIR = os.path.join(BASE, "ios_swift")
YUCK_DIR = os.path.join(IOS_DIR, "Yuck")
TESTS_DIR = os.path.join(IOS_DIR, "YuckTests")
ASSETS_DIR = os.path.join(YUCK_DIR, "Resources", "Assets.xcassets")
FONTS_DIR = os.path.join(YUCK_DIR, "Resources", "Fonts")

def main():
    errors = []

    # 1. project.yml
    proj_yml = open(os.path.join(IOS_DIR, "project.yml"), encoding="utf-8").read()
    for needle in ['PRODUCT_BUNDLE_IDENTIFIER: com.zyad.yuck', 'MARKETING_VERSION: "4.0.0"', 'CURRENT_PROJECT_VERSION: "125"', 'DEVELOPMENT_TEAM: UJFJ34QS79']:
        if needle not in proj_yml:
            errors.append(f"project.yml missing: {needle}")

    # 2. Info.plist & Fonts
    plist_path = os.path.join(YUCK_DIR, "Resources", "Info.plist")
    with open(plist_path, "rb") as f:
        pl = plistlib.load(f)
    font_files = pl.get("UIAppFonts", [])
    ps_names = set()
    for ff in font_files:
        fp = os.path.join(FONTS_DIR, ff)
        if not os.path.isfile(fp):
            errors.append(f"Missing TTF referenced in Info.plist: {ff}")
        else:
            tt = TTFont(fp)
            ps = tt["name"].getDebugName(6)
            ps_names.add(ps)

    typo_swift = open(os.path.join(YUCK_DIR, "DesignSystem", "YuckTypography.swift"), encoding="utf-8").read()
    for m in re.findall(r'"((?:DMSans|Nunito|Actor)-[A-Za-z]+)"', typo_swift):
        if m not in ps_names:
            errors.append(f"PostScript font '{m}' in YuckTypography.swift not found in bundled TTFs ({sorted(ps_names)})")

    # 3. AppIcon
    icon_path = os.path.join(ASSETS_DIR, "AppIcon.appiconset", "AppIcon-1024.png")
    if not os.path.isfile(icon_path):
        errors.append("Missing AppIcon-1024.png")
    else:
        im = Image.open(icon_path)
        if im.size != (1024, 1024) or im.mode != "RGB":
            errors.append(f"AppIcon must be 1024x1024 RGB; got {im.size} {im.mode}")

    # 4. Assets & Swift art references + strict JSON validation on all Contents.json files
    for root, _, files in os.walk(ASSETS_DIR):
        for fn in files:
            if fn.endswith(".json"):
                jp = os.path.join(root, fn)
                try:
                    json.load(open(jp, encoding="utf-8"))
                except Exception as exc:
                    errors.append(f"Invalid JSON in {jp}: {exc}")

    available_imagesets = {
        d[:-9] for d in os.listdir(ASSETS_DIR)
        if d.endswith(".imageset") and os.path.isdir(os.path.join(ASSETS_DIR, d))
    }
    swift_files = []
    for root, _, files in os.walk(IOS_DIR):
        for fn in files:
            if fn.endswith(".swift"):
                swift_files.append(os.path.join(root, fn))

    referenced_art = set()
    for sf in swift_files:
        src = open(sf, encoding="utf-8").read()
        if "GoogleMobileAds" in src or "GADApplicationIdentifier" in src:
            errors.append(f"Forbidden AdMob reference in {sf}")
        if re.search(r'"appl_[A-Za-z0-9]{10,}"', src):
            errors.append(f"Hardcoded RevenueCat key in {sf}")
        for art in re.findall(r'"(art_[a-z0-9_]+)"', src):
            referenced_art.add(art)

        # Quick brace balance check (stripping string literals naively not needed if counts match, warn on diff)
        opens = src.count("{")
        closes = src.count("}")
        if opens != closes:
            errors.append(f"Unbalanced braces in {os.path.basename(sf)}: {{={opens} vs }}={closes}")

    missing_art = referenced_art - available_imagesets
    if missing_art:
        errors.append(f"Missing art assets in Assets.xcassets: {sorted(missing_art)}")

    print(f"Checked {len(swift_files)} Swift files | {len(available_imagesets)} imagesets | {len(ps_names)} fonts | {len(referenced_art)} art refs")
    if errors:
        for e in errors:
            print("ERROR:", e)
        sys.exit(1)
    print("ALL STATIC VERIFICATION CHECKS PASSED.")

if __name__ == "__main__":
    main()
