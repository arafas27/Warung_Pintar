const { getHolidays } = require('../lib/holidays');
const { wrap, one } = require('../lib/serp');

// GET /api/holidays?year=2026 -> { year, holidays: [{ date: 'YYYY-MM-DD', name }] }
// Tanggal merah nasional Indonesia. Tahun yang belum terbit di sumber -> daftar kosong.
module.exports = wrap(async (query) => getHolidays(one(query.year)));
