#!/usr/bin/env python3
"""
WarungPandai — Training & Ekspor Model Prediksi Penjualan Harian
================================================================
Regresi linear dengan fitur yang sama seperti rencana di check_realism.py
(lag_1, lag_7, rolling_mean_7, hari, akhir pekan, hari libur, bulan),
tetapi dalam bentuk RASIO terhadap rolling_mean_7:

    y / ma7  =  b0 + b1*(lag_1/ma7) + b2*(lag_7/ma7) + b3*dow/6
                + b4*is_weekend + b5*is_holiday + b6*month/12

Kenapa rasio? Omzet tiap warung berbeda skala (Rp 300 rb vs Rp 1 jt).
Dengan rasio, satu model bisa dipakai semua warung, dan aplikasi cukup
mengalikan hasilnya dengan rata-rata 7 hari milik warung itu sendiri.

Prediksi 7 hari dibuat REKURSIF: hasil hari ke-1 dipakai sebagai lag_1
untuk hari ke-2, dst. Evaluasi juga dilakukan dengan cara yang sama.

Hasil: assets/models/sales_forecast.json (dibaca oleh lib/ml/sales_forecaster.dart)

Penggunaan:
    py ml/src/train_sales_forecast.py
"""

import csv
import json
import os
import shutil
import sys
from datetime import date, timedelta

import numpy as np

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8")

# Hari libur nasional bertanggal tetap (bulan, tanggal) — HARUS sama dengan Dart.
FIXED_HOLIDAYS = {(1, 1), (5, 1), (6, 1), (8, 17), (12, 25)}
FEATURES = ["intercept", "lag1_ratio", "lag7_ratio", "dow_norm", "is_weekend", "is_holiday", "month_norm"]
HORIZON = 7


def features(d: date, lag1: float, lag7: float, ma7: float) -> list[float]:
    dow = d.weekday()  # Senin=0
    return [
        1.0,
        lag1 / ma7,
        lag7 / ma7,
        dow / 6.0,
        1.0 if dow >= 5 else 0.0,
        1.0 if (d.month, d.day) in FIXED_HOLIDAYS else 0.0,
        d.month / 12.0,
    ]


def load_series(path: str) -> dict[str, dict[date, float]]:
    per_store: dict[str, dict[date, float]] = {}
    with open(path, newline="", encoding="utf-8") as f:
        for row in csv.DictReader(f):
            y, m, d = (int(x) for x in row["date"].split("-"))
            per_store.setdefault(row["store_id"], {})[date(y, m, d)] = float(row["total_sales"])
    return per_store


def fill_gaps(by_date: dict[date, float]) -> dict[date, float]:
    """Hari tanpa catatan diisi rata-rata hari yang sama 1-2 minggu sebelumnya
    (atau rata-rata 7 hari terakhir). Aplikasi melakukan hal yang sama."""
    days = sorted(by_date)
    out = dict(by_date)
    d = days[0]
    while d <= days[-1]:
        if d not in out:
            same = [out[d - timedelta(days=k)] for k in (7, 14) if (d - timedelta(days=k)) in out]
            if same:
                out[d] = sum(same) / len(same)
            else:
                prev = [out[d - timedelta(days=k)] for k in range(1, 8) if (d - timedelta(days=k)) in out]
                out[d] = sum(prev) / len(prev) if prev else 0.0
        d += timedelta(days=1)
    return out


def one_step_samples(series: dict[date, float], dates: list[date]):
    X, y = [], []
    for d in dates:
        window = [series.get(d - timedelta(days=k)) for k in range(1, 8)]
        if any(w is None for w in window):
            continue
        ma7 = sum(window) / 7.0
        if ma7 <= 0 or series[d] <= 0:
            continue
        X.append(features(d, window[0], window[6], ma7))
        y.append(series[d] / ma7)
    return X, y


def forecast(series: dict[date, float], start: date, coef: np.ndarray, horizon: int = HORIZON) -> list[float]:
    """Prediksi rekursif mulai tanggal `start` memakai data sebelum `start`."""
    hist = {d: v for d, v in series.items() if d < start}
    out = []
    for k in range(horizon):
        d = start + timedelta(days=k)
        window = [hist[d - timedelta(days=j)] for j in range(1, 8)]
        ma7 = sum(window) / 7.0
        ratio = float(np.dot(coef, features(d, window[0], window[6], ma7)))
        pred = max(0.0, ratio * ma7)
        hist[d] = pred
        out.append(pred)
    return out


