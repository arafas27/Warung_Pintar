import 'package:flutter/services.dart';

/// Memformat angka saat diketik: 12000 → 12.000.
class ThousandsFormatter extends TextInputFormatter {
  const ThousandsFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final String digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return const TextEditingValue();
    final String trimmed = digits.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    final String formatted = formatThousands(int.parse(trimmed));
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

/// 12000 → "12.000"
String formatThousands(int value) {
  final String s = value.toString();
  final StringBuffer buf = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return buf.toString();
}

/// "12.000" → 12000 (0 jika kosong).
int parseThousands(String text) =>
    int.tryParse(text.replaceAll('.', '').trim()) ?? 0;
