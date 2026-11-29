#!/usr/bin/env python3
"""
build_product_db.py — Yuck! Offline Product Database Builder

Downloads Open Food Facts CSV data, processes each product through a
rule-based scoring system, and outputs a compressed SQLite database.

Usage:
    pip install requests tqdm
    python build_product_db.py

Output: products.db.gz (compressed SQLite, ready for Flutter app download)
"""

import csv
import gzip
import json
import os
import re
import sqlite3
import sys
from pathlib import Path

try:
    from tqdm import tqdm
except ImportError:
    print("Install tqdm for progress bars: pip install tqdm")
    tqdm = None

# ── Paths ──
SCRIPT_DIR = Path(__file__).parent
ADDITIVES_FILE = SCRIPT_DIR / "harmful_additives.json"
CSV_FILE = SCRIPT_DIR / "en.openfoodfacts.org.products.csv"
DB_FILE = SCRIPT_DIR / "products.db"
GZ_FILE = SCRIPT_DIR / "products.db.gz"

# ── Download URL ──
OFF_CSV_URL = "https://static.openfoodfacts.org/data/en.openfoodfacts.org.products.csv.gz"


def load_harmful_additives() -> set:
    """Load all harmful additive terms into a flat set (lowercased)."""
    with open(ADDITIVES_FILE, "r", encoding="utf-8") as f:
        data = json.load(f)

    terms = set()
    for category_terms in data.values():
        for term in category_terms:
            terms.add(term.lower().strip())
    return terms


def load_additive_categories() -> dict:
    """Load additive categories for flag labeling."""
    with open(ADDITIVES_FILE, "r", encoding="utf-8") as f:
        data = json.load(f)

    # Build term -> category mapping
    mapping = {}
    category_labels = {
        "artificial_colors": "Artificial Colors",
        "preservatives": "Preservatives",
        "artificial_sweeteners": "Artificial Sweeteners",
        "emulsifiers_and_stabilizers": "Emulsifiers",
        "flavor_enhancers": "Flavor Enhancers",
        "harmful_fats_and_oils": "Harmful Fats/Oils",
        "other_concerning": "Concerning Additives",
    }
    for category_key, terms in data.items():
        label = category_labels.get(category_key, category_key)
        for term in terms:
            mapping[term.lower().strip()] = label
    return mapping


def safe_float(val, default=None):
    """Parse a float value, return default if empty/invalid."""
    if val is None or val == "" or val == "nan":
        return default
    try:
        f = float(val)
        if f < 0 or f > 10000:  # sanity check
            return default
        return f
    except (ValueError, TypeError):
        return default


def compute_score(ingredients_lower: str, sugar_g, sat_fat_g, sodium_mg,
                  harmful_terms: set, additive_categories: dict):
    """
    Compute a health score (0-10) using rule-based logic.

    Returns: (score, flags_list, summary_str)
    """
    score = 10.0
    flags = []

    # ── Nutrition penalties ──
    if sugar_g is not None:
        if sugar_g > 20:
            score -= 3.0
            flags.append("Very High Sugar")
        elif sugar_g > 10:
            score -= 1.5
            flags.append("High Sugar")

    if sat_fat_g is not None:
        if sat_fat_g > 10:
            score -= 2.0
            flags.append("Very High Saturated Fat")
        elif sat_fat_g > 5:
            score -= 1.0
            flags.append("High Saturated Fat")

    if sodium_mg is not None:
        if sodium_mg > 1000:
            score -= 2.0
            flags.append("Very High Sodium")
        elif sodium_mg > 500:
            score -= 1.0
            flags.append("High Sodium")

    # ── Additive penalties ──
    additive_penalty = 0.0
    matched_categories = set()

    for term in harmful_terms:
        if term in ingredients_lower:
            cat = additive_categories.get(term)
            if cat and cat not in matched_categories:
                matched_categories.add(cat)
                flags.append(f"Contains {cat}")
            additive_penalty += 0.5

    # Cap additive penalty at 3.0
    additive_penalty = min(additive_penalty, 3.0)
    score -= additive_penalty

    # Clamp
    score = max(0.0, min(10.0, score))
    score = round(score, 1)

    # ── Summary ──
    if not flags:
        summary = "Clean product, no major concerns detected."
    else:
        summary = ", ".join(flags[:4])
        if len(flags) > 4:
            summary += f" (+{len(flags) - 4} more)"

    return score, flags, summary


