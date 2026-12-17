#!/usr/bin/env python3
"""
WarungPandai — Perbandingan Model Machine Learning
==================================================
Membandingkan beberapa kandidat model dengan data dan cara ukur yang sama
dengan model yang dipakai aplikasi, lalu menyimpan hasilnya untuk laporan.

  A. Analisis sentimen (SmSA, 3 kelas). Semua kandidat memakai fitur TF-IDF yang
     sama (1-2 gram, 8.000 fitur). Pembeda hanya algoritma klasifikasinya.
  B. Prediksi penjualan 7 hari (data simulasi). Semua kandidat memakai 7 fitur dan
     target rasio yang sama, dievaluasi dengan prediksi rekursif 7 hari.

Pemilihan model memakai validasi silang pada data latih; angka akhir dilaporkan
pada data validasi/uji yang tidak dipakai untuk memilih.

Penggunaan (dari folder proyek):
    py ml/src/compare_models.py
Hasil: ml/reports/ (perbandingan_model.md, csv, dan grafik png)
"""

import html
import json
import os
import re
import sys
import time
from datetime import timedelta

import numpy as np
import pandas as pd
from sklearn.ensemble import GradientBoostingRegressor, RandomForestClassifier, RandomForestRegressor
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LinearRegression, LogisticRegression, Ridge, SGDClassifier
from sklearn.metrics import accuracy_score, f1_score
from sklearn.model_selection import StratifiedKFold, cross_val_score
from sklearn.naive_bayes import ComplementNB, MultinomialNB
from sklearn.pipeline import make_pipeline
from sklearn.svm import LinearSVC

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8")

SEED = 42
SMSA_MAP = {"negative": "Negatif", "neutral": "Netral", "positive": "Positif"}


def clean_text(text):
    """Sama persis dengan clean_text di train_and_export_sentiment.py dan Dart."""
    if not isinstance(text, str):
        return ""
    text = html.unescape(text).lower()
    text = re.sub(r"http\S+|www\.\S+", " ", text)
    text = re.sub(r"[^a-z0-9\s]", " ", text)
    return re.sub(r"\s+", " ", text).strip()
LABELS = ["Negatif", "Netral", "Positif"]
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUT = os.path.join(ROOT, "ml", "reports")


# --------------------------------------------------------------------------- A. Sentimen
def tfidf():
    return TfidfVectorizer(ngram_range=(1, 2), max_features=8000, min_df=2, sublinear_tf=True)


SENTIMENT_MODELS = {
    "Multinomial Naive Bayes": lambda: MultinomialNB(alpha=0.5),
    "Complement Naive Bayes": lambda: ComplementNB(alpha=0.5),
    "Logistic Regression (dipakai)": lambda: LogisticRegression(max_iter=1000, C=2.0, class_weight="balanced", random_state=SEED),
    "Linear SVM": lambda: LinearSVC(C=0.5, class_weight="balanced", random_state=SEED),
    "SGD (modified Huber)": lambda: SGDClassifier(loss="modified_huber", class_weight="balanced", random_state=SEED, max_iter=50),
    "Random Forest": lambda: RandomForestClassifier(n_estimators=200, class_weight="balanced", n_jobs=-1, random_state=SEED),
}
# Catatan penerapan di ponsel: bisa memberi persentase per kelas? ukuran model, kemudahan ekspor.
SENTIMENT_NOTES = {
    "Multinomial Naive Bayes": ("Ya", "Linear, mudah diekspor"),
    "Complement Naive Bayes": ("Ya", "Linear, mudah diekspor"),
    "Logistic Regression (dipakai)": ("Ya", "Linear, mudah diekspor"),
    "Linear SVM": ("Tidak (perlu kalibrasi)", "Linear, mudah diekspor"),
    "SGD (modified Huber)": ("Ya (kasar)", "Linear, mudah diekspor"),
    "Random Forest": ("Ya", "Ratusan pohon, berat dan rumit diekspor"),
}


