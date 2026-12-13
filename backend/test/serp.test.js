'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const { searchPlaces, getReviews, HttpError } = require('../lib/serp');

function fakeFetch(bodies) {
  const calls = [];
  const impl = async (url) => {
    calls.push(new URL(url));
    const body = bodies.shift();
    return { ok: true, status: 200, json: async () => body };
  };
  impl.calls = calls;
  return impl;
}

const ID = '0x2e7882:0xabc123';

test.beforeEach(() => {
  process.env.SERPAPI_KEY = 'kunci-uji';
  delete process.env.ALLOWED_DATA_IDS;
});

test('tanpa SERPAPI_KEY -> 503', async () => {
  delete process.env.SERPAPI_KEY;
  await assert.rejects(searchPlaces('warung', fakeFetch([])), (e) => e instanceof HttpError && e.status === 503);
});

test('searchPlaces memetakan hasil dan membuang yang tanpa data_id', async () => {
  const f = fakeFetch([
    { local_results: [{ title: 'Warung A', address: 'Jl. 1', rating: 4.5, reviews: 10, data_id: ID }, { title: 'Tanpa id' }] },
  ]);
  const out = await searchPlaces('warung a', f);
  assert.deepEqual(out, [{ name: 'Warung A', address: 'Jl. 1', rating: 4.5, reviewCount: 10, dataId: ID }]);
  assert.equal(f.calls[0].searchParams.get('engine'), 'google_maps');
  assert.equal(f.calls[0].searchParams.get('api_key'), 'kunci-uji');
});

test('searchPlaces menolak kata kunci terlalu pendek', async () => {
  await assert.rejects(searchPlaces('a', fakeFetch([])), (e) => e.status === 400);
});

test('getReviews membuang ulasan tanpa teks dan membaca place_info', async () => {
  const f = fakeFetch([
    {
      place_info: { title: 'Warung A', rating: 4.4, reviews: 120 },
      reviews: [
        { review_id: 'r1', snippet: 'Enak sekali', rating: 5, iso_date: '2026-11-01T00:00:00Z', user: { name: 'Budi' } },
        { review_id: 'r2', rating: 4 },
      ],
    },
  ]);
  const out = await getReviews(ID, { pages: 1 }, f);
  assert.equal(out.place.name, 'Warung A');
  assert.equal(out.reviews.length, 1);
  assert.equal(out.reviews[0].author, 'Budi');
  assert.equal(f.calls[0].searchParams.get('sort_by'), 'newestFirst');
  assert.equal(f.calls[0].searchParams.get('num'), null);
});

test('getReviews mengikuti next_page_token sesuai jumlah halaman', async () => {
  const f = fakeFetch([
    { reviews: [{ review_id: 'a', snippet: 'satu' }], serpapi_pagination: { next_page_token: 'T1' } },
    { reviews: [{ review_id: 'b', snippet: 'dua' }], serpapi_pagination: { next_page_token: 'T2' } },
  ]);
  const out = await getReviews(ID, { pages: 2 }, f);
  assert.deepEqual(out.reviews.map((r) => r.id), ['a', 'b']);
  assert.equal(f.calls.length, 2);
  assert.equal(f.calls[1].searchParams.get('next_page_token'), 'T1');
});

test('jumlah halaman dibatasi 8', async () => {
  const page = () => ({ reviews: [], serpapi_pagination: { next_page_token: 'T' } });
  const f = fakeFetch(Array.from({ length: 12 }, page));
  const out = await getReviews(ID, { pages: 99 }, f);
  assert.equal(f.calls.length, 8);
  assert.equal(out.pagesFetched, 8);
});

test('masih ada halaman: nextPageToken dikembalikan, dan page_token dipakai untuk melanjutkan', async () => {
  const page = (id, next) => ({ reviews: [{ review_id: id, snippet: id }], serpapi_pagination: next ? { next_page_token: next } : {} });
  const f = fakeFetch(Array.from({ length: 8 }, (_, i) => page(`a${i}`, `T${i}`)));
  const first = await getReviews(ID, {}, f);
  assert.equal(first.pagesFetched, 8);
  assert.equal(first.nextPageToken, 'T7'); // batas 8 halaman tercapai, masih ada lanjutan

  const f2 = fakeFetch([page('b0', 'U0'), page('b1', null)]);
  const second = await getReviews(ID, { pageToken: 'T7' }, f2);
  assert.equal(f2.calls[0].searchParams.get('next_page_token'), 'T7');
  assert.equal(second.nextPageToken, null);
  assert.deepEqual(second.reviews.map((r) => r.id), ['b0', 'b1']);
});

test('page_token yang aneh ditolak', async () => {
  await assert.rejects(getReviews(ID, { pageToken: 'x'.repeat(5000) }, fakeFetch([])), (e) => e.status === 400);
});

test('tanpa pages: diambil sampai halaman habis (maks. 8)', async () => {
  const f = fakeFetch([
    { reviews: [{ review_id: 'a', snippet: 'satu' }], serpapi_pagination: { next_page_token: 'T1' } },
    { reviews: [{ review_id: 'b', snippet: 'dua' }] },
  ]);
  const out = await getReviews(ID, {}, f);
  assert.equal(out.pagesFetched, 2);
  assert.equal(out.reviews.length, 2);
});

test('days: berhenti di halaman yang sudah melewati batas dan membuang yang lama', async () => {
  const hari = (n) => new Date(Date.now() - n * 86400000).toISOString();
  const f = fakeFetch([
    { reviews: [{ review_id: 'a', snippet: 'baru', iso_date: hari(5) }, { review_id: 'b', snippet: 'agak baru', iso_date: hari(40) }], serpapi_pagination: { next_page_token: 'T1' } },
    { reviews: [{ review_id: 'c', snippet: 'baru juga', iso_date: hari(80) }, { review_id: 'd', snippet: 'lama', iso_date: hari(200) }], serpapi_pagination: { next_page_token: 'T2' } },
    { reviews: [{ review_id: 'e', snippet: 'tidak boleh diambil', iso_date: hari(300) }] },
  ]);
  const out = await getReviews(ID, { days: 90 }, f);
  assert.deepEqual(out.reviews.map((r) => r.id), ['a', 'b', 'c']);
  assert.equal(out.pagesFetched, 2); // halaman ke-3 tidak dipanggil
  assert.equal(out.nextPageToken, null); // sudah melewati batas tanggal: selesai
  assert.equal(f.calls.length, 2);
});

test('data_id tidak valid ditolak sebelum memanggil SerpApi', async () => {
  const f = fakeFetch([]);
  await assert.rejects(getReviews('bukan-id', {}, f), (e) => e.status === 400);
  assert.equal(f.calls.length, 0);
});

test('ALLOWED_DATA_IDS membatasi tempat', async () => {
  process.env.ALLOWED_DATA_IDS = '0x1:0x2';
  const f = fakeFetch([]);
  await assert.rejects(getReviews(ID, {}, f), (e) => e.status === 403);
  assert.equal(f.calls.length, 0);
});

test('hasil kosong dari SerpApi bukan galat', async () => {
  const f = fakeFetch([{ error: "Google hasn't returned any results for this query." }]);
  assert.deepEqual(await searchPlaces('tidak ada', f), []);
});

test('galat SerpApi lain -> 502', async () => {
  const f = fakeFetch([{ error: 'Invalid API key.' }]);
  await assert.rejects(searchPlaces('warung', f), (e) => e.status === 502);
});
