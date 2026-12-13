const { HttpError } = require('./serp');

const UPSTREAM = 'https://api-harilibur.vercel.app/api';

function pad(n) {
  return String(n).padStart(2, '0');
}

// Sumber kadang menulis "2026-06-1"; ubah ke YYYY-MM-DD yang valid.
function normalizeDate(s) {
  const m = /^(\d{4})-(\d{1,2})-(\d{1,2})$/.exec(String(s || '').trim());
  if (!m) return null;
  const [y, mo, d] = [Number(m[1]), Number(m[2]), Number(m[3])];
  const dt = new Date(Date.UTC(y, mo - 1, d));
  if (dt.getUTCFullYear() !== y || dt.getUTCMonth() !== mo - 1 || dt.getUTCDate() !== d) return null;
  return `${y}-${pad(mo)}-${pad(d)}`;
}

// Entri di kalender Google yang bukan hari libur (bukan libur kerja/tanggal merah).
const NOT_A_DAY_OFF = /^1 ramadan|^hari kedua |malam tahun baru|^joint holiday/i;

const GOOGLE_CAL_ID = 'id.indonesian#holiday@group.v.calendar.google.com';

function toEntries(map) {
  return [...map.entries()]
    .sort(([a], [b]) => (a < b ? -1 : 1))
    .map(([date, name]) => ({ date, name }));
}

function addName(map, date, name) {
  const prev = map.get(date);
  map.set(date, prev && !prev.includes(name) ? `${prev} / ${name}` : name);
}

// Sumber utama: kalender libur Indonesia milik Google (butuh GOOGLE_CALENDAR_KEY).
// Kunci hanya ada di server dan tidak pernah ikut ke pesan error.
async function fromGoogle(year, fetchImpl, key) {
  const qs = new URLSearchParams({
    key,
    timeMin: `${year}-01-01T00:00:00Z`,
    timeMax: `${year + 1}-01-01T00:00:00Z`,
    singleEvents: 'true',
    orderBy: 'startTime',
    maxResults: '250',
  });
  const url = `https://www.googleapis.com/calendar/v3/calendars/${encodeURIComponent(GOOGLE_CAL_ID)}/events?${qs}`;
  let res;
  try {
    res = await fetchImpl(url, { signal: AbortSignal.timeout(15000) });
  } catch {
    throw new Error('google tidak terhubung');
  }
  if (!res.ok) throw new Error(`google membalas ${res.status}`);
  const body = await res.json();
  if (!body || !Array.isArray(body.items)) throw new Error('jawaban google tidak terbaca');

  const out = new Map();
  for (const ev of body.items) {
    const name = ev && typeof ev.summary === 'string' ? ev.summary.trim() : '';
    const start = ev && ev.start && ev.start.date; // acara seharian: end tidak ikut dihitung
    const end = ev && ev.end && ev.end.date;
    if (!name || !start) continue;
    // Hanya hari libur; peringatan biasa (bukan tanggal merah) dilewati.
    if (/observance|peringatan/i.test(String(ev.description || ''))) continue;
    if (NOT_A_DAY_OFF.test(name)) continue;
    // Acara seharian: tanggal akhir bersifat eksklusif.
    const first = Date.parse(`${start}T00:00:00Z`);
    const lastExclusive = end ? Date.parse(`${end}T00:00:00Z`) : first + 86400000;
    for (let t = first; t < lastExclusive; t += 86400000) {
      const date = new Date(t).toISOString().slice(0, 10);
      if (date.startsWith(`${year}-`)) addName(out, date, name);
    }
  }
  return out;
}

// Cadangan: api-harilibur (komunitas).
async function fromHariLibur(year, fetchImpl) {
  let res;
  try {
    res = await fetchImpl(`${UPSTREAM}?year=${year}`, { signal: AbortSignal.timeout(15000) });
  } catch {
    throw new HttpError(502, 'Sumber kalender tidak dapat dihubungi.');
  }
  if (!res.ok) throw new HttpError(502, 'Sumber kalender sedang bermasalah.');
  let list;
  try {
    list = await res.json();
  } catch {
    throw new HttpError(502, 'Jawaban sumber kalender tidak terbaca.');
  }
  if (!Array.isArray(list)) throw new HttpError(502, 'Jawaban sumber kalender tidak terbaca.');

  const out = new Map();
  for (const h of list) {
    const date = normalizeDate(h && h.holiday_date);
    const name = h && typeof h.holiday_name === 'string' ? h.holiday_name.trim() : '';
    if (!date || !name || !date.startsWith(`${year}-`)) continue;
    if (h.is_national_holiday !== true) continue; // hanya tanggal merah nasional
    addName(out, date, name);
  }
  return out;
}

async function getHolidays(yearRaw, fetchImpl = fetch, env = process.env) {
  const year = Number(yearRaw);
  if (!Number.isInteger(year) || year < 2020 || year > 2100) {
    throw new HttpError(400, 'year tidak valid');
  }
  const key = env.GOOGLE_CALENDAR_KEY;
  if (key) {
    try {
      const g = await fromGoogle(year, fetchImpl, key);
      if (g.size > 0) return { year, source: 'google', holidays: toEntries(g) };
    } catch (e) {
      console.warn('holidays: Google gagal, memakai cadangan:', e.message);
    }
  }
  const h = await fromHariLibur(year, fetchImpl);
  return { year, source: 'harilibur', holidays: toEntries(h) };
}

module.exports = { getHolidays, normalizeDate };