def compute_nova(ingredients_lower: str, additive_count: int):
    """
    Estimate NOVA score from ingredients.
    1 = unprocessed, 4 = ultra-processed
    """
    if not ingredients_lower or ingredients_lower.strip() == "":
        return 4  # unknown = worst case

    # Ultra-processed markers
    ultra_markers = [
        "high fructose", "hydrogenated", "hydrolyzed", "modified starch",
        "maltodextrin", "dextrose", "invert sugar", "glucose syrup",
        "fructose syrup", "protein isolate", "whey protein",
        "mechanically separated", "artificial", "flavour", "flavor",
        "colour", "color", "emulsifier", "thickener", "anti-caking",
        "humectant", "glazing agent", "carbonating", "foaming",
        "bulking agent", "sweetener",
    ]

    ultra_count = sum(1 for m in ultra_markers if m in ingredients_lower)

    if ultra_count >= 3 or additive_count >= 5:
        return 4  # Ultra-processed
    elif ultra_count >= 1 or additive_count >= 2:
        return 3  # Processed
    elif additive_count >= 1:
        return 2  # Processed culinary ingredient
    else:
        return 1  # Unprocessed / minimally processed


def download_csv():
    """Download the Open Food Facts CSV if not already present."""
    if CSV_FILE.exists():
        size_mb = CSV_FILE.stat().st_size / (1024 * 1024)
        print(f"CSV already exists ({size_mb:.0f} MB). Skipping download.")
        return

    gz_csv = SCRIPT_DIR / "off_products.csv.gz"

    if not gz_csv.exists():
        print(f"Downloading Open Food Facts CSV (~2.5GB compressed)...")
        print(f"URL: {OFF_CSV_URL}")
        print("This will take a while. You can also download manually and place it here:")
        print(f"  {CSV_FILE}")
        print()

        try:
            import requests
            response = requests.get(OFF_CSV_URL, stream=True)
            total = int(response.headers.get("content-length", 0))

            with open(gz_csv, "wb") as f:
                if tqdm and total:
                    pbar = tqdm(total=total, unit="B", unit_scale=True, desc="Downloading")
                    for chunk in response.iter_content(chunk_size=8192):
                        f.write(chunk)
                        pbar.update(len(chunk))
                    pbar.close()
                else:
                    downloaded = 0
                    for chunk in response.iter_content(chunk_size=8192):
                        f.write(chunk)
                        downloaded += len(chunk)
                        if downloaded % (50 * 1024 * 1024) == 0:
                            print(f"  Downloaded {downloaded // (1024*1024)} MB...")
        except ImportError:
            print("ERROR: Install requests: pip install requests")
            print("Or download manually from:", OFF_CSV_URL)
            sys.exit(1)

    print("Decompressing CSV...")
    with gzip.open(gz_csv, "rb") as f_in:
        with open(CSV_FILE, "wb") as f_out:
            while True:
                chunk = f_in.read(8192)
                if not chunk:
                    break
                f_out.write(chunk)
    print("Done decompressing.")


def count_lines(filepath):
    """Count lines in a file for progress bar."""
    count = 0
    with open(filepath, "r", encoding="utf-8", errors="replace") as f:
        for _ in f:
            count += 1
    return count


