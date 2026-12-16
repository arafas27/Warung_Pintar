/// Format angka & tanggal tanpa dependency tambahan.
/// (intl belum dipasang; nanti bisa diganti ke `intl` kalau perlu.)
library;

const List<String> _bulan = <String>[
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

const List<String> _bulanPendek = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

const List<String> _hariPendek = <String>[
  'Sen',
  'Sel',
  'Rab',
  'Kam',
  'Jum',
  'Sab',
  'Min',
];

/// 4280000 -> "Rp 4.280.000"
String formatRupiah(num value) {
  final bool negatif = value < 0;
  final String digits = value.abs().round().toString();
  final StringBuffer buf = StringBuffer();

  for (int i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buf.write('.');
    buf.write(digits[i]);
  }

  return '${negatif ? '-' : ''}Rp $buf';
}

/// 9100000 -> "Rp 9,1 jt"
String formatRupiahRingkas(num value) {
  if (value >= 1000000) {
    final double jt = value / 1000000;
    return 'Rp ${jt.toStringAsFixed(1).replaceAll('.', ',')} jt';
  }
  if (value >= 1000) {
    return 'Rp ${(value / 1000).round()} rb';
  }
  return formatRupiah(value);
}

/// 20 Oktober 2026
String formatTanggalPanjang(DateTime d) =>
    '${d.day} ${_bulan[d.month - 1]} ${d.year}';

/// 20 Okt
String formatTanggalPendek(DateTime d) =>
    '${d.day} ${_bulanPendek[d.month - 1]}';

/// Sen, Sel, Rab, ...
String namaHariPendek(DateTime d) => _hariPendek[d.weekday - 1];

/// 77 / 280
String formatCounter(int panjang, int maks) => '$panjang / $maks';

/// Sapaan mengikuti jam HP.
String sapaan(DateTime t) {
  if (t.hour >= 4 && t.hour < 11) return 'Selamat pagi';
  if (t.hour >= 11 && t.hour < 15) return 'Selamat siang';
  if (t.hour >= 15 && t.hour < 18) return 'Selamat sore';
  return 'Selamat malam';
}
