# WarungPandai — Source Code

Aplikasi mobile prediksi penjualan & analisis sentimen pelanggan untuk UMKM.
PBL Politeknik Negeri Malang · TI-3A · Semester 5

> 📄 **Dokumen proyek** (proposal, PRD, desain, test plan, riset) disimpan di **Obsidian** — bukan di sini.
> Folder ini **murni kode**.

---

## ▶️ Menjalankan

### Aplikasi Flutter

> ⚠️ Flutter SDK terpasang di Windows (`C:\tools\flutter`).
> Jalankan dari **PowerShell / CMD Windows**, bukan dari WSL.

```
flutter pub get
flutter run
```

### Sisi Python (ML)

```bash
cd ml
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
```

---

## 🗂️ Isi Folder

```
lib/               📱 Kode Flutter — 4 layar + provider + repository
assets/models/     🤖 Model .tflite + .json  (hasil dari ml/exported/)
test/              🧪 unit · widget · integration
ml/                🐍 Python — olah data, latih model, ekspor
data/              📊 Dataset
scripts/           ⚙️ Skrip bantu
```

---

## 🔗 Alur Singkat

```
ml/  →  ml/exported/  →  assets/models/  →  lib/
         (Python)         (titik temu)       (Flutter)
```

Yang menyeberang hanya **file**. Tidak ada API, tidak ada server.

---

## ⚠️ Aturan Penting

- Widget **tidak boleh** mengakses database / TFLite langsung — semua lewat repository
- Kode pemrosesan teks di Dart **harus identik** dengan Python
- Model `.tflite` hanya diambil dari `ml/exported/` — jangan mengedit manual
- Setiap `.tflite` **wajib** disertai file `.json` pendamping
