#!/usr/bin/env python3
"""
WarungPandai — Pemeriksa Realisme Data Sintetis
===============================================

Menjawab satu pertanyaan penting:
  "Data sintetis ini sudah REALISTIS, atau terlalu bersih / terlalu acak?"

Cara kerjanya: hitung MAPE beberapa baseline sederhana.

  - Terlalu BERSIH  -> baseline sederhana sudah sangat akurat
                       (tanda datanya dibuat terlalu rapi / pola sempurna)
  - Terlalu ACAK    -> bahkan baseline terbaik pun jelek
                       (tanda tidak ada pola yang bisa dipelajari)
  - REALISTIS       -> baseline jatuh di rentang wajar

Ambang batas untuk data penjualan ritel HARIAN:
  Naive-1 (nilai kemarin):
      < 12%  -> TERLALU BERSIH
      12-32% -> REALISTIS
      > 32%  -> TERLALU ACAK

TANPA dependency eksternal — hanya Python standard library.

Penggunaan:
    python3 check_realism.py
    python3 check_realism.py ../data/synthetic_sales.csv
"""

import csv
import os
import sys
from datetime import date, timedelta

CLEAN_MAX = 12.0     # di bawah ini = terlalu bersih
NOISY_MIN = 32.0     # di atas ini  = terlalu acak


# ─────────────────────────────────────────────────────────────
# Utilitas
# ─────────────────────────────────────────────────────────────
def mape(actual, predicted):
    """Mean Absolute Percentage Error (dalam %)."""
    pairs = [(a, p) for a, p in zip(actual, predicted) if a > 0 and p is not None]
    if not pairs:
        return float("nan")
    return sum(abs((a - p) / a) for a, p in pairs) / len(pairs) * 100.0


def solve_linear(A, b):
    """Selesaikan A·x = b (eliminasi Gauss dengan pivot parsial)."""
    n = len(A)
    M = [list(A[i]) + [b[i]] for i in range(n)]
    for col in range(n):
        piv = max(range(col, n), key=lambda r: abs(M[r][col]))
        M[col], M[piv] = M[piv], M[col]
        if abs(M[col][col]) < 1e-12:
            raise ValueError("matriks singular")
        for r in range(col + 1, n):
            f = M[r][col] / M[col][col]
            for c in range(col, n + 1):
                M[r][c] -= f * M[col][c]
    x = [0.0] * n
    for r in range(n - 1, -1, -1):
        s = M[r][n] - sum(M[r][c] * x[c] for c in range(r + 1, n))
        x[r] = s / M[r][r]
    return x


def fit_least_squares(X, y):
    """Regresi linear via persamaan normal (X^T X)^-1 X^T y."""
    k = len(X[0])
    XtX = [[sum(X[i][a] * X[i][b] for i in range(len(X))) for b in range(k)]
           for a in range(k)]
    Xty = [sum(X[i][a] * y[i] for i in range(len(X))) for a in range(k)]
    return solve_linear(XtX, Xty)


# ─────────────────────────────────────────────────────────────
# Pembentukan fitur
# ─────────────────────────────────────────────────────────────
def build_samples(series):
    """
    series: list of (date, value) menaik.
    Kembalikan daftar (features, target, tanggal) yang lengkap.
    Fitur: lag_1, lag_7, rolling_mean_7, day_of_week/6, is_weekend,
           is_holiday, month/12
    """
    HOLIDAYS = {(1, 1), (5, 1), (8, 17), (12, 25)}
    by_date = {d: v for d, v in series}
    dates = [d for d, _ in series]
    vals = [v for _, v in series]

    samples = []
    for i in range(7, len(dates)):
        d = dates[i]
        d1 = d - timedelta(days=1)
        d7 = d - timedelta(days=7)
        if d1 not in by_date or d7 not in by_date:
            continue
        window = [by_date.get(d - timedelta(days=k)) for k in range(1, 8)]
        if any(w is None for w in window):
            continue
        ma7 = sum(window) / 7.0
        dow = d.weekday()
        feats = [
            1.0,                 # intercept
            by_date[d1],         # lag_1
            by_date[d7],         # lag_7
            ma7,                 # rolling_mean_7
            dow / 6.0,           # day_of_week_norm
            1.0 if dow >= 5 else 0.0,          # is_weekend
            1.0 if (d.month, d.day) in HOLIDAYS else 0.0,  # is_holiday
            d.month / 12.0,      # month_norm
        ]
        samples.append((feats, vals[i], d))
    return samples


