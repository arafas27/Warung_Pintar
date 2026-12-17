# Ringkasan Perbandingan Model

## Analisis sentimen (data validasi SmSA, 1.260 ulasan)

| Model | Akurasi valid (%) | F1 makro valid (%) |
|---|---|---|
| Multinomial Naive Bayes | 85,40 | 79,67 |
| Logistic Regression (dipakai) | 87,70 | 83,70 |

![Sentimen](ringkas_sentimen.png)

Logistic Regression yang dipakai aplikasi lebih unggul daripada Multinomial Naive Bayes, dan memberi persentase per kelas yang ditampilkan di aplikasi.

## Prediksi penjualan 7 hari (data simulasi)

| Model | Akurasi prediksi (%) | MAPE harian (%) | Galat total 7 hari (%) |
|---|---|---|---|
| Regresi Linear (dipakai) | 81,52 | 18,48 | 13,29 |
| Ridge | 81,43 | 18,57 | 13,44 |

![Penjualan](ringkas_penjualan.png)

*Sumbu grafik dimulai dari 81 supaya selisih kecil terlihat; selisih sebenarnya sekitar 0,1 poin.*

Regresi Linear yang dipakai aplikasi sedikit lebih akurat daripada Ridge (MAPE lebih kecil berarti galat lebih kecil). Selisihnya kecil (sekitar 0,1 poin MAPE), jadi keduanya praktis setara; Regresi Linear dipilih karena paling sederhana (7 koefisien tanpa parameter regularisasi).

> Catatan: ini ringkasan terhadap satu pembanding untuk tiap tugas. Perbandingan lengkap, termasuk Linear SVM, SGD, dan Gradient Boosting yang skornya setara atau sedikit lebih tinggi, ada di `perbandingan_model.md`. Data penjualan adalah data simulasi.