def load_smsa():
    def read(name):
        d = pd.read_csv(os.path.join(ROOT, "data", "raw", "smsa", name), sep="\t", header=None, names=["text", "raw"])
        d["label"] = d["raw"].map(SMSA_MAP)
        d["clean"] = d["text"].apply(clean_text)
        return d.dropna(subset=["label"])
    return read("train_preprocess.tsv"), read("valid_preprocess.tsv")


def run_sentiment():
    tr, va = load_smsa()
    cv = StratifiedKFold(n_splits=5, shuffle=True, random_state=SEED)
    vec = tfidf()
    Xtr, Xva = vec.fit_transform(tr["clean"]), vec.transform(va["clean"])
    rows = []
    preds = {}
    for name, make in SENTIMENT_MODELS.items():
        print(f"  [sentimen] {name} ...", flush=True)
        cv_f1 = cross_val_score(make_pipeline(tfidf(), make()), tr["clean"], tr["label"], cv=cv, scoring="f1_macro", n_jobs=1)
        clf = make()
        t0 = time.perf_counter()
        clf.fit(Xtr, tr["label"])
        fit_s = time.perf_counter() - t0
        t0 = time.perf_counter()
        pred = clf.predict(Xva)
        pred_ms = (time.perf_counter() - t0) / len(va) * 1000
        preds[name] = np.asarray(pred)
        f1s = f1_score(va["label"], pred, labels=LABELS, average=None)
        rows.append({
            "Model": name,
            "CV F1 makro (%)": round(cv_f1.mean() * 100, 2),
            "CV simpangan (±)": round(cv_f1.std() * 100, 2),
            "Akurasi valid (%)": round(accuracy_score(va["label"], pred) * 100, 2),
            "F1 makro valid (%)": round(f1_score(va["label"], pred, average="macro") * 100, 2),
            "F1 Negatif (%)": round(f1s[0] * 100, 2),
            "F1 Netral (%)": round(f1s[1] * 100, 2),
            "F1 Positif (%)": round(f1s[2] * 100, 2),
            "Waktu latih (dtk)": round(fit_s, 2),
            "Waktu prediksi (ms/ulasan)": round(pred_ms, 3),
            "Persentase per kelas": SENTIMENT_NOTES[name][0],
            "Ekspor ke aplikasi": SENTIMENT_NOTES[name][1],
        })
    return pd.DataFrame(rows), len(tr), len(va), pd.Series(tr["label"]).value_counts().to_dict(), preds, va["label"].to_numpy()


