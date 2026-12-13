'use strict';
const { one, getReviews, wrap } = require('../lib/serp');

// GET /api/reviews?data_id=0x..:0x..&days=90&page_token=...
//   -> { place, pagesFetched, nextPageToken, reviews: [{ id, text, rating, date, author }] }
// Satu permintaan mengambil maks. 8 halaman. Bila nextPageToken tidak null,
// panggil lagi dengan page_token itu sampai null (= semua ulasan terambil).
module.exports = wrap(async (query) =>
  getReviews(one(query.data_id), {
    pages: one(query.pages),
    days: one(query.days),
    pageToken: one(query.page_token),
  }),
);
