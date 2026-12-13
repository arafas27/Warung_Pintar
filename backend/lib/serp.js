'use strict';

const SERP_URL = 'https://serpapi.com/search.json';
const DATA_ID_RE = /^0x[0-9a-f]+:0x[0-9a-f]+$/i;
// Halaman per satu permintaan ke fungsi ini (dibatasi waktu eksekusi Vercel).
// Aplikasi melanjutkan dengan nextPageToken sampai ulasan habis.
const MAX_PAGES = 8;

class HttpError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

function setCors(res) {
  res.setHeader('Access-Control-Allow-Origin', process.env.ALLOW_ORIGIN || '*');
  res.setHeader('Access-Control-Allow-Methods', 'GET, OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type');
}

function one(v) {
  return Array.isArray(v) ? v[0] : v;
}

/** Daftar data_id yang boleh diambil (kosong = semua). Dibatasi supaya kuota tidak dipakai orang lain. */
function allowedDataIds() {
  return (process.env.ALLOWED_DATA_IDS || '')
    .split(',')
    .map((s) => s.trim().toLowerCase())
    .filter(Boolean);
}

function assertDataIdAllowed(dataId) {
  if (!dataId || !DATA_ID_RE.test(dataId)) {
    throw new HttpError(400, 'data_id tidak valid');
  }
  const list = allowedDataIds();
  if (list.length > 0 && !list.includes(dataId.toLowerCase())) {
    throw new HttpError(403, 'Tempat ini tidak diizinkan di server');
  }
}

async function callSerp(params, fetchImpl = fetch) {
  const key = process.env.SERPAPI_KEY;
  if (!key) throw new HttpError(503, 'SERPAPI_KEY belum diatur di server');

  const url = new URL(SERP_URL);
  for (const [k, v] of Object.entries({ ...params, api_key: key })) {
    if (v !== undefined && v !== null && v !== '') url.searchParams.set(k, String(v));
  }

  let resp;
  try {
    resp = await fetchImpl(url);
  } catch (e) {
    throw new HttpError(502, 'Tidak bisa menghubungi SerpApi');
  }
  let body = null;
  try {
    body = await resp.json();
  } catch (_) {
    /* body bukan JSON */
  }
  if (body && typeof body.error === 'string') {
    // SerpApi memakai pesan ini untuk hasil kosong; itu bukan kegagalan.
    if (/hasn't returned any results/i.test(body.error)) return {};
    throw new HttpError(502, `SerpApi: ${body.error}`);
  }
  if (!resp.ok || !body) throw new HttpError(502, `SerpApi membalas ${resp.status}`);
  return body;
}

function mapPlace(p) {
  return {
    name: p.title || '',
    address: p.address || '',
    rating: typeof p.rating === 'number' ? p.rating : null,
    reviewCount: typeof p.reviews === 'number' ? p.reviews : null,
    dataId: p.data_id || '',
  };
}

/** Cari tempat di Google Maps. */
async function searchPlaces(q, fetchImpl) {
  const query = String(q || '').trim();
  if (query.length < 2 || query.length > 120) throw new HttpError(400, 'Kata kunci 2–120 karakter');
  const body = await callSerp(
    { engine: 'google_maps', type: 'search', q: query, hl: 'id', gl: 'id' },
    fetchImpl,
  );
  const raw = Array.isArray(body.local_results)
    ? body.local_results
    : body.place_results
      ? [body.place_results]
      : [];
  return raw
    .map(mapPlace)
    .filter((p) => p.dataId && DATA_ID_RE.test(p.dataId))
    .filter((p) => {
      const list = allowedDataIds();
      return list.length === 0 || list.includes(p.dataId.toLowerCase());
    })
    .slice(0, 8);
}

function mapReview(r) {
  const text = String(r.snippet || (r.extracted_snippet && r.extracted_snippet.original) || '').trim();
  return {
    id: r.review_id || '',
    text,
    rating: typeof r.rating === 'number' ? r.rating : null,
    date: r.iso_date || null,
    author: (r.user && r.user.name) || '',
  };
}

/**
 * Ambil ulasan terbaru; ulasan tanpa teks dibuang (tidak bisa dianalisis).
 * `days` = hanya ulasan dalam N hari terakhir; paging berhenti begitu halaman
 * sudah memuat ulasan yang lebih lama dari batas itu (hemat kuota).
 * Tanpa `days`, diambil sampai batas pengaman MAX_PAGES.
 */
async function getReviews(dataId, { pages, days, pageToken } = {}, fetchImpl) {
  assertDataIdAllowed(dataId);
  if (pageToken !== undefined && (typeof pageToken !== 'string' || pageToken.length < 1 || pageToken.length > 4000)) {
    throw new HttpError(400, 'page_token tidak valid');
  }
  const n = Math.min(Math.max(parseInt(pages, 10) || MAX_PAGES, 1), MAX_PAGES);
  const d = parseInt(days, 10);
  const cutoff = d > 0 ? Date.now() - Math.min(d, 3650) * 86400000 : null;

  const reviews = [];
  let place = null;
  let token = pageToken || null;
  let pagesFetched = 0;
  let reachedCutoff = false;
  for (let i = 0; i < n; i++) {
    const body = await callSerp(
      {
        engine: 'google_maps_reviews',
        data_id: dataId,
        hl: 'id',
        sort_by: 'newestFirst',
        next_page_token: token || undefined,
        num: token ? 20 : undefined,
      },
      fetchImpl,
    );
    if (!place && body.place_info) {
      place = {
        name: body.place_info.title || '',
        rating: typeof body.place_info.rating === 'number' ? body.place_info.rating : null,
        reviewCount: typeof body.place_info.reviews === 'number' ? body.place_info.reviews : null,
      };
    }
    pagesFetched++;
    for (const r of body.reviews || []) {
      const m = mapReview(r);
      const t = m.date ? Date.parse(m.date) : NaN;
      if (cutoff !== null && !Number.isNaN(t) && t < cutoff) {
        reachedCutoff = true; // urut terbaru dulu: sisanya pasti lebih lama
        continue;
      }
      reviews.push(m);
    }
    token = (body.serpapi_pagination && body.serpapi_pagination.next_page_token) || null;
    if (!token || reachedCutoff) {
      token = null; // habis, atau sudah melewati batas tanggal
      break;
    }
  }
  return {
    place,
    pagesFetched,
    // Ada nilai = masih ada halaman; aplikasi memanggil lagi dengan page_token ini.
    nextPageToken: token,
    reviews: reviews.filter((r) => r.id && r.text),
  };
}

/** Bungkus handler: CORS, OPTIONS, hanya GET, cache CDN, dan pemetaan galat. */
function wrap(fn) {
  return async (req, res) => {
    setCors(res);
    if (req.method === 'OPTIONS') return res.status(204).end();
    if (req.method !== 'GET') return res.status(405).json({ error: 'Gunakan GET' });
    try {
      const data = await fn(req.query || {});
      // Hasil sama dalam 1 jam dilayani CDN: tidak memakai kuota SerpApi lagi.
      res.setHeader('Cache-Control', 'public, s-maxage=3600, stale-while-revalidate=86400');
      return res.status(200).json(data);
    } catch (e) {
      const status = e instanceof HttpError ? e.status : 500;
      res.setHeader('Cache-Control', 'no-store');
      return res.status(status).json({ error: e instanceof HttpError ? e.message : 'Galat server' });
    }
  };
}

module.exports = { HttpError, one, searchPlaces, getReviews, wrap, DATA_ID_RE };
