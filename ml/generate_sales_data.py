#!/usr/bin/env python3
"""
WarungPandai — Generator Data Sintetis Penjualan Warung
=======================================================

Membuat data penjualan harian warung yang REALISTIS:
  - tidak terlalu bersih (bukan angka rapi/pola sempurna)
  - tidak terlalu acak (masih ada pola yang bisa dipelajari)

TANPA dependency eksternal — hanya Python standard library.

Komponen realisme:
  1. Pola mingguan per TIPE warung (perumahan / sekolah / pasar / pinggir jalan)
  2. Efek siklus gajian (tanggal 1-5 & 25-31 lebih ramai)
  3. Efek hari raya nasional + hari raya keagamaan (bisa diisi tim)
  4. Tren pertumbuhan/penurunan jangka panjang
  5. Noise dengan AUTOKORELASI (AR-1) — hari ini dipengaruhi kemarin
  6. Anomali: lonjakan mendadak, penurunan mendadak, warung tutup
  7. Hari tanpa catatan (lupa mencatat)
  8. Pembulatan ke Rp 500 (khas catatan tangan)

Penggunaan:
    python3 generate_sales_data.py
    python3 generate_sales_data.py --stores 5 --days 180 --seed 42
    python3 generate_sales_data.py --output ../data/synthetic_sales.csv
"""

import argparse
import csv
import math
import os
import random
from datetime import date, timedelta

# ─────────────────────────────────────────────────────────────
# 1. PROFIL WARUNG
#    Urutan hari: Senin, Selasa, Rabu, Kamis, Jumat, Sabtu, Minggu
# ─────────────────────────────────────────────────────────────
STORE_TYPES = {
    "perumahan": {
        "label": "Warung perumahan",
        "weekly": [0.88, 0.88, 0.92, 0.98, 1.15, 1.30, 1.20],
        "desc": "Ramai akhir pekan (penghuni rumah belanja stok)",
    },
    "sekolah": {
        "label": "Warung dekat sekolah",
        "weekly": [1.20, 1.18, 1.15, 1.12, 1.05, 0.70, 0.65],
        "desc": "Ramai hari sekolah, sepi akhir pekan",
    },
    "pasar": {
        "label": "Warung dekat pasar",
        "weekly": [1.02, 1.00, 1.05, 1.00, 1.08, 1.12, 0.95],
        "desc": "Relatif datar sepanjang minggu",
    },
    "jalan": {
        "label": "Warung pinggir jalan",
        "weekly": [0.95, 0.95, 1.00, 1.05, 1.18, 1.22, 1.05],
        "desc": "Ramai hari Jumat-Minggu (arus lalu lintas)",
    },
}

# ─────────────────────────────────────────────────────────────
# 2. HARI RAYA TETAP (tanggalnya sama tiap tahun)
# ─────────────────────────────────────────────────────────────
FIXED_HOLIDAYS = {
    (1, 1): 0.70,    # Tahun Baru — banyak warung tutup
    (5, 1): 1.05,    # Hari Buruh
    (8, 17): 1.10,   # Hari Kemerdekaan
    (12, 25): 0.85,  # Natal
}

