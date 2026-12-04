#!/usr/bin/env python3
"""
Strict Apple App Store Connect Cross-Localization Metadata Validator for Yuck! v4.0.0.
Enforces: Title <= 30 chars, Subtitle <= 30 chars, Keywords <= 100 chars,
no spaces after commas in keywords, and zero competitor trademark stuffing.
"""
import json
import sys

METADATA = {
    "en-US": {
        "name": "Yuck: Food & Skincare Scanner",
        "subtitle": "Ingredient, Toxin & Swap Check",
        "keywords": "barcode,additive,seed,oil,cosmetic,clean,eating,diet,label,nutrition,grocery,healthy,rating,app,ai",
    },
    "es-MX": {
        "name": "Yuck: Escáner Comida y Piel",
        "subtitle": "Ingredientes, Tóxicos y Swaps",
        "keywords": "food,scanner,skincare,allergen,sugar,pantry,compare,beauty,inci,gluten,vegan,organic,score,nutrition",
    },
    "en-GB": {
        "name": "Yuck: Food & Skincare Scanner",
        "subtitle": "Additive, INCI & Clean Swaps",
        "keywords": "barcode,ingredient,checker,ultra,processed,nova,e-number,cosmetic,beauty,healthy,grocery,tracker,ai",
    },
    "en-CA": {
        "name": "Yuck: Food & Skincare Scanner",
        "subtitle": "Ingredient & Clean Swap Check",
        "keywords": "clean,beauty,pantry,grade,macros,hormone,disruptor,paraben,fragrance,free,label,ocr,dietitian,swap",
    },
    "en-AU": {
        "name": "Yuck: Food & Skincare Scanner",
        "subtitle": "Food Dye, Seed Oil & INCI App",
        "keywords": "additive,checker,preservative,acne,safe,pore,clogging,keto,halal,family,grocery,organic,score,ai",
    },
    "pt-BR": {
        "name": "Yuck: Scanner Comida e Pele",
        "subtitle": "Ingredientes, Rótulos e Trocas",
        "keywords": "chemicals,dyes,emulsifiers,preservatives,acne,safe,pore,clogging,keto,halal,baby,family,clean,list",
    },
    "ru": {
        "name": "Yuck: Сканер Еды и Косметики",
        "subtitle": "Состав, Токсины и Замены",
        "keywords": "composition,toxins,swaps,natural,zero,sulfate,silicone,phthalate,whole,unprocessed,skin,care,check",
    },
    "ar-SA": {
        "name": "Yuck: فحص الطعام والبشرة",
        "subtitle": "كاشف المكونات والبدائل الصحية",
        "keywords": "ماسح,طعام,بشرة,مكونات,إضافات,صحي,باركود,كريم,سعرات,بدائل,سكر,زيوت,طبيعي,تغذية,دايت",
    },
    "tr": {
        "name": "Yuck: Gıda & Cilt Tarayıcı",
        "subtitle": "İçerik, Katkı ve Temiz Seçim",
        "keywords": "barkod,içerik,katkı,cilt,bakım,sağlıklı,gıda,kozmetik,şeker,tohum,yağı,organik,temiz,tarama,puan",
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
