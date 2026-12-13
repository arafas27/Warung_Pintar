# Backend WarungPandai (perantara SerpApi)

Fungsi serverless kecil di Vercel. Tugasnya hanya meneruskan permintaan ke SerpApi
supaya **API key tidak ada di dalam aplikasi**. Tidak ada database, login, atau ML —
analisis sentimen tetap berjalan di HP.

| Endpoint | Fungsi | Biaya kuota SerpApi |
|---|---|---|
| `GET /api/places?q=nama warung` | Cari tempat di Google Maps → `dataId` | 1 pencarian |
| `GET /api/reviews?data_id=…&pages=1` | Ambil ulasan terbaru (maks. 3 halaman) | 1 pencarian per halaman |

Hasil yang sama dilayani CDN Vercel selama 1 jam (`s-maxage=3600`), jadi tidak memakai kuota lagi.

## Coba lokal tanpa API key

```powershell
cd backend
$env:MOCK = "1"; node dev-server.js
```

Lalu jalankan aplikasi dengan `--dart-define=REVIEWS_API_URL=http://localhost:3000`.

## Uji

```powershell
cd backend
node --test
```

## Deploy ke Vercel

1. `cd backend` lalu `npx vercel` (pertama kali: login dan buat proyek; **Root Directory = `backend`**).
2. Di dashboard Vercel → Settings → Environment Variables, isi:
   - `SERPAPI_KEY` — key dari serpapi.com (**wajib**, jangan masuk ke Git).
   - `ALLOWED_DATA_IDS` — daftar `data_id` yang boleh diambil, dipisah koma (**sangat disarankan**, supaya kuota tidak dipakai untuk tempat lain).
   - `ALLOW_ORIGIN` — opsional, mis. alamat versi web aplikasi (bawaan `*`).
3. `npx vercel --prod`, lalu catat alamatnya (mis. `https://warungpandai-api.vercel.app`).
4. Build aplikasi dengan alamat itu:
   `flutter build web --release --dart-define=REVIEWS_API_URL=https://warungpandai-api.vercel.app`
   (APK: `flutter build apk --dart-define=…`).

## Catatan

- Struktur respons SerpApi dibaca dari dokumentasinya; belum diuji dengan key asli. Setelah key ada,
  cek satu kali bahwa teks ulasan (`snippet`) terisi dengan benar.
- SerpApi mengambil data dari halaman Google (bukan API resmi Google).
