<div align="center">

<img src="docs/logo.png" alt="Logo WarungPandai" width="140" />

# WarungPandai

### Catat penjualan, lihat perkiraan minggu depan, dengar suara pelanggan.

Aplikasi Android untuk warung dan UMKM, dengan prediksi penjualan dan analisis sentimen yang dihitung **langsung di HP**.

`Flutter` · `Dart` · `Python (scikit-learn)` · `Vercel` · `SerpApi` · `Google Calendar`

**PBL Politeknik Negeri Malang · TI-3A · Semester 5**

</div>

---

## 📸 Tampilan

<table>
  <tr>
    <td align="center" width="25%"><img src="docs/screenshots/beranda.jpg" alt="Beranda dengan prediksi penjualan" /></td>
    <td align="center" width="25%"><img src="docs/screenshots/ambil-ulasan.jpg" alt="Mengambil ulasan Google" /></td>
    <td align="center" width="25%"><img src="docs/screenshots/hasil-analisis.jpg" alt="Hasil analisis sentimen" /></td>
    <td align="center" width="25%"><img src="docs/screenshots/riwayat-sentimen.jpg" alt="Riwayat sentimen" /></td>
  </tr>
  <tr>
    <td align="center"><b>Prediksi & tanggal merah</b></td>
    <td align="center"><b>Ambil ulasan Google</b></td>
    <td align="center"><b>Analisis sentimen</b></td>
    <td align="center"><b>Riwayat</b></td>
  </tr>
</table>

<sub>Semua data di tangkapan layar adalah data contoh.</sub>

---

## 💡 Kenapa dibuat

Pemilik warung sering harus menebak: *besok stok berapa? pelanggan sebenarnya puas tidak?*
WarungPandai menjawab dua pertanyaan itu dari catatan penjualan sendiri dan ulasan yang sudah ada di Google Maps, tanpa perlu mendaftar akun.

---

## ✨ Yang bisa dilakukan

### 📝 Catat penjualan
Dua cara: ketik nominal dengan cepat, atau pilih per barang. Barang terlaris dihitung otomatis.

### 📈 Prediksi 7 hari
Perkiraan omzet seminggu ke depan dari catatan Anda (minimal 7 hari). Kalau ada tanggal merah atau cuti bersama, muncul keterangannya di bawah grafik.

### 💬 Analisis sentimen
- **Teks manual:** tempel satu ulasan, lihat apakah positif, netral, atau negatif.
- **Google Review:** cari nama warung, ambil ulasannya, analisis sekaligus. Muncul skor positif, sebaran, dan keluhan yang paling sering.

### 🗂️ Riwayat
Tren penjualan, akurasi prediksi, dan ulasan tersimpan. Ulasan bisa dihapus satu per satu (bisa diurungkan) atau sekaligus.

---

## 🚀 Mulai cepat

Butuh Flutter (Dart 3.13+). Di Windows, pakai PowerShell atau CMD, bukan WSL.

```bash
flutter pub get
flutter run
```

Membuat APK:

```bash
flutter build apk --release
```

Tidak ada yang perlu diatur: aplikasi sudah tersambung ke backend produksi, dan saat pertama dibuka sudah terisi data contoh.

<details>
<summary><b>Memakai backend lokal</b></summary>

```powershell
cd backend
$env:MOCK = "1"; node dev-server.js
```

Lalu jalankan aplikasi dari emulator Android:

```bash
flutter run --dart-define=REVIEWS_API_URL=http://10.0.2.2:3000
```

</details>

---

## 🧩 Arsitektur

```mermaid
flowchart LR
    subgraph Latih["🐍 ml/ (di komputer)"]
        A[Data latih] --> B[Latih model]
    end
    subgraph HP["📱 Aplikasi Flutter"]
        C[Model .json] --> D[Prediksi & sentimen]
        E[(Penyimpanan HP)] <--> D
    end
    subgraph Server["☁️ backend/ (Vercel)"]
        F[Perantara API]
    end
    B -- ekspor --> C
    D <-- ulasan & kalender --> F
    F --> G[SerpApi]
    F --> H[Google Calendar]
```

| Prinsip | Artinya |
|---|---|
| **Hitung di HP** | Teks ulasan tidak dikirim ke layanan AI mana pun. |
| **Data milik pengguna** | Disimpan di HP. Tanpa akun dan database. Hapus aplikasi = data hilang. |
| **Kunci aman** | API key hanya ada di server, tidak pernah di dalam aplikasi. |
| **Tetap jalan saat offline** | Catatan, prediksi, dan analisis manual tidak butuh internet. |

Internet hanya dipakai untuk mengambil ulasan Google dan memperbarui kalender libur.

---

## 🧠 Model

| | Prediksi penjualan | Sentimen |
|---|---|---|
| **Metode** | Regresi linear atas rasio terhadap rata-rata 7 hari | TF-IDF (1–2 gram) + Logistic Regression |
| **Keluaran** | Omzet harian, 7 hari ke depan | Positif · Netral · Negatif |
| **Data latih** | `data/synthetic_sales.csv` (buatan) | SmSA |

### ⚠️ Keterbatasan

- Model prediksi dilatih dengan **data buatan**, jadi akurasinya belum mewakili warung sungguhan.
- Kelas **Netral** paling sulit dikenali model sentimen.
- "Ringkasan Otomatis" memakai aturan sederhana (proporsi dan kata kunci), bukan AI generatif.
- Idul Fitri hanya ditampilkan sebagai keterangan, tidak memengaruhi angka prediksi.
- Ulasan Google: maksimal sekitar 960 per pengambilan. Kuota SerpApi gratis 250 pencarian per bulan dan dipakai bersama.

<details>
<summary><b>Melatih ulang model</b></summary>

Gunakan Python 3.11 atau 3.12. Letakkan `train_preprocess.tsv` dan `valid_preprocess.tsv` (SmSA) di `data/raw/smsa/` karena folder itu tidak masuk Git.

```powershell
cd ml
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
python generate_sales_data.py
python src\train_sales_forecast.py
python src\train_and_export_sentiment.py
```

Hasilnya ditulis ke `ml/exported/` lalu disalin ke `assets/models/`. Aplikasi membaca berkas `.json`; berkas `.tflite` ikut diekspor tetapi belum dipakai.

</details>

---

## 📁 Struktur

```
WarungPandai
├── lib/
│   ├── app/          tema & navigasi
│   ├── core/         format angka/tanggal, ringkasan
│   ├── data/         penyimpanan & klien backend
│   ├── features/     dashboard · sales_input · sentiment · history
│   ├── ml/           prediksi & klasifikasi sentimen
│   └── shared/       widget bersama
├── assets/           bobot model & font Outfit (SIL OFL 1.1)
├── backend/          fungsi serverless Vercel → lihat backend/README.md
├── ml/               Python: buat data, latih, ekspor
├── data/             dataset
└── test/             unit & widget test
```

---

## ✅ Pengujian

```powershell
flutter analyze
flutter test
cd backend; node --test
```

---

## 🤝 Aturan pengembangan

1. Widget tidak membaca penyimpanan atau model langsung; lewat `lib/data/` dan `lib/ml/`.
2. Pemrosesan teks dan fitur di Dart harus sama persis dengan di Python.
3. Berkas model tidak diedit manual; hasilkan lewat skrip latih.
4. API key tidak boleh masuk ke aplikasi atau Git.

---

<div align="center">
<sub>Dokumen proyek (proposal, PRD, desain, test plan, riset) disimpan terpisah di Obsidian.</sub>
</div>
