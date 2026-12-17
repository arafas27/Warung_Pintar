# Perbandingan Model Machine Learning WarungPandai

Dibuat otomatis oleh `ml/src/compare_models.py` (hasil mentah: file `.csv` dan `.json` di folder ini).

## 1. Analisis sentimen (positif / netral / negatif)

**Data:** SmSA (IndoNLU), 11.000 ulasan latih (6.416 positif, 3.436 negatif, 1.148 netral) dan 1.260 ulasan validasi. Semua kandidat memakai fitur yang sama: TF-IDF 1-2 gram, 8.000 fitur, sehingga yang dibandingkan hanya algoritmanya.

**Cara ukur:** validasi silang 5 lipatan pada data latih (CV) untuk memilih model, lalu skor pada data validasi yang tidak dipakai memilih. Metrik utama F1 makro karena kelas netral jarang.

### Hasil

| Model | CV F1 makro (%) | Akurasi valid (%) | F1 makro valid (%) | F1 Negatif (%) | F1 Netral (%) | F1 Positif (%) |
|---|---|---|---|---|---|---|
| Multinomial Naive Bayes | 77,45 | 85,40 | 79,67 | 80,44 | 67,92 | 90,64 |
| Complement Naive Bayes | 79,52 | 85,48 | 80,71 | 80,48 | 71,00 | 90,65 |
| Logistic Regression (dipakai) | 84,28 | 87,70 | 83,70 | 84,77 | 74,37 | 91,95 |
| Linear SVM | 84,92 | 88,41 | 84,50 | 85,43 | 75,66 | 92,41 |
| SGD (modified Huber) | 84,21 | 88,57 | 84,56 | 85,64 | 75,37 | 92,66 |
| Random Forest | 81,71 | 86,03 | 81,74 | 79,85 | 74,14 | 91,24 |

![Grafik sentimen](grafik_sentimen.png)

### Biaya dan kesiapan dipasang di aplikasi

| Model | Waktu latih (dtk) | Waktu prediksi (ms/ulasan) | Persentase per kelas | Ekspor ke aplikasi |
|---|---|---|---|---|
| Multinomial Naive Bayes | 0,02 | 0,000 | Ya | Linear, mudah diekspor |
| Complement Naive Bayes | 0,02 | 0,000 | Ya | Linear, mudah diekspor |
| Logistic Regression (dipakai) | 0,53 | 0,000 | Ya | Linear, mudah diekspor |
| Linear SVM | 0,12 | 0,000 | Tidak (perlu kalibrasi) | Linear, mudah diekspor |
| SGD (modified Huber) | 0,05 | 0,001 | Ya (kasar) | Linear, mudah diekspor |
| Random Forest | 3,00 | 0,042 | Ya | Ratusan pohon, berat dan rumit diekspor |

### Apakah selisihnya nyata?

Selisih F1 makro terhadap Logistic Regression (model yang dipakai), dari 2.000 kali pengacakan ulang data validasi. "Nyata" berarti rentang 95% tidak memuat nol.

| Model | Selisih rata-rata (poin) | Rentang 95% | Nyata? |
|---|---|---|---|
| Multinomial Naive Bayes | -4,01 | -6,81 sampai -1,22 | Ya |
| Complement Naive Bayes | -2,97 | -5,50 sampai -0,49 | Ya |
| Linear SVM | +0,81 | -0,19 sampai +1,81 | Tidak |
| SGD (modified Huber) | +0,86 | -0,32 sampai +2,05 | Tidak |
| Random Forest | -1,97 | -4,72 sampai +0,67 | Tidak |

### Kesimpulan sentimen

- Naive Bayes jelas lebih rendah (selisih nyata). Random Forest juga lebih rendah, lebih lambat dilatih, dan modelnya berupa ratusan pohon yang berat dipasang di ponsel.
- **Linear SVM dan SGD sedikit lebih tinggi (sekitar 0,8 poin), tetapi selisihnya belum nyata** (rentang 95% memuat nol). Dengan 1.260 ulasan validasi, selisih sekecil itu belum bisa dibedakan dari kebetulan.
- **Logistic Regression dipertahankan** karena skornya setara dengan yang terbaik dan memberi persentase per kelas yang langsung ditampilkan di aplikasi (mis. "Positif 69%"). Linear SVM tidak punya persentase tanpa kalibrasi tambahan. Bobotnya juga langsung diekspor ke TFLite dan JSON yang sudah dipakai aplikasi.

## 2. Prediksi penjualan 7 hari

**Data:** `data/synthetic_sales.csv`, **data simulasi** dari 5 warung (684 sampel latih). Pembagian kronologis per warung: 80% awal untuk latih, 20% akhir untuk uji. Semua kandidat memakai 7 fitur dan target rasio yang sama dengan model aplikasi, dan dievaluasi dengan prediksi rekursif 7 hari pada 150 titik awal.

### Hasil

| Model | MAPE harian (%) | MAE harian (Rp ribu) | Galat total 7 hari (%) | Waktu latih (dtk) | Ukuran model |
|---|---|---|---|---|---|
| Regresi Linear (dipakai) | 18,48 | 122,50 | 13,29 | 0,01 | 7 koefisien |
| Ridge | 18,57 | 122,70 | 13,44 | 0,00 | 7 koefisien |
| Random Forest | 17,92 | 122,80 | 14,10 | 0,21 | Ratusan pohon |
| Gradient Boosting | 17,36 | 119,20 | 13,20 | 0,31 | Ratusan pohon |
| Minggu lalu (pembanding) | 19,90 | 139,10 | 13,33 | 0,00 | Tanpa model |
| Rata-rata 7 hari (pembanding) | 21,24 | 134,60 | 13,33 | 0,00 | Tanpa model |

![Grafik penjualan](grafik_penjualan.png)

### Kesimpulan prediksi

- Semua model berada di kisaran MAPE 17 sampai 19 persen, hanya sedikit di atas pembanding "minggu lalu" (19,9%).
- Gradient Boosting paling kecil MAPE hariannya (17,4%), selisih sekitar 1,1 poin dari Regresi Linear (18,5%). Pada galat total 7 hari, yang paling berguna untuk belanja stok, keduanya hampir sama (13,2% dan 13,3%).
- **Regresi Linear dipertahankan:** hanya 7 koefisien, mudah dijelaskan, dan ringan dipasang di aplikasi. Keunggulan Gradient Boosting kecil dan belum bisa dipastikan karena datanya simulasi, hanya 5 warung, dan titik uji saling tumpang tindih sehingga tidak independen.

## 3. Keterbatasan (perlu ditulis di laporan)

- Model sentimen dilatih dan diuji pada SmSA (ulasan umum berbahasa Indonesia), belum pada ulasan warung sungguhan.
- Model prediksi diuji pada data simulasi. Angka ini belum mewakili warung sungguhan.
- Pemilihan memakai validasi silang, tetapi tidak ada data uji terpisah ketiga; selisih di bawah sekitar 1 poin sebaiknya tidak dipakai sebagai alasan memilih model.
