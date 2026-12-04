#!/usr/bin/env python3
"""
Generates 6 App Store Connect Emerald Spring Whisper screenshots in BOTH 6.7" (1290x2796)
and 6.1" (1179x2556) sizes using bundled DM Sans, Nunito, Actor fonts and our sliced
quadrant art illustrations — strictly cardless editorial visual craft, zero word clipping.
"""
import os
import textwrap
from PIL import Image, ImageDraw, ImageFont

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONTS = os.path.join(BASE, "ios_swift", "Yuck", "Resources", "Fonts")
ASSETS = os.path.join(BASE, "ios_swift", "Yuck", "Resources", "Assets.xcassets")
OUT_67 = os.path.join(BASE, "tools", "aso_screenshots_6_7")
OUT_61 = os.path.join(BASE, "tools", "aso_screenshots_6_1")

DEEP = (19, 94, 75)
VIBRANT = (76, 181, 114)
MINT = (161, 216, 181)
MIST = (204, 220, 219)
CANVAS = (247, 250, 250)
INK = (11, 46, 37)
SUBTLE = (75, 104, 96)
BAD = (201, 74, 61)
BAD_BG = (253, 242, 240)
SOFT_BAND = (237, 244, 243)
WHITE = (255, 255, 255)

def font(name, size):
    return ImageFont.truetype(os.path.join(FONTS, name), size)

def load_art(asset_name, size):
    p = os.path.join(ASSETS, f"{asset_name}.imageset", f"{asset_name}.png")
    return Image.open(p).convert("RGBA").resize((size, size), Image.LANCZOS)

