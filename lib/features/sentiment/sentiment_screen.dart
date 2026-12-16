import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../app/shop_state.dart';
import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../data/static_data.dart';
import '../../shared/widgets/app_bottom_nav.dart';
import '../../shared/widgets/section_card.dart';
import '../../shared/widgets/sentiment_pill.dart';
import 'google_reviews_panel.dart';
import 'result_screen.dart';

class SentimentScreen extends StatefulWidget {
  const SentimentScreen({super.key});

  @override
  State<SentimentScreen> createState() => _SentimentScreenState();
}

class _SentimentScreenState extends State<SentimentScreen> {
  final TextEditingController _ctrl = TextEditingController();
  bool _google = false;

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
        padding: const EdgeInsets.fromLTRB(20, 16, 20, kNavClearance),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Analisis Sentimen', style: AppText.h1),
            const SizedBox(height: 6),
            Text(
              'Tempel ulasan pelanggan, AI menilai nadanya. Maksimal $kMaxReviewChars karakter.',
              style: AppText.bodySecondary,
            ),
            const SizedBox(height: 16),
            _ModeToggle(
              google: _google,
              onChanged: (bool v) => setState(() => _google = v),
            ),
            const SizedBox(height: 18),

            if (_google)
              const GoogleReviewsPanel()
            else
              ..._manualChildren(panjang, bisaAnalisis),
          ],
        ),
      ),
    );
  }

  List<Widget> _manualChildren(int panjang, bool bisaAnalisis) {
    return <Widget>[
      Stack(
        children: <Widget>[
          TextField(
            controller: _ctrl,
            minLines: 6,
            maxLines: 8,
            maxLength: kMaxReviewChars,
            style: AppText.body.copyWith(
              color: AppColors.textPrimary,
              fontSize: 15,
            ),
            decoration: const InputDecoration(
              hintText: 'Tulis ulasan pelanggan di sini...',
              counterText: '',
              contentPadding: EdgeInsets.fromLTRB(18, 18, 18, 36),
            ),
          ),
          Positioned(
            right: 16,
            bottom: 12,
            child: Text(
              formatCounter(panjang, kMaxReviewChars),
              style: AppText.caption,
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),

      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: <Widget>[
          _ExampleChip(
            icon: Icons.sentiment_satisfied_alt_rounded,
            color: AppColors.mint,
            label: 'Contoh positif',
            onTap: () => _isiContoh(StaticData.contohPositif),
          ),
          _ExampleChip(
            icon: Icons.sentiment_dissatisfied_rounded,
            color: AppColors.coral,
            label: 'Contoh negatif',
            onTap: () => _isiContoh(StaticData.contohNegatif),
          ),
        ],
      ),
      const SizedBox(height: 20),

      FilledButton(
        onPressed: bisaAnalisis ? _analisis : null,
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(Icons.auto_awesome_rounded, size: 19),
            SizedBox(width: 8),
            Text('Analisis'),
          ],
        ),
      ),
      const SizedBox(height: 22),

      // Contoh hanya untuk yang memilih "Data contoh" di layar perkenalan.
      ListenableBuilder(
        listenable: ShopState.instance,
        builder: (BuildContext context, Widget? _) =>
            !ShopState.instance.useSampleData
            ? const SizedBox.shrink()
            : SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Analisis terakhir', style: AppText.cardTitle),
                    const SizedBox(height: 6),
                    for (final ReviewEntry r in StaticData.recentReviews.take(
                      3,
                    ))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: <Widget>[
                            SentimentDot(
                              color: AppColors.sentimentColor(r.label),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                r.text,
                                style: AppText.bodySecondary.copyWith(
                                  color: AppColors.textSoft,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              formatTanggalPendek(r.date),
                              style: AppText.caption,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
      ),
    ];
  }
}

class _ModeToggle extends StatelessWidget {
  final bool google;
  final ValueChanged<bool> onChanged;

  const _ModeToggle({required this.google, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    Widget seg(String label, bool selected, VoidCallback onTap) {
      return Expanded(
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: selected ? AppColors.mintBg : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? AppColors.mint : Colors.transparent,
              ),
            ),
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: selected ? AppColors.mint : AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: <Widget>[
          seg('Teks Manual', !google, () => onChanged(false)),
          seg('Google Review', google, () => onChanged(true)),
        ],
      ),
    );
  }
}

class _ExampleChip extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  const _ExampleChip({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceRaised,
      shape: StadiumBorder(side: BorderSide(color: AppColors.border)),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSoft,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