def build_database():
    """Main pipeline: read CSV → score → write SQLite → compress."""

    # Load additives
    harmful_terms = load_harmful_additives()
    additive_categories = load_additive_categories()
    print(f"Loaded {len(harmful_terms)} harmful additive terms")

    # Download CSV if needed
    download_csv()

    # Create SQLite DB
    if DB_FILE.exists():
        DB_FILE.unlink()

    conn = sqlite3.connect(str(DB_FILE))
    cur = conn.cursor()

    cur.execute("""
        CREATE TABLE products (
            barcode TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            brand TEXT,
            ingredients TEXT,
            score REAL NOT NULL,
            nova_score INTEGER,
            calories INTEGER,
            sugar_g REAL,
            sat_fat_g REAL,
            sodium_mg REAL,
            flags TEXT,
            summary TEXT
        )
    """)

    # CSV columns we need (Open Food Facts CSV has 180+ columns)
    # Key columns: code, product_name, brands, ingredients_text,
    #   sugars_100g, saturated-fat_100g, sodium_100g, energy-kcal_100g

    print(f"\nReading CSV: {CSV_FILE}")
    print("Counting lines...")
    total_lines = count_lines(str(CSV_FILE)) - 1  # minus header
    print(f"Total rows: {total_lines:,}")

    inserted = 0
    skipped = 0
    batch = []
    BATCH_SIZE = 10000

    with open(CSV_FILE, "r", encoding="utf-8", errors="replace") as f:
        reader = csv.DictReader(f, delimiter="\t")

        iterator = tqdm(reader, total=total_lines, desc="Processing") if tqdm else reader

        for row in iterator:
            barcode = (row.get("code") or "").strip()
            name = (row.get("product_name") or "").strip()
            ingredients = (row.get("ingredients_text") or "").strip()

            # Filter: must have barcode and name
            if not barcode or not name:
                skipped += 1
                continue

            # Must be a valid barcode (8-14 digits)
            if not re.match(r"^\d{8,14}$", barcode):
                skipped += 1
                continue

            brand = (row.get("brands") or "").strip()

            # Nutrition values
            sugar_g = safe_float(row.get("sugars_100g"))
            sat_fat_g = safe_float(row.get("saturated-fat_100g"))
            sodium_mg_raw = safe_float(row.get("sodium_100g"))
            # OFF stores sodium in grams, convert to mg
            sodium_mg = sodium_mg_raw * 1000 if sodium_mg_raw is not None else None
            calories = safe_float(row.get("energy-kcal_100g"))
            calories_int = int(calories) if calories is not None else None

            # Score
            ingredients_lower = ingredients.lower()
            score, flags, summary = compute_score(
                ingredients_lower, sugar_g, sat_fat_g, sodium_mg,
                harmful_terms, additive_categories
            )

            # NOVA
            additive_count = sum(1 for t in harmful_terms if t in ingredients_lower)
            nova = compute_nova(ingredients_lower, additive_count)

            # Flags as JSON
            flags_json = json.dumps(flags, ensure_ascii=False)

            batch.append((
                barcode, name, brand, ingredients, score, nova,
                calories_int, sugar_g, sat_fat_g, sodium_mg,
                flags_json, summary
            ))

            if len(batch) >= BATCH_SIZE:
                cur.executemany(
                    "INSERT OR IGNORE INTO products VALUES (?,?,?,?,?,?,?,?,?,?,?,?)",
                    batch
                )
                conn.commit()
                inserted += len(batch)
                batch = []

        # Insert remaining
        if batch:
            cur.executemany(
                "INSERT OR IGNORE INTO products VALUES (?,?,?,?,?,?,?,?,?,?,?,?)",
                batch
            )
            conn.commit()
            inserted += len(batch)

    # Create index
    print("\nCreating barcode index...")
    cur.execute("CREATE INDEX IF NOT EXISTS idx_barcode ON products(barcode)")
    conn.commit()

    # Stats
    cur.execute("SELECT COUNT(*) FROM products")
    total_products = cur.fetchone()[0]

    cur.execute("SELECT AVG(score), MIN(score), MAX(score) FROM products")
    avg_score, min_score, max_score = cur.fetchone()

    conn.close()

    db_size_mb = DB_FILE.stat().st_size / (1024 * 1024)
    print(f"\n{'='*50}")
    print(f"Database built successfully!")
    print(f"  Products: {total_products:,}")
    print(f"  Skipped:  {skipped:,}")
    print(f"  DB size:  {db_size_mb:.1f} MB")
    print(f"  Scores:   avg={avg_score:.1f}, min={min_score:.1f}, max={max_score:.1f}")
    print(f"{'='*50}")

    # Compress
    print("\nCompressing database...")
    with open(DB_FILE, "rb") as f_in:
        with gzip.open(GZ_FILE, "wb", compresslevel=9) as f_out:
            while True:
                chunk = f_in.read(8192)
                if not chunk:
                    break
                f_out.write(chunk)

    gz_size_mb = GZ_FILE.stat().st_size / (1024 * 1024)
    print(f"Compressed: {gz_size_mb:.1f} MB ({GZ_FILE.name})")
    print(f"\nDone! Upload {GZ_FILE.name} to your hosting for first-launch download.")


if __name__ == "__main__":
    build_database()