# ─────────────────────────────────────────────────────────────
# Program utama
# ─────────────────────────────────────────────────────────────
def main():
    here = os.path.dirname(os.path.abspath(__file__))
    path = sys.argv[1] if len(sys.argv) > 1 else os.path.join(here, "..", "data", "synthetic_sales.csv")
    path = os.path.abspath(path)

    if not os.path.exists(path):
        print(f"❌ File tidak ditemukan: {path}")
        print("   Jalankan dulu: python3 generate_sales_data.py")
        sys.exit(1)

    # Baca CSV
    per_store = {}
    with open(path, newline="", encoding="utf-8") as f:
        for row in csv.DictReader(f):
            sid = row["store_id"]
            y, m, d = (int(x) for x in row["date"].split("-"))
            per_store.setdefault(sid, []).append((date(y, m, d), float(row["total_sales"])))

    print("=" * 62)
    print("  PEMERIKSAAN REALISME DATA SINTETIS — WARUNGPANDAI")
    print("=" * 62)
    print(f"  File   : {path}")
    print(f"  Warung : {len(per_store)}")
    print("=" * 62)

    all_results = []
    for sid in sorted(per_store):
        series = sorted(per_store[sid])
        samples = build_samples(series)
        if len(samples) < 20:
            print(f"\n  {sid}: data tidak cukup untuk diuji ({len(samples)} sampel)")
            continue

        split = int(len(samples) * 0.8)
        train, test = samples[:split], samples[split:]
        y_test = [t for _, t, _ in test]

        # ── Baseline
        naive1, snaive7, ma7 = [], [], []
        for feats, _, _ in test:
            naive1.append(feats[1])          # lag_1
            snaive7.append(feats[2])         # lag_7
            ma7.append(feats[3])             # rolling_mean_7

        m_naive1 = mape(y_test, naive1)
        m_snaive7 = mape(y_test, snaive7)
        m_ma7 = mape(y_test, ma7)

        # ── Regresi linear (model yang kita rencanakan)
        Xtr = [s[0] for s in train]
        ytr = [s[1] for s in train]
        coef = fit_least_squares(Xtr, ytr)
        yhat = [sum(c * f for c, f in zip(coef, s[0])) for s in test]
        m_reg = mape(y_test, yhat)

        vals = [v for _, v in series]
        cv = (sum((v - sum(vals) / len(vals)) ** 2 for v in vals) / len(vals)) ** 0.5 / (sum(vals) / len(vals))

        all_results.append({
            "sid": sid, "n": len(series), "cv": cv * 100,
            "naive1": m_naive1, "snaive7": m_snaive7, "ma7": m_ma7, "reg": m_reg,
        })

        print(f"\n  ── {sid} ──  ({len(series)} hari, CV {cv * 100:.1f}%)")
        print(f"     Naive-1 (kemarin)      : {m_naive1:6.2f}%")
        print(f"     Seasonal-7 (minggu lalu): {m_snaive7:6.2f}%")
        print(f"     Rata-rata 7 hari       : {m_ma7:6.2f}%")
        print(f"     Regresi linear (7 fitur): {m_reg:6.2f}%   <-- model kita")

    if not all_results:
        print("\n  Tidak ada data yang bisa diuji.")
        sys.exit(1)

    n = len(all_results)
    avg = lambda key: sum(r[key] for r in all_results) / n

    print("\n" + "=" * 62)
    print("  RATA-RATA SEMUA WARUNG")
    print("=" * 62)
    print(f"     Naive-1                 : {avg('naive1'):6.2f}%")
    print(f"     Seasonal-7              : {avg('snaive7'):6.2f}%")
    print(f"     Rata-rata 7 hari        : {avg('ma7'):6.2f}%")
    print(f"     Regresi linear          : {avg('reg'):6.2f}%")
    print(f"     Koefisien variasi (CV)  : {avg('cv'):6.1f}%")
    print("=" * 62)

    # ── Verdict
    v = avg("naive1")
    print("\n  VERDICT REALISME (berdasarkan Naive-1):")
    print(f"     Ambang: bersih < {CLEAN_MAX:.0f}%  |  realistis {CLEAN_MAX:.0f}-{NOISY_MIN:.0f}%  |  acak > {NOISY_MIN:.0f}%")
    if v < CLEAN_MAX:
        print(f"     ❌ TERLALU BERSIH ({v:.2f}%)")
        print("        -> Naikkan noise_cv atau kurangi kekuatan pola mingguan.")
        verdict = "too_clean"
    elif v > NOISY_MIN:
        print(f"     ❌ TERLALU ACAK ({v:.2f}%)")
        print("        -> Turunkan noise_cv atau perkuat pola mingguan.")
        verdict = "too_noisy"
    else:
        print(f"     ✅ REALISTIS ({v:.2f}%)")
        verdict = "realistic"

    if verdict == "realistic":
        print(f"\n     Model regresi kita mencapai MAPE {avg('reg'):.2f}% "
              f"(target proposal: <= 20%).")
        if avg("reg") <= 20:
            print("     -> Target MAPE <= 20% TERCAPAI pada data sintetis ini.")
        else:
            print("     -> CATATAN: target MAPE <= 20% belum tercapai;")
            print("        periksa apakah pola terlalu lemah dibanding noise.")
    print("=" * 62)


if __name__ == "__main__":
    main()
