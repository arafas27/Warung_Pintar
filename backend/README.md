# Backend WarungPandai

Fungsi serverless kecil di Vercel. Tugasnya meneruskan permintaan ke layanan luar supaya
**API key tidak ada di dalam aplikasi**. Tidak ada database, login, atau ML; analisis
sentimen tetap berjalan di HP.

Alamat produksi: `https://warungpandai-api.vercel.app`

## Endpoint

| Endpoint | Fungsi | Biaya |
|---|---|---|
| `GET /api/places?q=nama warung` | Cari tempat di Google Maps, hasil berisi `dataId` (maks. 8) | 1 pencarian SerpApi |
| `GET /api/reviews?data_id=…` | Ulasan, terbaru dulu | 1 pencarian SerpApi per halaman |
| `GET /api/holidays?year=2026` | Tanggal merah dan cuti bersama Indonesia | Gratis |

Parameter tambahan `/api/reviews`:

- `days=90`: hanya ulasan dalam N hari terakhir.
- `pages=1`: batasi jumlah halaman (maks. 8 per permintaan).
- `page_token=…`: lanjutkan dari `nextPageToken` jawaban sebelumnya. `null` berarti sudah habis.

Ulasan tanpa teks dibuang. Halaman pertama berisi sekitar 10 ulasan, berikutnya sekitar 20.

Sumber kalender: Google Calendar ("Hari Libur Nasional di Indonesia"). Bila gagal atau kunci
tidak diisi, dipakai `api-harilibur.vercel.app` sebagai cadangan. Jawaban menyertakan `source`.

Jawaban di-cache CDN Vercel selama 1 jam (`s-maxage=3600`), jadi permintaan yang sama
tidak memakai kuota lagi.

## Environment Variables

| Nama | Wajib | Isi |
|---|---|---|
| `SERPAPI_KEY` | ya | Key dari serpapi.com |
| `GOOGLE_CALENDAR_KEY` | tidak | API key Google Cloud, dibatasi ke Google Calendar API |
| `ALLOWED_DATA_IDS` | tidak | Daftar `data_id` yang boleh diambil, dipisah koma. Kosong = semua tempat |
| `ALLOW_ORIGIN` | tidak | Asal web yang diizinkan (bawaan `*`) |

Isi lewat terminal supaya key tidak tersimpan di berkas mana pun:

```powershell
npx vercel env add SERPAPI_KEY production --sensitive
```

## Deploy

```powershell
cd backend
npx vercel deploy --prod
```

Perubahan environment variable baru berlaku setelah deploy ulang. Pertama kali, `npx vercel`
akan meminta login dan membuat proyek.

## Pembatasan pemakaian

Endpoint ini terbuka (tanpa login). Di produksi dipasang aturan Vercel Firewall **10 permintaan
per menit per IP**. Aturan itu diatur di dashboard Vercel, tidak ada di kode, jadi perlu dibuat
lagi bila proyek dipindah. Siapa pun yang tahu alamatnya tetap bisa memakai kuota SerpApi;
`ALLOWED_DATA_IDS` bisa dipakai bila hanya tempat tertentu yang boleh.

## Coba lokal tanpa API key

```powershell
cd backend
$env:MOCK = "1"; node dev-server.js
```

Server berjalan di `http://localhost:3000` dengan data contoh untuk `/api/places` dan
`/api/reviews`. Arahkan aplikasi dengan `--dart-define=REVIEWS_API_URL=http://localhost:3000`.

## Uji

```powershell
cd backend
node --test
```

## Catatan

SerpApi mengambil data dari halaman Google, bukan API resmi Google, jadi bentuk datanya bisa
berubah sewaktu-waktu.
