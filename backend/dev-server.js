'use strict';
// Server lokal untuk mencoba backend tanpa Vercel.
//   node dev-server.js              -> memakai SERPAPI_KEY asli dari environment
//   MOCK=1 node dev-server.js       -> data contoh, tanpa key dan tanpa kuota
const http = require('node:http');
const { URL } = require('node:url');

const MOCK = process.env.MOCK === '1';
if (MOCK) process.env.SERPAPI_KEY = process.env.SERPAPI_KEY || 'mock';

const MOCK_ID = '0x2e7882aa:0xdeadbeef01';
const MOCK_TEXTS = [
  ['Ayam gepreknya mantap, sambelnya pas dan pelayanannya cepat banget.', 5],
  ['Antreannya lama banget pas jam makan siang, nasi juga datang agak dingin.', 2],
  ['Rasa standar aja sih, harga oke lah.', 3],
  ['Kopinya mantap, harganya terjangkau.', 5],
  ['Tempatnya bersih dan pelayannya ramah sekali.', 5],
  ['Mie ayamnya hambar dan pelayanannya lambat, kecewa.', 1],
  ['Harga murah, rasa enak, tempat nyaman. Pasti balik lagi.', 5],
  ['Porsinya banyak dan rasanya enak, recommended!', 5],
  ['Pesanan datang terlambat, harus nunggu hampir satu jam.', 2],
  ['Enak dan murah, cocok buat anak kos.', 4],
];
const MOCK_NAMES = ['Rudi Santoso', 'Dina Putri', 'Agus Wijaya', 'Sari Lestari', 'Budi Hartono', 'Maya Anggraini', 'Eko Prasetyo', 'Lina Marlina', 'Tono Saputra', 'Rina Kusuma'];

function mockFetch(url) {
  const engine = url.searchParams.get('engine');
  let body;
  if (engine === 'google_maps') {
    body = {
      local_results: [
        { title: 'Warung Contoh Bu Sari', address: 'Jl. Soekarno Hatta, Malang', rating: 4.4, reviews: 128, data_id: MOCK_ID },
        { title: 'Warung Contoh Pak Budi', address: 'Jl. Veteran, Malang', rating: 4.1, reviews: 53, data_id: '0x2e7882bb:0xdeadbeef02' },
      ],
    };
  } else {
    const now = Date.now();
    const TOTAL = 87;
    const token = url.searchParams.get('next_page_token');
    const start = token ? Number(token) : 0;
    const size = token ? 20 : 10; // halaman pertama 10, berikutnya 20
    const end = Math.min(start + size, TOTAL);
    body = {
      place_info: { title: 'Warung Contoh Bu Sari', rating: 4.4, reviews: TOTAL },
      reviews: Array.from({ length: end - start }, (_, k) => {
        const i = start + k;
        const [snippet, rating] = MOCK_TEXTS[(i * 7) % MOCK_TEXTS.length];
        return {
          review_id: `mock-${i}`,
          snippet,
          rating,
          iso_date: new Date(now - i * 86400000).toISOString(),
          user: { name: MOCK_NAMES[i % MOCK_NAMES.length] },
        };
      }),
      serpapi_pagination: end < TOTAL ? { next_page_token: String(end) } : {},
    };
  }
  return Promise.resolve({ ok: true, status: 200, json: async () => body });
}

if (MOCK) {
  const real = global.fetch;
  global.fetch = (url, ...rest) =>
    String(url).startsWith('https://serpapi.com/') ? mockFetch(new URL(url)) : real(url, ...rest);
}

const routes = {
  '/api/places': require('./api/places'),
  '/api/reviews': require('./api/reviews'),
};

http
  .createServer((req, res) => {
    const u = new URL(req.url, 'http://localhost');
    const handler = routes[u.pathname];
    if (!handler) {
      res.writeHead(404, { 'Content-Type': 'application/json' });
      return res.end('{"error":"tidak ditemukan"}');
    }
    req.query = Object.fromEntries(u.searchParams);
    res.status = (code) => {
      res.statusCode = code;
      return res;
    };
    res.json = (obj) => {
      res.setHeader('Content-Type', 'application/json');
      res.end(JSON.stringify(obj));
    };
    handler(req, res);
  })
  .listen(Number(process.env.PORT) || 3000, () =>
    console.log(`Backend lokal di http://localhost:${process.env.PORT || 3000} ${MOCK ? '(MODE CONTOH)' : ''}`),
  );
