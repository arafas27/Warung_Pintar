const test = require('node:test');
const assert = require('node:assert/strict');
const { getHolidays, normalizeDate } = require('../lib/holidays');

const fake = (body, ok = true) => async () => ({ ok, json: async () => body });

test('normalizeDate memperbaiki tanggal tanpa nol dan menolak yang ngawur', () => {
  assert.equal(normalizeDate('2026-06-1'), '2026-06-01');
  assert.equal(normalizeDate('2026-5-14'), '2026-05-14');
  assert.equal(normalizeDate('2026-02-30'), null);
  assert.equal(normalizeDate('besok'), null);
});

test('hanya libur nasional, terurut, tanggal dinormalkan, nama kembar digabung', async () => {
  const out = await getHolidays(2026, fake([
    { holiday_date: '2026-12-25', holiday_name: 'Hari Raya Natal', is_national_holiday: true },
    { holiday_date: '2026-06-1', holiday_name: 'Hari Lahirnya Pancasila', is_national_holiday: true },
    { holiday_date: '2026-10-31', holiday_name: 'Hari Saraswati', is_national_holiday: false },
    { holiday_date: '2026-06-01', holiday_name: 'Libur Tambahan', is_national_holiday: true },
    { holiday_date: '2025-01-01', holiday_name: 'Tahun lain', is_national_holiday: true },
    { holiday_date: 'rusak', holiday_name: 'x', is_national_holiday: true },
  ]), {});
  assert.deepEqual(out.holidays, [
    { date: '2026-06-01', name: 'Hari Lahirnya Pancasila / Libur Tambahan' },
    { date: '2026-12-25', name: 'Hari Raya Natal' },
  ]);
});

test('tahun belum terbit -> daftar kosong, tahun tak valid -> 400, sumber gagal -> 502', async () => {
  assert.deepEqual((await getHolidays(2027, fake([]), {})).holidays, []);
  await assert.rejects(getHolidays('abc', fake([]), {}), (e) => e.status === 400);
  await assert.rejects(getHolidays(2026, fake([], false), {}), (e) => e.status === 502);
  await assert.rejects(getHolidays(2026, fake({ bukan: 'array' }), {}), (e) => e.status === 502);
});

// ---- Google Calendar sebagai sumber utama
const gItems = {
  items: [
    { summary: 'Tahun Baru Masehi', start: { date: '2026-01-01' }, end: { date: '2026-01-02' } },
    { summary: 'Hari Raya Idul Fitri', start: { date: '2026-03-20' }, end: { date: '2026-03-22' } }, // 2 hari
    { summary: 'Hari Kartini', description: 'Observance', start: { date: '2026-04-21' }, end: { date: '2026-04-22' } },
    { summary: '1 Ramadan (belum pasti)', start: { date: '2026-02-19' }, end: { date: '2026-02-20' } },
    { summary: 'Hari Kedua Muharram', start: { date: '2026-06-16' }, end: { date: '2026-06-17' } },
    { summary: 'Malam Tahun Baru', start: { date: '2026-12-31' }, end: { date: '2027-01-01' } },
    { summary: 'Joint Holiday for Good Friday', start: { date: '2026-04-02' }, end: { date: '2026-04-03' } },
    { summary: 'Libur akhir tahun lalu', start: { date: '2025-12-31' }, end: { date: '2026-01-01' } },
  ],
};

function router(handlers) {
  const calls = [];
  const f = async (url) => {
    calls.push(String(url));
    for (const [needle, h] of Object.entries(handlers)) if (String(url).includes(needle)) return h();
    throw new Error('tak terduga');
  };
  f.calls = calls;
  return f;
}

test('Google dipakai bila ada kunci: acara 2 hari diperluas, peringatan dan tahun lain dibuang', async () => {
  const f = router({ 'googleapis.com': async () => ({ ok: true, json: async () => gItems }) });
  const out = await getHolidays(2026, f, { GOOGLE_CALENDAR_KEY: 'RAHASIA' });
  assert.equal(out.source, 'google');
  assert.deepEqual(out.holidays, [
    { date: '2026-01-01', name: 'Tahun Baru Masehi' },
    { date: '2026-03-20', name: 'Hari Raya Idul Fitri' },
    { date: '2026-03-21', name: 'Hari Raya Idul Fitri' },
  ]);
  assert.equal(f.calls.length, 1); // cadangan tidak dipanggil
});

test('Google gagal -> memakai cadangan, dan kunci tidak bocor ke hasil', async () => {
  const f = router({
    'googleapis.com': async () => ({ ok: false, status: 403, json: async () => ({}) }),
    'api-harilibur': async () => ({ ok: true, json: async () => [
      { holiday_date: '2026-12-25', holiday_name: 'Hari Raya Natal', is_national_holiday: true },
    ] }),
  });
  const out = await getHolidays(2026, f, { GOOGLE_CALENDAR_KEY: 'RAHASIA' });
  assert.equal(out.source, 'harilibur');
  assert.equal(out.holidays.length, 1);
  assert.ok(!JSON.stringify(out).includes('RAHASIA'));
});

test('Google kosong (tahun belum terbit) -> cadangan; tanpa kunci -> langsung cadangan', async () => {
  const hl = async () => ({ ok: true, json: async () => [] });
  const f = router({ 'googleapis.com': async () => ({ ok: true, json: async () => ({ items: [] }) }), 'api-harilibur': hl });
  assert.equal((await getHolidays(2027, f, { GOOGLE_CALENDAR_KEY: 'k' })).source, 'harilibur');
  const f2 = router({ 'api-harilibur': hl });
  await getHolidays(2027, f2, {});
  assert.equal(f2.calls.length, 1);
  assert.ok(!f2.calls[0].includes('googleapis'));
});
