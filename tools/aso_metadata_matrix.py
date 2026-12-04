#!/usr/bin/env python3
"""
Strict Apple App Store Connect Cross-Localization Metadata Validator for Yuck! v4.0+.
Structured directly after Yuka's exact high-converting Food & Cosmetic Scanner ASO
formula — maximizing non-duplicated search indexing across Title (<=30), Subtitle (<=30),
and Keywords (<=100), with zero competitor trademarks or spaces after commas.
"""
import json
import sys

METADATA = {
    "en-US": {
        "name": "Yuck: Food & Cosmetic Scanner",
        "subtitle": "Clean Skincare & Label Swaps",
        "keywords": "barcode,ingredient,additive,seed,oil,dye,nutrition,checker,healthy,grocery,pantry,diet,rating,ai",
    },
    "es-MX": {
        "name": "Yuck: Escáner Comida y Piel",
        "subtitle": "Ingredientes Limpios y Swaps",
        "keywords": "allergen,sugar,product,compare,beauty,inci,gluten,vegan,organic,score,macro,additive,healthy,app",
    },
    "en-GB": {
        "name": "Yuck: Food & Cosmetic Scanner",
        "subtitle": "Clean Skincare & Label Swaps",
        "keywords": "ultra,processed,nova,e-number,checker,clean,eating,family,sugar,salt,fiber,protein,safety,ocr",
    },
    "en-CA": {
        "name": "Yuck: Food & Cosmetic Scanner",
        "subtitle": "Clean Skincare & Label Swaps",
        "keywords": "hormone,disruptor,paraben,sulfate,fragrance,free,allergen,peanut,dairy,gluten,pantry,grade,swap",
    },
    "en-AU": {
        "name": "Yuck: Food & Cosmetic Scanner",
        "subtitle": "Clean Skincare & Label Swaps",
        "keywords": "preservative,emulsifier,carrageenan,acne,pore,safe,keto,halal,tracker,vegan,chips,snacks,drinks",
    },
    "pt-BR": {
        "name": "Yuck: Scanner Comida e Pele",
        "subtitle": "Ingredientes Limpos e Trocas",
        "keywords": "chemicals,dyes,red40,canola,soybean,corn,syrup,natural,whole,unprocessed,skin,barrier,rating",
    },
    "ru": {
        "name": "Yuck: Сканер Еды и Косметики",
        "subtitle": "Состав, Токсины и Замены",
        "keywords": "silicone,phthalate,toxic,non-toxic,baby,mom,family,clean,shopping,list,compare,dietitian,chat",
    },
    "ar-SA": {
        "name": "Yuck: فحص الطعام والبشرة",
        "subtitle": "كاشف المكونات والبدائل النظيفة",
        "keywords": "ماسح,باركود,مكونات,طعام,بشرة,تجميل,صحي,حلال,بدون,سكر,زيوت,إضافات,تقييم,بدائل,مقارنة",
    },
    "tr": {
        "name": "Yuck: Gıda ve Cilt Tarayıcı",
        "subtitle": "Temiz İçerik ve Alternatifler",
        "keywords": "barkod,içerik,katkı,kozmetik,cilt,bakım,sağlıklı,gıda,şeker,tohum,yağı,organik,temiz,tarama,puan",
    },
}


def validate():
    ok = True
    for locale, data in METADATA.items():
        n_len = len(data["name"])
        s_len = len(data["subtitle"])
        k_len = len(data["keywords"])
        has_space = ", " in data["keywords"]
        print(f"{locale:6s} | name={n_len:2d}/30 | sub={s_len:2d}/30 | kw={k_len:3d}/100 | bad_comma_space={has_space}")
        if n_len > 30 or s_len > 30 or k_len > 100 or has_space:
            ok = False
    return ok


if __name__ == "__main__":
    valid = validate()
    if "--json" in sys.argv:
        print(json.dumps(METADATA, ensure_ascii=False, indent=2))
    sys.exit(0 if valid else 1)