# ─────────────────────────────────────────────────────────────
# 3. HARI RAYA BERPINDAH (Telah diverifikasi)
#
# Format:  "YYYY-MM-DD": faktor
# Panduan faktor:
#   - H-7 s/d H-2 jelang Idul Fitri  -> 1.30 ~ 1.45 (ramai belanja)
#   - H+0 s/d H+1 Idul Fitri         -> 0.60 ~ 0.75 (orang mudik, sepi)
#   - Idul Adha                      -> 1.20
# ─────────────────────────────────────────────────────────────
SPECIAL_DATES = {
    # ── Tahun 2026 ──
    # Isra Mi'raj Nabi Muhammad SAW (16 Januari 2026)
    "2026-01-16": 1.10,

    # Tahun Baru Imlek 2577 Kongzili (17 Februari 2026)
    "2026-02-17": 1.15,

    # Jelang Idul Fitri 1447 H (H-7 s/d H-1: lonjakan belanja sembako & kebutuhan lebaran)
    "2026-03-13": 1.30,  # H-7 Idul Fitri
    "2026-03-14": 1.35,  # H-6 Idul Fitri
    "2026-03-15": 1.35,  # H-5 Idul Fitri
    "2026-03-16": 1.40,  # H-4 Idul Fitri
    "2026-03-17": 1.45,  # H-3 Idul Fitri (Puncak belanja stok sembako)
    "2026-03-18": 1.45,  # H-2 Idul Fitri
    "2026-03-19": 1.35,  # H-1 Idul Fitri (Malam takbiran) & Nyepi Saka 1948

    # Hari Raya Idul Fitri 1447 H (H+0 s/d H+2: mudik, warung sepi/tutup)
    "2026-03-20": 0.65,  # Idul Fitri Hari ke-1
    "2026-03-21": 0.70,  # Idul Fitri Hari ke-2
    "2026-03-22": 0.80,  # H+2 Silaturahmi keluarga

    # Wafat Isa Almasih / Jumat Agung (3 April 2026)
    "2026-04-03": 1.05,

    # Kenaikan Isa Almasih (14 Mei 2026)
    "2026-05-14": 1.05,

    # Hari Raya Idul Adha 1447 H (Kebutuhan bumbu & perlengkapan masak)
    "2026-05-26": 1.25,  # H-1 Idul Adha
    "2026-05-27": 1.20,  # Hari Raya Idul Adha 1447 H

    # Hari Raya Waisak 2570 BE (31 Mei 2026)
    "2026-05-31": 1.00,

    # Tahun Baru Islam 1448 H (16 Juni 2026)
    "2026-06-16": 1.05,

    # Maulid Nabi Muhammad SAW 1448 H (25 Agustus 2026)
    "2026-08-25": 1.10,

    # ── Tahun 2025 (Penyangga jika dataset mulai dari 2025) ──
    # Jelang Idul Fitri 1446 H
    "2025-03-24": 1.30,
    "2025-03-25": 1.35,
    "2025-03-26": 1.35,
    "2025-03-27": 1.40,
    "2025-03-28": 1.45,
    "2025-03-29": 1.45,
    "2025-03-30": 1.35,
    # Hari Raya Idul Fitri 1446 H
    "2025-03-31": 0.65,
    "2025-04-01": 0.70,
    "2025-04-02": 0.80,
    # Hari Raya Idul Adha 1446 H
    "2025-06-05": 1.25,
    "2025-06-06": 1.20,
}

# ─────────────────────────────────────────────────────────────
# 4. PARAMETER DASAR
# ─────────────────────────────────────────────────────────────
BASE_MIN, BASE_MAX = 300_000, 800_000      # omzet harian dasar (Rp)
NOISE_CV_MIN, NOISE_CV_MAX = 0.10, 0.20    # koefisien variasi noise
RHO_MIN, RHO_MAX = 0.15, 0.45              # autokorelasi (AR-1)
TREND_MIN, TREND_MAX = -0.0004, 0.0006     # tren harian
PAYDAY_MULT_EARLY = 1.15                   # tanggal 1-5
PAYDAY_MULT_LATE = 1.10                    # tanggal 25-31
ANOMALY_RATE = 0.03                        # 3% hari punya anomali
MISSING_RATE = 0.01                        # 1% hari tidak tercatat
ROUNDING = 500                             # pembulatan Rp 500


def payday_factor(day_of_month: int) -> float:
    """Efek siklus gajian: awal & akhir bulan lebih ramai."""
    if 1 <= day_of_month <= 5:
        return PAYDAY_MULT_EARLY
    if 25 <= day_of_month <= 31:
        return PAYDAY_MULT_LATE
    return 1.0


def build_store_profiles(n_stores: int, rng: random.Random, n_days: int):
    """Buat profil tiap warung (karakter berbeda-beda)."""
    type_names = list(STORE_TYPES.keys())
    stores = []
    for i in range(n_stores):
        stype = type_names[i % len(type_names)]
        # Jitter pola mingguan per-warung: tiap warung punya karakter sendiri,
        # tidak semuanya mengikuti pola tipe yang identik.
        jitter = [rng.uniform(0.94, 1.06) for _ in range(7)]
        # Pergeseran level di tengah periode (pesaing baru, relokasi,
        # pembangunan jalan, dll). Terjadi di 60% warung.
        has_regime = rng.random() < 0.60
        stores.append({
            "store_id": f"W{i + 1:02d}",
            "store_type": stype,
            "base": round(rng.uniform(BASE_MIN, BASE_MAX), -3),
            "noise_cv": rng.uniform(NOISE_CV_MIN, NOISE_CV_MAX),
            "rho": rng.uniform(RHO_MIN, RHO_MAX),
            "trend": rng.uniform(TREND_MIN, TREND_MAX),
            "weekly_jitter": jitter,
            "regime_day": rng.randint(int(n_days * 0.30), int(n_days * 0.70)) if has_regime else None,
            "regime_mult": rng.uniform(0.80, 1.20),
        })
    return stores