# --------------------------------------------------------------------------- B. Prediksi penjualan
def run_forecast():
    import train_sales_forecast as fc  # fungsi fitur dan pemuat data yang sama dengan model aplikasi

    raw = fc.load_series(os.path.join(ROOT, "data", "synthetic_sales.csv"))
    stores = {sid: fc.fill_gaps(s) for sid, s in raw.items()}
    Xtr, ytr, tests = [], [], {}
    for sid, s in stores.items():
        days = sorted(s)
        cut = days[int(len(days) * 0.8)]
        X, y = fc.one_step_samples(s, [d for d in days if d < cut])
        Xtr += X
        ytr += y
        tests[sid] = (s, cut, days[-1])
    Xtr, ytr = np.array(Xtr), np.array(ytr)

    models = {
        "Regresi Linear (dipakai)": LinearRegression(fit_intercept=False),
        "Ridge": Ridge(alpha=1.0, fit_intercept=False),
        "Random Forest": RandomForestRegressor(n_estimators=200, min_samples_leaf=3, random_state=SEED, n_jobs=-1),
        "Gradient Boosting": GradientBoostingRegressor(n_estimators=200, max_depth=3, learning_rate=0.05, random_state=SEED),
    }
    notes = {"Regresi Linear (dipakai)": "7 koefisien", "Ridge": "7 koefisien",
             "Random Forest": "Ratusan pohon", "Gradient Boosting": "Ratusan pohon"}

    def forecast(series, start, predict):
        hist = {d: v for d, v in series.items() if d < start}
        out = []
        for k in range(fc.HORIZON):
            d = start + timedelta(days=k)
            w = [hist[d - timedelta(days=j)] for j in range(1, 8)]
            ma7 = sum(w) / 7.0
            ratio = float(predict(np.array([fc.features(d, w[0], w[6], ma7)]))[0])
            hist[d] = max(0.0, ratio * ma7)
            out.append(hist[d])
        return out

    results = {}
    act, base = [], {"Minggu lalu (pembanding)": [], "Rata-rata 7 hari (pembanding)": []}
    first = True
    for name, model in models.items():
        print(f"  [penjualan] {name} ...", flush=True)
        t0 = time.perf_counter()
        model.fit(Xtr, ytr)
        fit_s = time.perf_counter() - t0
        preds = []
        for sid, (s, cut, last) in tests.items():
            start = cut
            while start + timedelta(days=fc.HORIZON - 1) <= last:
                if first:
                    real = [raw[sid].get(start + timedelta(days=k), 0.0) for k in range(fc.HORIZON)]
                    act += real
                    h7 = [s[start - timedelta(days=7 - k)] for k in range(fc.HORIZON)]
                    base["Minggu lalu (pembanding)"] += h7
                    base["Rata-rata 7 hari (pembanding)"] += [sum(h7) / 7.0] * fc.HORIZON
                preds += forecast(s, start, model.predict)
                start += timedelta(days=1)
        first = False
        results[name] = (preds, fit_s)

    def score(p):
        a = np.array(act)
        p = np.array(p)
        ok = a > 0
        wk = [abs(sum(act[i:i + 7]) - sum(p[i:i + 7])) / sum(act[i:i + 7]) * 100 for i in range(0, len(act), 7) if sum(act[i:i + 7]) > 0]
        return (round(float(np.mean(np.abs(a[ok] - p[ok]) / a[ok]) * 100), 2),
                round(float(np.mean(np.abs(a - p)) / 1000), 1),
                round(float(np.mean(wk)), 2))

    rows = []
    for name, (p, fit_s) in results.items():
        m, mae, wk = score(p)
        rows.append({"Model": name, "MAPE harian (%)": m, "MAE harian (Rp ribu)": mae, "Galat total 7 hari (%)": wk,
                     "Waktu latih (dtk)": round(fit_s, 2), "Ukuran model": notes[name]})
    for name, p in base.items():
        m, mae, wk = score(p)
        rows.append({"Model": name, "MAPE harian (%)": m, "MAE harian (Rp ribu)": mae, "Galat total 7 hari (%)": wk,
                     "Waktu latih (dtk)": 0.0, "Ukuran model": "Tanpa model"})
    return pd.DataFrame(rows), len(ytr), len(act) // 7, len(stores)


# --------------------------------------------------------------------------- Laporan
def grafik(sdf, fdf):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt

    hijau, abu = "#2DD4A0", "#8A91A0"
    s = sdf.sort_values("F1 makro valid (%)")
    fig, ax = plt.subplots(figsize=(8, 4))
    ax.barh(s["Model"], s["F1 makro valid (%)"], color=[hijau if "dipakai" in m else abu for m in s["Model"]])
    for i, v in enumerate(s["F1 makro valid (%)"]):
        ax.text(v + 0.3, i, f"{v:.1f}", va="center", fontsize=9)
    ax.set_xlim(max(0, s["F1 makro valid (%)"].min() - 8), s["F1 makro valid (%)"].max() + 4)
    ax.set_xlabel("F1 makro pada data validasi SmSA (%)")
    ax.set_title("Perbandingan model analisis sentimen")
    ax.spines[["top", "right"]].set_visible(False)
    fig.tight_layout()
    fig.savefig(os.path.join(OUT, "grafik_sentimen.png"), dpi=200)
    plt.close(fig)

    f = fdf.sort_values("MAPE harian (%)", ascending=False)
    fig, ax = plt.subplots(figsize=(8, 4))
    ax.barh(f["Model"], f["MAPE harian (%)"], color=[hijau if "dipakai" in m else abu for m in f["Model"]])
    for i, v in enumerate(f["MAPE harian (%)"]):
        ax.text(v + 0.2, i, f"{v:.1f}", va="center", fontsize=9)
    ax.set_xlabel("MAPE harian (%), makin kecil makin baik")
    ax.set_title("Perbandingan model prediksi penjualan (data simulasi)")
    ax.spines[["top", "right"]].set_visible(False)
    fig.tight_layout()
    fig.savefig(os.path.join(OUT, "grafik_penjualan.png"), dpi=200)
    plt.close(fig)