def draw_slide(slide_num, w, h):
    s = w / 1290.0
    img = Image.new("RGB", (w, h), CANVAS)
    draw = ImageDraw.Draw(img)

    f_eyebrow = font("Actor-Regular.ttf", int(30 * s))
    f_h1 = font("DMSans-Black.ttf", int(88 * s))
    f_h2 = font("DMSans-Bold.ttf", int(46 * s))
    f_score = font("DMSans-Black.ttf", int(154 * s))
    f_num = font("DMSans-Bold.ttf", int(46 * s))
    f_body = font("Nunito-Bold.ttf", int(35 * s))
    f_sub = font("Nunito-Regular.ttf", int(31 * s))

    top_h = int(680 * s)
    draw.rectangle([(0, 0), (w, top_h)], fill=DEEP)

    slides = [
        {
            "eyebrow": "FOOD & SKINCARE BARCODE SCANNER",
            "title": "Spot hidden\ntoxins in 1 sec.",
            "sub": "Scan barcodes or back labels. Skip seed oils, Red 40 & parabens.",
        },
        {
            "eyebrow": "SIGNATURE BETTER-SCANS CHECKLIST",
            "title": "Upgrade every\npoor pantry pick.",
            "sub": "Items below 50 automatically pair with clean 80+ grocery swaps.",
        },
        {
            "eyebrow": "PERSONAL BLACKLIST & SKIN SHIELD",
            "title": "Zero seed oils.\nZero guesswork.",
            "sub": "Flag endocrine disruptors, dyes & pore-cloggers tailored to you.",
        },
        {
            "eyebrow": "BARCODE · LABEL OCR · SHELF COMPARE",
            "title": "Compare 2 items\nside by side.",
            "sub": "Instantly see which snack or moisturizer wins the shelf.",
        },
        {
            "eyebrow": "FULL-DEPTH AI DIETITIAN & CHEMIST",
            "title": "Clear answers,\nnot scare tactics.",
            "sub": "Custom pantry advice grounded in nutrition & INCI chemistry.",
        },
        {
            "eyebrow": "100% AD-FREE BOTANICAL CRAFT",
            "title": "No ad clutter.\nJust clean living.",
            "sub": "Start with 5 free scans. Try Yuck Pro free for 3 days.",
        },
    ]

    meta = slides[slide_num - 1]
    pad = int(88 * s)
    draw.text((pad, int(108 * s)), meta["eyebrow"], fill=MINT, font=f_eyebrow)
    draw.multiline_text((pad, int(170 * s)), meta["title"], fill=WHITE, font=f_h1, spacing=int(10 * s))
    wrapped_sub = "\n".join(textwrap.wrap(meta["sub"], width=42))
    draw.multiline_text((pad, int(430 * s)), wrapped_sub, fill=MIST, font=f_body, spacing=int(10 * s))

    y = top_h + int(56 * s)

    if slide_num == 1:
        draw.rectangle([(0, y), (w, y + int(430 * s))], fill=SOFT_BAND)
        draw.rectangle([(pad, y + int(40 * s)), (pad + int(10 * s), y + int(370 * s))], fill=VIBRANT)
        draw.text((pad + int(38 * s), y + int(45 * s)), "CLEAN UPGRADE · SIETE CHIPS", fill=VIBRANT, font=f_eyebrow)
        draw.text((pad + int(38 * s), y + int(95 * s)), "94", fill=INK, font=f_score)
        draw.text((pad + int(245 * s), y + int(170 * s)), "/100  Excellent", fill=VIBRANT, font=f_h2)
        draw.text((pad + int(38 * s), y + int(295 * s)), "100% Avocado Oil · Zero Seed Oils", fill=SUBTLE, font=f_body)
        art = load_art("art_verdict_excellent", int(285 * s))
        img.paste(art, (w - pad - int(290 * s), y + int(72 * s)), art)

        y2 = y + int(475 * s)
        draw.rectangle([(0, y2), (w, y2 + int(430 * s))], fill=BAD_BG)
        draw.rectangle([(pad, y2 + int(40 * s)), (pad + int(10 * s), y2 + int(370 * s))], fill=BAD)
        draw.text((pad + int(38 * s), y2 + int(45 * s)), "AVOID · CONVENTIONAL CHIPS", fill=BAD, font=f_eyebrow)
        draw.text((pad + int(38 * s), y2 + int(95 * s)), "22", fill=INK, font=f_score)
        draw.text((pad + int(245 * s), y2 + int(170 * s)), "/100  Bad", fill=BAD, font=f_h2)
        draw.text((pad + int(38 * s), y2 + int(295 * s)), "Red 40, Yellow 6 & Industrial Canola", fill=SUBTLE, font=f_body)
        art2 = load_art("art_verdict_bad", int(285 * s))
        img.paste(art2, (w - pad - int(290 * s), y2 + int(72 * s)), art2)

        y3 = y2 + int(500 * s)
        draw.text((pad, y3), "DETERMINISTIC BREAKDOWN", fill=VIBRANT, font=f_eyebrow)
        for label, val, col in [
            ("Personal Blacklist Match", "Red 40!", BAD),
            ("Seed Oil Penalty", "Capped 44", BAD),
            ("Avocado Oil Swap Bonus", "+72 pts", VIBRANT),
        ]:
            y3 += int(92 * s)
            draw.rectangle([(pad, y3), (pad + int(8 * s), y3 + int(76 * s))], fill=col)
            draw.text((pad + int(34 * s), y3 + int(14 * s)), label, fill=INK, font=f_h2)
            draw.text((w - pad - int(210 * s), y3 + int(14 * s)), val, fill=col, font=f_num)
            draw.line([(pad, y3 + int(96 * s)), (w - pad, y3 + int(96 * s))], fill=MIST, width=3)

    elif slide_num == 2:
        draw.rectangle([(0, y), (w, y + int(340 * s))], fill=SOFT_BAND)
        draw.text((pad, y + int(45 * s)), "PANTRY GRADE", fill=VIBRANT, font=f_eyebrow)
        draw.text((pad, y + int(95 * s)), "A+", fill=DEEP, font=f_score)
        draw.text((pad + int(220 * s), y + int(160 * s)), "+184 pts swapped cleanly", fill=INK, font=f_h2)
        art = load_art("art_swap_winner_crown", int(250 * s))
        img.paste(art, (w - pad - int(260 * s), y + int(45 * s)), art)

        rows = [
            (True, "Siete Avocado Tortilla Chips", "Replaces Nacho Chips · +68 pts", "90"),
            (True, "Hu Organic Dark Chocolate", "Replaces Conventional Candy · +70 pts", "92"),
            (False, "Olipop Vintage Prebiotic Cola", "Replaces Regular Cola · +74 pts", "88"),
            (False, "La Roche-Posay Toleriane", "Replaces Frag. Lotion · +58 pts", "90"),
        ]
        cy = y + int(400 * s)
        for checked, title, sub, sc in rows:
            draw.rectangle([(pad, cy), (pad + int(8 * s), cy + int(150 * s))], fill=VIBRANT if checked else (201, 122, 43))
            draw.text((pad + int(36 * s), cy + int(12 * s)), title, fill=INK, font=f_h2)
            draw.text((pad + int(36 * s), cy + int(80 * s)), sub, fill=SUBTLE, font=f_sub)
            draw.text((w - pad - int(110 * s), cy + int(35 * s)), sc, fill=VIBRANT if checked else DEEP, font=f_num)
            draw.line([(pad, cy + int(185 * s)), (w - pad, cy + int(185 * s))], fill=MIST, width=3)
            cy += int(225 * s)

        # Bottom summary strip
        draw.rectangle([(0, h - int(320 * s)), (w, h)], fill=SOFT_BAND)
        art_b = load_art("art_swap_basket_clean", int(200 * s))
        img.paste(art_b, (pad, h - int(260 * s)), art_b)
        draw.text((pad + int(230 * s), h - int(220 * s)), "BEST BY CATEGORY", fill=VIBRANT, font=f_eyebrow)
        draw.text((pad + int(230 * s), h - int(165 * s)), "Auto-ranks Snacks, Drinks & Care", fill=INK, font=f_h2)

    elif slide_num == 3:
        art = load_art("art_shield_seed_oil", int(430 * s))
        img.paste(art, ((w - int(430 * s)) // 2, y), art)
        cy = y + int(490 * s)
        shields = [
            ("HIGH ALERT · PERSONAL BLACKLIST", "Red 40, Yellow 5 & Carrageenan", BAD),
            ("TOXIN SHIELD · SEED OILS", "Canola, Soybean, Corn & Palm Oil", BAD),
            ("SKINCARE SHIELD · SENSITIVE", "Parabens, Formaldehyde & Parfum", (201, 122, 43)),
            ("BARRIER HELPERS · CLEAN", "Ceramides, Glycerin & Niacinamide", VIBRANT),
        ]
        for ey, ti, col in shields:
            draw.rectangle([(pad, cy), (pad + int(8 * s), cy + int(130 * s))], fill=col)
            draw.text((pad + int(36 * s), cy + int(10 * s)), ey, fill=col, font=f_eyebrow)
            draw.text((pad + int(36 * s), cy + int(58 * s)), ti, fill=INK, font=f_h2)
            draw.line([(pad, cy + int(160 * s)), (w - pad, cy + int(160 * s))], fill=MIST, width=3)
            cy += int(210 * s)

    elif slide_num == 4:
        art = load_art("art_scan_barcode_beam", int(400 * s))
        img.paste(art, (pad, y), art)
        art2 = load_art("art_scan_compare_scale", int(400 * s))
        img.paste(art2, (w - pad - int(400 * s), y), art2)

        cy = y + int(470 * s)
        draw.rectangle([(0, cy), (w, cy + int(380 * s))], fill=SOFT_BAND)
        draw.text((pad, cy + int(45 * s)), "SIDE-BY-SIDE COMPARE WINNER", fill=VIBRANT, font=f_eyebrow)
        draw.text((pad, cy + int(105 * s)), "Crazy Richard's Peanut Butter (98)", fill=INK, font=f_h2)
        draw.text((pad, cy + int(185 * s)), "Beats Hydrogenated Spread (31) by +67 pts", fill=SUBTLE, font=f_body)
        draw.text((pad, cy + int(255 * s)), "1 Ingredient: Roasted Peanuts Only", fill=DEEP, font=f_body)

        art_ocr = load_art("art_scan_ocr_lens", int(240 * s))
        img.paste(art_ocr, (pad, cy + int(460 * s)), art_ocr)
        draw.text((pad + int(270 * s), cy + int(515 * s)), "APPLE VISION LABEL OCR", fill=VIBRANT, font=f_eyebrow)
        draw.text((pad + int(270 * s), cy + int(570 * s)), "Works on any hand-packed\nor unbarcoded product.", fill=INK, font=f_h2)

    elif slide_num == 5:
        art = load_art("art_ai_dietitian_emblem", int(380 * s))
        img.paste(art, ((w - int(380 * s)) // 2, y), art)
        cy = y + int(430 * s)
        draw.rectangle([(0, cy), (w, cy + int(560 * s))], fill=SOFT_BAND)
        draw.rectangle([(pad, cy + int(50 * s)), (pad + int(10 * s), cy + int(490 * s))], fill=VIBRANT)
        draw.text((pad + int(40 * s), cy + int(50 * s)), "YUCK AI DIETITIAN", fill=VIBRANT, font=f_eyebrow)
        draw.multiline_text(
            (pad + int(40 * s), cy + int(115 * s)),
            "Your worst weekly trigger is\nrefined canola oil across 4 snacks.\n\nSwap to Avocado Oil Chips\nto boost your Pantry Grade to A.",
            fill=INK,
            font=f_h2,
            spacing=int(14 * s),
        )
        y4 = cy + int(650 * s)
        draw.text((pad, y4), "PERSONALIZED SUGGESTIONS", fill=VIBRANT, font=f_eyebrow)
        draw.text((pad, y4 + int(55 * s)), "1-tap Add to Better-Scans Checklist", fill=INK, font=f_h2)

    else:
        art = load_art("art_paywall_pro_botanical", int(500 * s))
        img.paste(art, ((w - int(500 * s)) // 2, y + int(20 * s)), art)
        cy = y + int(590 * s)
        perks = [
            "Zero banner or video ads — clean emerald speed",
            "Full food, nutrition & skincare INCI decoding",
            "5 free scans included · 3-day Pro free trial",
        ]
        for perk in perks:
            draw.rectangle([(pad, cy), (pad + int(8 * s), cy + int(95 * s))], fill=VIBRANT)
            draw.text((pad + int(36 * s), cy + int(22 * s)), perk, fill=INK, font=f_body)
            cy += int(155 * s)

    return img

def main():
    os.makedirs(OUT_67, exist_ok=True)
    os.makedirs(OUT_61, exist_ok=True)
    for i in range(1, 7):
        draw_slide(i, 1290, 2796).save(os.path.join(OUT_67, f"yuck_v4_aso_67_{i}.png"), "PNG")
        draw_slide(i, 1179, 2556).save(os.path.join(OUT_61, f"yuck_v4_aso_61_{i}.png"), "PNG")
        print(f"Generated polished Slide {i}")

if __name__ == "__main__":
    main()
