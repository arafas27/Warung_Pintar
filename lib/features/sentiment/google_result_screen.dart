import 'package:flutter/material.dart';

import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../core/review_summary.dart';
import '../../data/review_models.dart';
import '../../data/review_store.dart';
import '../../shared/widgets/glow_background.dart';
import '../../shared/widgets/proportion_bar.dart';
import '../../shared/widgets/ring_gauge.dart';
import '../../shared/widgets/section_card.dart';
import '../../shared/widgets/sentiment_pill.dart';

/// Hasil analisis semua ulasan Google yang diambil. Begitu layar terbuka,
/// pengguna ditanya apakah hasilnya disimpan ke Riwayat; tombol di bawah tetap
/// tersedia bila memilih "Tidak" lalu berubah pikiran.
class GoogleResultScreen extends StatefulWidget {
  final List<GoogleReview> reviews;
  final String placeName;

  const GoogleResultScreen({
    super.key,
    required this.reviews,
    this.placeName = '',
  });

  @override
  State<GoogleResultScreen> createState() => _GoogleResultScreenState();
}

class _GoogleResultScreenState extends State<GoogleResultScreen> {
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    if (widget.reviews.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _tanyaSimpan());
    }
  }

  int _count(String label) =>
      widget.reviews.where((GoogleReview r) => r.label == label).length;

  Future<void> _tanyaSimpan() async {
    if (!mounted) return;
    final int n = widget.reviews.length;
    final bool? ya = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceStrong,
        title: const Text('Simpan hasil ke Riwayat?'),
        content: Text(
          '$n ulasan${widget.placeName.isEmpty ? '' : ' dari ${widget.placeName}'} sudah dianalisis. '
          'Jika disimpan, hasilnya tampil di Riwayat dan ringkasan Beranda.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Tidak'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Simpan',
              style: TextStyle(
                color: AppColors.mint,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    if (ya == true) await _simpan();
  }

  Future<void> _simpan() async {
    final int added = await ReviewStore.instance.saveToHistory(widget.reviews);
    if (!mounted) return;
    setState(() => _saved = true);
    final int total = widget.reviews.length;
    final String msg = added == total
        ? '$total ulasan disimpan ke Riwayat.'
        : '$added ulasan baru disimpan (${total - added} sudah ada).';
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(msg),
          action: SnackBarAction(
            label: 'Lihat Riwayat',
            onPressed: () {
              Navigator.of(context).popUntil((Route<dynamic> r) => r.isFirst);
              AppTab.goHistory(AppTab.historySentiment);
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final List<GoogleReview> rs = widget.reviews;
    final int total = rs.length;
    final int pos = _count('Positif');
    final int net = _count('Netral');
    final int neg = _count('Negatif');
    int pct(int n) => total == 0 ? 0 : (n * 100 / total).round();

    return GlowBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          title: Text('Hasil Google Review', style: AppText.h3),
          foregroundColor: AppColors.textPrimary,
        ),
        body: Column(
          children: <Widget>[
            Expanded(
              child: CustomScrollView(
                slivers: <Widget>[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                      child: _Header(
                        placeName: widget.placeName,
                        total: total,
                        pos: pos,
                        net: net,
                        neg: neg,
                        posPct: pct(pos),
                        summary: ReviewSummary.build(rs),
                      ),
                    ),
                  ),
                  // Daftar lazy: tetap ringan walau ulasannya ratusan.
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                    sliver: SliverList.builder(
                      itemCount: total,
                      itemBuilder: (BuildContext context, int i) {
                        final GoogleReview r = rs[i];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: SectionCard(
                            radius: 18,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            child: Row(
                              children: <Widget>[
                                SentimentPill(label: r.label, compact: true),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    '"${r.text}"',
                                    style: AppText.bodySecondary.copyWith(
                                      color: AppColors.textSoft,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
                child: FilledButton(
                  onPressed: _saved || total == 0 ? null : _simpan,
                  child: Text(
                    _saved ? 'Tersimpan di Riwayat' : 'Simpan Semua ke Riwayat',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String placeName;
  final int total;
  final int pos;
  final int net;
  final int neg;
  final int posPct;
  final String summary;

  const _Header({
    required this.placeName,
    required this.total,
    required this.pos,
    required this.net,
    required this.neg,
    required this.posPct,
    required this.summary,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Center(
          child: RingGauge(
            value: posPct / 100,
            size: 190,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[AppColors.mint, AppColors.violet],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text('Skor Positif', style: AppText.caption),
                const SizedBox(height: 2),
                Text(
                  '$posPct%',
                  style: const TextStyle(
                    fontSize: 42,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    letterSpacing: -1,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (placeName.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          Center(child: Text(placeName, style: AppText.caption)),
        ],
        const SizedBox(height: 18),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Distribusi $total Ulasan', style: AppText.cardTitle),
              const SizedBox(height: 12),
              ProportionBar(values: <int>[pos, net, neg]),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  _Legend(
                    color: AppColors.mint,
                    text: 'Positif $pos ($posPct%)',
                  ),
                  _Legend(color: AppColors.amber, text: 'Netral $net'),
                  _Legend(color: AppColors.coral, text: 'Negatif $neg'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          color: AppColors.violetBg,
          borderColor: AppColors.violet.withAlpha(0x40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Ringkasan Otomatis',
                style: AppText.labelStrong.copyWith(color: AppColors.violet),
              ),
              const SizedBox(height: 6),
              Text(summary, style: AppText.body),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text('Hasil Klasifikasi Model SmSA', style: AppText.label),
        const SizedBox(height: 8),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String text;
  const _Legend({required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SentimentDot(color: color, size: 7),
        const SizedBox(width: 5),
        Text(
          text,
          style: AppText.caption.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