def bootstrap_selisih(truth, pa, pb, n=2000):
    """Selisih F1 makro (B - A) pada data validasi yang diacak ulang berpasangan."""
    rng = np.random.default_rng(SEED)
    d = []
    for _ in range(n):
        i = rng.integers(0, len(truth), len(truth))
        d.append(f1_score(truth[i], pb[i], average="macro") - f1_score(truth[i], pa[i], average="macro"))
    d = np.array(d) * 100
    return float(d.mean()), float(np.percentile(d, 2.5)), float(np.percentile(d, 97.5))


def md_table(df):
    cols = list(df.columns)
    out = ["| " + " | ".join(cols) + " |", "|" + "|".join(["---"] * len(cols)) + "|"]
    for _, r in df.iterrows():
        out.append("| " + " | ".join(str(r[c]).replace(".", ",") if isinstance(r[c], float) else str(r[c]) for c in cols) + " |")
    return "\n".join(out)


def main():
    os.makedirs(OUT, exist_ok=True)
    print("Perbandingan model sentimen ...")
    sdf, n_tr, n_va, dist, preds, truth = run_sentiment()
    print("Perbandingan model prediksi penjualan ...")
    fdf, n_samples, n_windows, n_stores = run_forecast()
    sdf.to_csv(os.path.join(OUT, "perbandingan_sentimen.csv"), index=False, encoding="utf-8-sig")
    fdf.to_csv(os.path.join(OUT, "perbandingan_penjualan.csv"), index=False, encoding="utf-8-sig")
    grafik(sdf, fdf)
    json.dump({"sentimen": sdf.to_dict("records"), "penjualan": fdf.to_dict("records")},
              open(os.path.join(OUT, "perbandingan_model.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)

    pakai = "Logistic Regression (dipakai)"
    selisih = {}
    for m in sdf["Model"]:
        if m != pakai:
            selisih[m] = bootstrap_selisih(truth, preds[pakai], preds[m])
    json.dump(selisih, open(os.path.join(OUT, "uji_selisih_sentimen.json"), "w", encoding="utf-8"), indent=1)
    print("\nSelisih F1 makro terhadap model yang dipakai (rata-rata, batas 95%):")
    for m, (a, lo, hi) in selisih.items():
        print(f"  {m:<28} {a:+.2f}  [{lo:+.2f}; {hi:+.2f}]")

    best_s = sdf.sort_values("F1 makro valid (%)", ascending=False).iloc[0]
    best_f = fdf[~fdf["Model"].str.contains("pembanding")].sort_values("MAPE harian (%)").iloc[0]
    print("\n=== SENTIMEN ===\n", sdf[["Model", "CV F1 makro (%)", "Akurasi valid (%)", "F1 makro valid (%)", "Waktu latih (dtk)"]].to_string(index=False))
    print("\n=== PENJUALAN ===\n", fdf.to_string(index=False))
    print(f"\nTerbaik sentimen: {best_s['Model']} | terbaik penjualan: {best_f['Model']}")
    with open(os.path.join(OUT, "_ringkas.json"), "w", encoding="utf-8") as f:
        json.dump({"n_tr": n_tr, "n_va": n_va, "dist": dist, "n_samples": n_samples, "n_windows": n_windows, "n_stores": n_stores}, f)


if __name__ == "__main__":
    main()
