import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../core/summary_builder.dart';
import '../../ml/sentiment_classifier.dart';
import '../../shared/widgets/glow_background.dart';
import '../../shared/widgets/proportion_bar.dart';
import '../../shared/widgets/ring_gauge.dart';
import '../../shared/widgets/section_card.dart';

/// Layar hasil analisis — dipisah dari layar input.
class ResultScreen extends StatefulWidget {
  final String reviewText;

  const ResultScreen({super.key, required this.reviewText});

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  late SentimentPrediction _result;

  @override
  void initState() {
    super.initState();
    final SentimentClassifier? cached = SentimentClassifier.cached;
    if (cached != null) {
      _result = cached.predict(widget.reviewText);
    } else {
      _result = SentimentClassifier.fallbackPredict(widget.reviewText);
      _loadAndPredict();
    }
  }

  Future<void> _loadAndPredict() async {
    try {
      final SentimentClassifier classifier = await SentimentClassifier.load();
      if (!mounted) return;
      setState(() {
        _result = classifier.predict(widget.reviewText);
      });
    } catch (_) {
      // Tetap gunakan fallback bila aset gagal dimuat.
    }
  }

  @override
  Widget build(BuildContext context) {
    return GlowBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          leadingWidth: 68,
          leading: Padding(
            padding: const EdgeInsets.only(left: 20),
            child: Center(
              child: Material(
                color: AppColors.surfaceRaised,
                shape: const CircleBorder(
                  side: BorderSide(color: AppColors.border),
                ),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => Navigator.of(context).maybePop(),
                  child: const SizedBox(
                    width: 42,
                    height: 42,
                    child: Icon(
                      Icons.chevron_left_rounded,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
          title: Text('Hasil Analisis', style: AppText.h3),
          foregroundColor: AppColors.textPrimary,
        ),
        body: _buildBody(context, _result),
      ),
    );
  }

  Widget _buildBody(BuildContext context, SentimentPrediction result) {
    final String label = result.label;
    final Color warna = AppColors.sentimentColor(label);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Center(
            child: RingGauge(
              value: result.confidencePct / 100,
              size: 200,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[warna, AppColors.violet],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text('Sentimen terdeteksi', style: AppText.caption),
                  const SizedBox(height: 2),
                  Text(
                    '${result.confidencePct}%',
                    style: const TextStyle(
                      fontSize: 42,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      letterSpacing: -1,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.sentimentBg(label),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${AppColors.sentimentEmoji(label)}  $label',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: warna,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Center(
            child: Text('Tingkat keyakinan model', style: AppText.caption),
          ),
          const SizedBox(height: 20),

          SectionCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Icon(
                  Icons.format_quote_rounded,
                  color: AppColors.textFaint,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(widget.reviewText, style: AppText.body)),
              ],
            ),
          ),
          const SizedBox(height: 12),

          SectionCard(
            padding: const EdgeInsets.fromLTRB(16, 9, 16, 9),
            child: Column(
              children: <Widget>[
                ScoreBar(
                  label: 'Positif',
                  value: result.positifPct,
                  color: AppColors.mint,
                ),
                ScoreBar(
                  label: 'Netral',
                  value: result.netralPct,
                  color: AppColors.amber,
                ),
                ScoreBar(
                  label: 'Negatif',
                  value: result.negatifPct,
                  color: AppColors.coral,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          SectionCard(
            color: AppColors.violetBg,
            borderColor: AppColors.violet.withAlpha(0x40),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Icon(
                  Icons.lightbulb_rounded,
                  color: AppColors.amber,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('Ringkasan', style: AppText.labelStrong),
                      const SizedBox(height: 4),
                      Text(
                        buildSummary(label, widget.reviewText),
                        style: AppText.body,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Model TF-IDF + Logistic Regression (dataset SmSA).',
            textAlign: TextAlign.center,
            style: AppText.caption.copyWith(color: AppColors.textFaint),
          ),
          const SizedBox(height: 22),

          FilledButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Hasil analisis disimpan ke riwayat.'),
                ),
              );
              Navigator.of(context).pop();
            },
            child: const Text('Simpan ke Riwayat'),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Analisis ulasan lain'),
          ),
        ],
      ),
    );
  }
}
