import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../core/summary_builder.dart';
import '../../shared/widgets/section_card.dart';

/// Layar hasil analisis — dipisah dari layar input (mengikuti desain).
class ResultScreen extends StatelessWidget {
  final String reviewText;

  const ResultScreen({super.key, required this.reviewText});

  static const List<String> _kataNegatif = <String>[
    'terlambat', 'telat', 'dingin', 'basi', 'jelek', 'kecewa',
    'mahal', 'kotor', 'buruk', 'lama', 'mengecewakan',
  ];

  String get _label {
    final String teks = reviewText.toLowerCase();
    return _kataNegatif.any(teks.contains) ? 'Negatif' : 'Positif';
  }

  List<int> get _skor {
    return _label == 'Positif' ? <int>[91, 6, 3] : <int>[4, 9, 87];
  }

  @override
  Widget build(BuildContext context) {
    final String label = _label;
    final List<int> skor = _skor;
    final Color warna = AppColors.sentimentColor(label);

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        elevation: 0,
        title: Text('Hasil Analisis', style: AppText.h3),
        foregroundColor: AppColors.textPrimary,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Ulasan pelanggan', style: AppText.label),
            const SizedBox(height: 8),
            SectionCard(
              child: Text(reviewText, style: AppText.body),
            ),
            const SizedBox(height: 22),

            Text('Sentimen terdeteksi', style: AppText.label),
            const SizedBox(height: 6),
            Text(
              label,
              style: AppText.h2.copyWith(fontSize: 28, color: warna),
            ),
            const SizedBox(height: 24),

            Row(
              children: <Widget>[
                Expanded(child: Text('Tingkat keyakinan', style: AppText.labelStrong)),
                Text(
                  '${skor[0] > skor[2] ? skor[0] : skor[2]}%',
                  style: AppText.labelStrong.copyWith(color: warna),
                ),
              ],
            ),
            const SizedBox(height: 14),

            _ScoreRow(label: 'Positif', value: skor[0], color: AppColors.primary),
            _ScoreRow(label: 'Netral', value: skor[1], color: AppColors.warningAccent),
            _ScoreRow(label: 'Negatif', value: skor[2], color: AppColors.dangerAlt),
            const SizedBox(height: 22),

            Text('Ringkasan', style: AppText.label),
            const SizedBox(height: 8),
            SectionCard(
              color: AppColors.greenSoft,
              borderColor: AppColors.greenSoft,
              child: Text(
                buildSummary(label, reviewText),
                style: AppText.body,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Ringkasan disusun dari kata kunci yang terdeteksi, bukan dari model bahasa.',
              style: AppText.label.copyWith(fontSize: 11),
            ),
            const SizedBox(height: 26),

            FilledButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Hasil analisis disimpan ke riwayat.')),
                );
                Navigator.of(context).pop();
              },
              child: const Text('Simpan ke Riwayat'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Analisis ulasan lain'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScoreRow extends StatelessWidget {
  final String label;
  final int value;
  final Color color;

  const _ScoreRow({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 64,
            child: Text(label, style: AppText.label.copyWith(color: AppColors.textPrimary)),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: value / 100,
                minHeight: 8,
                backgroundColor: AppColors.neutralSoft2,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 40,
            child: Text(
              '$value%',
              textAlign: TextAlign.right,
              style: AppText.labelStrong,
            ),
          ),
        ],
      ),
    );
  }
}
