import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../data/static_data.dart';
import '../../shared/widgets/section_card.dart';
import '../../shared/widgets/sentiment_pill.dart';
import 'result_screen.dart';

class SentimentScreen extends StatefulWidget {
  const SentimentScreen({super.key});

  @override
  State<SentimentScreen> createState() => _SentimentScreenState();
}

class _SentimentScreenState extends State<SentimentScreen> {
  final TextEditingController _ctrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _ctrl.addListener(_refresh);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {});

  void _isiContoh(String teks) {
    _ctrl.text = teks;
    _ctrl.selection = TextSelection.collapsed(offset: teks.length);
  }

  void _analisis() {
    final String teks = _ctrl.text.trim();
    if (teks.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ResultScreen(reviewText: teks)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final int panjang = _ctrl.text.characters.length;
    final bool bisaAnalisis = _ctrl.text.trim().isNotEmpty;

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Analisis Sentimen', style: AppText.h1),
            const SizedBox(height: 6),
            Text(
              'Ketik atau tempel ulasan pelanggan, maksimal $kMaxReviewChars karakter.',
              style: AppText.bodySecondary,
            ),
            const SizedBox(height: 20),

            TextField(
              controller: _ctrl,
              maxLines: 6,
              maxLength: kMaxReviewChars,
              style: AppText.body,
              decoration: const InputDecoration(
                hintText: 'Tulis ulasan pelanggan di sini...',
                counterText: '',
              ),
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: Text(formatCounter(panjang, kMaxReviewChars), style: AppText.label),
            ),
            const SizedBox(height: 12),

            Text('Contoh ulasan', style: AppText.label),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: <Widget>[
                ActionChip(
                  label: const Text('Contoh positif'),
                  onPressed: () => _isiContoh(StaticData.contohPositif),
                  labelStyle: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
                  backgroundColor: AppColors.surface,
                  side: const BorderSide(color: AppColors.neutralSoft),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                ),
                ActionChip(
                  label: const Text('Contoh negatif'),
                  onPressed: () => _isiContoh(StaticData.contohNegatif),
                  labelStyle: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
                  backgroundColor: AppColors.surface,
                  side: const BorderSide(color: AppColors.neutralSoft),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                ),
              ],
            ),
            const SizedBox(height: 20),

            FilledButton(
              onPressed: bisaAnalisis ? _analisis : null,
              child: const Text('Analisis'),
            ),
            const SizedBox(height: 24),

            Text('Analisis terakhir', style: AppText.label),
            const SizedBox(height: 10),
            for (final ReviewEntry r in StaticData.recentReviews.take(2))
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SectionCard(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      SentimentPill(label: r.label, compact: true),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          r.text,
                          style: AppText.body,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