def generate(n_stores, n_days, start_date, seed,
             anomaly_rate=ANOMALY_RATE, missing_rate=MISSING_RATE):
    """Hasilkan baris-baris data penjualan sintetis."""
    rng = random.Random(seed)
    stores = build_store_profiles(n_stores, rng, n_days)
    rows = []

    for st in stores:
        weekly = STORE_TYPES[st["store_type"]]["weekly"]
        e_prev = 0.0  # error AR(1) hari sebelumnya

        for d in range(n_days):
            cur = start_date + timedelta(days=d)
            dow = cur.weekday()          # 0=Senin ... 6=Minggu
            dom = cur.day
            iso = cur.isoformat()

            # ── Komponen terstruktur (pola yang bisa dipelajari model)
            w = weekly[dow] * st["weekly_jitter"][dow]
            p = payday_factor(dom)
            h = FIXED_HOLIDAYS.get((cur.month, cur.day), 1.0)
            h *= SPECIAL_DATES.get(iso, 1.0)
            tr = (1.0 + st["trend"]) ** d
            # Pergeseran level di tengah periode (pesaing baru, relokasi,
            # pembangunan jalan) — membuat model tidak "hafal" satu pola saja
            if st["regime_day"] is not None and d >= st["regime_day"]:
                tr *= st["regime_mult"]

            # ── Noise AR(1): hari ini dipengaruhi kemarin (realistis)
            z = rng.gauss(0.0, 1.0)
            e = st["rho"] * e_prev + math.sqrt(1.0 - st["rho"] ** 2) * z
            e_prev = e
            noise = 1.0 + st["noise_cv"] * e

            value = st["base"] * w * p * h * tr * noise

            # ── Anomali (kejadian tak terduga)
            event = "normal"
            r = rng.random()
            if r < anomaly_rate * 0.35:
                value *= rng.uniform(1.30, 1.70)
                event = "lonjakan"
            elif r < anomaly_rate * 0.70:
                value *= rng.uniform(0.45, 0.70)
                event = "penurunan"
            elif r < anomaly_rate:
                # Warung tutup — tidak ada catatan sama sekali
                continue

            # ── Hari tidak tercatat (lupa mencatat)
            if rng.random() < missing_rate:
                continue

            value = max(0.0, value)
            value = round(value / ROUNDING) * ROUNDING

            rows.append({
                "store_id": st["store_id"],
                "store_type": st["store_type"],
                "date": iso,
                "day_of_week": dow,
                "is_weekend": 1 if dow >= 5 else 0,
                "is_holiday": 1 if h != 1.0 else 0,
                "event": event,
                "total_sales": int(value),
            })

    rows.sort(key=lambda r: (r["store_id"], r["date"]))
    return rows, stores


def main():
    here = os.path.dirname(os.path.abspath(__file__))
    default_out = os.path.join(here, "..", "data", "synthetic_sales.csv")

    ap = argparse.ArgumentParser(description="Generator data penjualan warung sintetis")
    ap.add_argument("--stores", type=int, default=5, help="jumlah warung (default 5)")
    ap.add_argument("--days", type=int, default=180, help="jumlah hari (default 180)")
    ap.add_argument("--start", type=str, default="2026-01-01", help="tanggal mulai YYYY-MM-DD")
    ap.add_argument("--seed", type=int, default=42, help="seed random (default 42)")
    ap.add_argument("--output", type=str, default=default_out, help="path CSV output")
    args = ap.parse_args()

    y, m, d = (int(x) for x in args.start.split("-"))
    start = date(y, m, d)

    rows, stores = generate(args.stores, args.days, start, args.seed)

    out = os.path.abspath(args.output)
    os.makedirs(os.path.dirname(out), exist_ok=True)

    fields = ["store_id", "store_type", "date", "day_of_week",
              "is_weekend", "is_holiday", "event", "total_sales"]
    with open(out, "w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=fields)
        writer.writeheader()
        writer.writerows(rows)

    # ── Ringkasan
    vals = [r["total_sales"] for r in rows]
    print("=" * 58)
    print("  DATA SINTETIS PENJUALAN WARUNG — SELESAI DIBUAT")
    print("=" * 58)
    print(f"  Output       : {out}")
    print(f"  Jumlah baris : {len(rows)}")
    print(f"  Periode      : {start.isoformat()} s/d {(start + timedelta(days=args.days - 1)).isoformat()}")
    print(f"  Jumlah warung: {len(stores)}")
    print(f"  Seed         : {args.seed}")
    print("-" * 58)
    print(f"  Rata-rata harian : Rp {sum(vals) / len(vals):,.0f}".replace(",", "."))
    print(f"  Terendah         : Rp {min(vals):,.0f}".replace(",", "."))
    print(f"  Tertinggi        : Rp {max(vals):,.0f}".replace(",", "."))
    print("-" * 58)
    print("  Profil warung:")
    for st in stores:
        print(f"    {st['store_id']}  {STORE_TYPES[st['store_type']]['label']:28} "
              f"base Rp {st['base']:>9,.0f}".replace(",", "."))
    print("-" * 58)
    n_event = sum(1 for r in rows if r["event"] != "normal")
    print(f"  Hari anomali : {n_event} ({n_event / len(rows) * 100:.1f}%)")
    print("=" * 58)


if __name__ == "__main__":
    main()