def mape(actual, pred) -> float:
    pairs = [(a, p) for a, p in zip(actual, pred) if a > 0]
    return 100.0 * sum(abs(a - p) / a for a, p in pairs) / len(pairs)


def main():
    here = os.path.dirname(os.path.abspath(__file__))
    root = os.path.abspath(os.path.join(here, "..", ".."))
    data_path = os.path.join(root, "data", "synthetic_sales.csv")

    raw = load_series(data_path)
    stores = {sid: fill_gaps(s) for sid, s in raw.items()}

    # Split kronologis per warung: 80% awal = latih, 20% akhir = uji
    Xtr, ytr, tests = [], [], {}
    for sid, s in stores.items():
        days = sorted(s)
        cut = days[int(len(days) * 0.8)]
        X, y = one_step_samples(s, [d for d in days if d < cut])
        Xtr += X
        ytr += y
        tests[sid] = (s, cut, days[-1])

    coef, *_ = np.linalg.lstsq(np.array(Xtr), np.array(ytr), rcond=None)

    # Evaluasi rekursif 7 hari: mulai dari setiap hari di periode uji
    act, pred_model, pred_snaive, pred_ma7 = [], [], [], []
    for sid, (s, cut, last) in tests.items():
        start = cut
        while start + timedelta(days=HORIZON - 1) <= last:
            real = [raw[sid].get(start + timedelta(days=k), 0.0) for k in range(HORIZON)]
            p = forecast(s, start, coef)
            hist7 = [s[start - timedelta(days=7 - k)] for k in range(HORIZON)]  # minggu lalu
            ma = sum(hist7) / 7.0
            act += real
            pred_model += p
            pred_snaive += hist7
            pred_ma7 += [ma] * HORIZON
            start += timedelta(days=1)

    m_model = mape(act, pred_model)
    m_snaive = mape(act, pred_snaive)
    m_ma7 = mape(act, pred_ma7)
    total_err = []
    for i in range(0, len(act), HORIZON):
        a, p = sum(act[i:i + HORIZON]), sum(pred_model[i:i + HORIZON])
        if a > 0:
            total_err.append(abs(a - p) / a * 100)
    m_weekly = sum(total_err) / len(total_err)

    print("=" * 64)
    print("  MODEL PREDIKSI PENJUALAN — REGRESI LINEAR (RASIO)")
    print("=" * 64)
    print(f"  Data latih   : {len(ytr)} sampel dari {len(stores)} warung")
    print(f"  Evaluasi     : prediksi rekursif {HORIZON} hari, {len(act) // HORIZON} titik awal")
    print("-" * 64)
    print(f"  MAPE harian  — model kita      : {m_model:6.2f}%")
    print(f"  MAPE harian  — minggu lalu     : {m_snaive:6.2f}%")
    print(f"  MAPE harian  — rata-rata 7 hari: {m_ma7:6.2f}%")
    print(f"  Galat total 7 hari (model)     : {m_weekly:6.2f}%")
    print("-" * 64)
    for name, c in zip(FEATURES, coef):
        print(f"    {name:<12} {c: .5f}")

    out = {
        "model": "linreg_ratio_v1",
        "target": "sales / rolling_mean_7",
        "features": FEATURES,
        "coef": [round(float(c), 6) for c in coef],
        "fixed_holidays": sorted([list(h) for h in FIXED_HOLIDAYS]),
        "min_days": 7,
        "metrics": {
            "mape_daily": round(m_model, 2),
            "mape_daily_seasonal_naive": round(m_snaive, 2),
            "mape_daily_ma7": round(m_ma7, 2),
            "error_weekly_total": round(m_weekly, 2),
        },
    }
    exported = os.path.join(root, "ml", "exported", "sales_forecast.json")
    os.makedirs(os.path.dirname(exported), exist_ok=True)
    with open(exported, "w", encoding="utf-8") as f:
        json.dump(out, f, indent=2)
    shutil.copy2(exported, os.path.join(root, "assets", "models", "sales_forecast.json"))
    print(f"\n  Tersimpan: {exported}\n  Disalin ke assets/models/sales_forecast.json")


if __name__ == "__main__":
    main()
