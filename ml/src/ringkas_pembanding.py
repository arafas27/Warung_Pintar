"""Ringkasan perbandingan: model yang dipakai vs model pembanding terpilih (hasil dari compare_models.py)."""
import os

import matplotlib
import pandas as pd

matplotlib.use("Agg")
import matplotlib.pyplot as plt

R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "reports")
SENT = ["Logistic Regression (dipakai)", "Multinomial Naive Bayes"]
JUAL = ["Regresi Linear (dipakai)", "Ridge"]
HIJAU, ABU = "#2DD4A0", "#8A91A0"


def koma(v, d=1):
    return f"{v:.{d}f}".replace(".", ",")


def grafik(df, kolom, judul, label, nama, naik, xmin=None, desimal=1):
    d = df.sort_values(kolom, ascending=naik)
    fig, ax = plt.subplots(figsize=(8, 3.6))
    ax.barh(d["Model"], d[kolom], color=[HIJAU if "dipakai" in m else ABU for m in d["Model"]])
    for i, v in enumerate(d[kolom]):
        ax.text(v + (d[kolom].max() - (xmin or 0)) * 0.01, i, koma(v, desimal), va="center", fontsize=10)
    if xmin is not None:
        ax.set_xlim(xmin, d[kolom].max() + (d[kolom].max() - xmin) * 0.12)
    ax.set_xlabel(label)
    ax.set_title(judul)
    ax.spines[["top", "right"]].set_visible(False)
    fig.tight_layout()
    fig.savefig(os.path.join(R, nama), dpi=200)
    plt.close(fig)


s = pd.read_csv(os.path.join(R, "perbandingan_sentimen.csv"))
s = s[s["Model"].isin(SENT)]
j = pd.read_csv(os.path.join(R, "perbandingan_penjualan.csv"))
j = j[j["Model"].isin(JUAL)].copy()
j["Akurasi prediksi (%)"] = 100 - j["MAPE harian (%)"]
grafik(s, "F1 makro valid (%)", "Model sentimen: yang dipakai vs pembanding", "F1 makro pada data validasi SmSA (%)", "ringkas_sentimen.png", True)
grafik(j, "Akurasi prediksi (%)", "Prediksi penjualan: yang dipakai vs pembanding", "Akurasi prediksi harian = 100 - MAPE (%), sumbu dimulai dari 81", "ringkas_penjualan.png", True, xmin=81.0, desimal=2)


def tabel(df, kolom):
    o = ["| " + " | ".join(kolom) + " |", "|" + "|".join(["---"] * len(kolom)) + "|"]
    for _, r in df.iterrows():
        o.append("| " + " | ".join(koma(r[c], 2) if isinstance(r[c], float) else str(r[c]) for c in kolom) + " |")
    return "\n".join(o)


md = f"""# Ringkasan Perbandingan Model

## Analisis sentimen (data validasi SmSA, 1.260 ulasan)

{tabel(s, ["Model", "Akurasi valid (%)", "F1 makro valid (%)"])}

![Sentimen](ringkas_sentimen.png)

Logistic Regression yang dipakai aplikasi lebih unggul daripada Multinomial Naive Bayes, dan memberi persentase per kelas yang ditampilkan di aplikasi.

## Prediksi penjualan 7 hari (data simulasi)

{tabel(j, ["Model", "Akurasi prediksi (%)", "MAPE harian (%)", "Galat total 7 hari (%)"])}

![Penjualan](ringkas_penjualan.png)

*Sumbu grafik dimulai dari 81 supaya selisih kecil terlihat; selisih sebenarnya sekitar 0,1 poin.*

Regresi Linear yang dipakai aplikasi sedikit lebih akurat daripada Ridge (MAPE lebih kecil berarti galat lebih kecil). Selisihnya kecil (sekitar 0,1 poin MAPE), jadi keduanya praktis setara; Regresi Linear dipilih karena paling sederhana (7 koefisien tanpa parameter regularisasi).

> Catatan: ini ringkasan terhadap satu pembanding untuk tiap tugas. Perbandingan lengkap, termasuk Linear SVM, SGD, dan Gradient Boosting yang skornya setara atau sedikit lebih tinggi, ada di `perbandingan_model.md`. Data penjualan adalah data simulasi.
"""
open(os.path.join(R, "ringkas_perbandingan.md"), "w", encoding="utf-8").write(md)
print("ok")
