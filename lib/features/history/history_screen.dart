import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../data/static_data.dart';
import '../../shared/widgets/app_bottom_nav.dart';
import '../../shared/widgets/category_icons.dart';
import '../../shared/widgets/proportion_bar.dart';
import '../../shared/widgets/section_card.dart';
import '../../shared/widgets/sentiment_pill.dart';
import '../../shared/widgets/trend_line_chart.dart';

const EdgeInsets _tabPadding = EdgeInsets.fromLTRB(20, 16, 20, kNavClearance);

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Text('Riwayat', style: AppText.h1),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              height: 46,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.border),
              ),
              child: TabBar(
                controller: _tabController,
                labelColor: AppColors.bg,
                unselectedLabelColor: AppColors.textSecondary,
                labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                unselectedLabelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                indicator: BoxDecoration(
                  color: AppColors.textPrimary,
                  borderRadius: BorderRadius.circular(999),
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                overlayColor: WidgetStateProperty.all(Colors.transparent),
                tabs: const <Widget>[
                  Tab(text: 'Penjualan'),
                  Tab(text: 'Prediksi'),
                  Tab(text: 'Sentimen'),
                ],
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: const <Widget>[
                _SalesTab(),
                _PredictionTab(),
                _SentimentTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- Tab 1

class _SalesTab extends StatelessWidget {
  const _SalesTab();

  @override
  Widget build(BuildContext context) {
    const List<int> data = StaticData.trend14;
    final int total = data.fold<int>(0, (int a, int b) => a + b);
    final int terbaik = data.reduce((int a, int b) => a > b ? a : b);
    final int rata = (total / data.length).round();

    return SingleChildScrollView(
      padding: _tabPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(child: Text('Tren $kTrendDays hari terakhir', style: AppText.cardTitle)),
                    Text(formatRupiahRingkas(total), style: AppText.amountMid),
                  ],
                ),
                const SizedBox(height: 14),
                TrendLineChart(
                  values: data,
                  peakLabel: '${(terbaik / 1000).round()}rb',
                  height: 120,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(child: _StatTile(label: 'Rata-rata / hari', value: formatRupiahRingkas(rata))),
              const SizedBox(width: 10),
              Expanded(
                child: _StatTile(
                  label: 'Hari terbaik',
                  value: formatRupiahRingkas(terbaik),
                  accent: AppColors.mintLight,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Text('Catatan terbaru', style: AppText.cardTitle),
          const SizedBox(height: 10),
          for (final SalesEntry entry in StaticData.recentSales)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SectionCard(
                radius: 18,
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppColors.mintBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(categoryIcon(entry.category), size: 20, color: AppColors.mintLight),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(entry.category, style: AppText.listTitle),
                          const SizedBox(height: 2),
                          Text(
                            '${formatTanggalPendek(entry.date)} · ${entry.qty} item',
                            style: AppText.caption,
                          ),
                        ],
                      ),
                    ),
                    Text(formatRupiah(entry.total), style: AppText.listTitle),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final Color accent;

  const _StatTile({required this.label, required this.value, this.accent = AppColors.textPrimary});

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      radius: 18,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(label, style: AppText.caption),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: accent)),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- Tab 2

class _PredictionTab extends StatelessWidget {
  const _PredictionTab();

  @override
  Widget build(BuildContext context) {
    final List<PredictionEntry> list = StaticData.predictions;
    final double rataSelisih = list.isEmpty
        ? 0
        : list
                .map((PredictionEntry p) => ((p.actual - p.predicted) / p.predicted).abs() * 100)
                .reduce((double a, double b) => a + b) /
            list.length;
    final String akurasi = (100 - rataSelisih).toStringAsFixed(1).replaceAll('.', ',');

    return SingleChildScrollView(
      padding: _tabPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.violet.withAlpha(0x50)),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[AppColors.violet.withAlpha(0x33), AppColors.mint.withAlpha(0x1A)],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Akurasi rata-rata model', style: AppText.label.copyWith(color: AppColors.textSoft)),
                const SizedBox(height: 4),
                Text(
                  '$akurasi%',
                  style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 2),
                Text('Prediksi vs penjualan aktual', style: AppText.caption),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text('Untuk menilai seberapa dekat tebakan model.', style: AppText.bodySecondary),
          const SizedBox(height: 10),
          for (final PredictionEntry p in list)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SectionCard(
                radius: 18,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(child: Text(formatTanggalPendek(p.date), style: AppText.listTitle)),
                        _DeltaBadge(predicted: p.predicted, actual: p.actual),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _CompareBar(label: 'Prediksi', value: p.predicted, max: _maxOf(p), color: AppColors.violet),
                    const SizedBox(height: 6),
                    _CompareBar(label: 'Aktual', value: p.actual, max: _maxOf(p), color: AppColors.mint),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  static int _maxOf(PredictionEntry p) => p.predicted > p.actual ? p.predicted : p.actual;
}

class _CompareBar extends StatelessWidget {
  final String label;
  final int value;
  final int max;
  final Color color;

  const _CompareBar({required this.label, required this.value, required this.max, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        SizedBox(width: 56, child: Text(label, style: AppText.caption)),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: max == 0 ? 0 : value / max,
              minHeight: 6,
              backgroundColor: AppColors.surfaceRaised,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 82,
          child: Text(formatRupiah(value), textAlign: TextAlign.right, style: AppText.labelStrong),
        ),
      ],
    );
  }
}

class _DeltaBadge extends StatelessWidget {
  final int predicted;
  final int actual;

  const _DeltaBadge({required this.predicted, required this.actual});

  @override
  Widget build(BuildContext context) {
    if (predicted == 0) return const SizedBox.shrink();

    final double pct = ((actual - predicted) / predicted) * 100;
    final bool dekat = pct.abs() <= 10;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: dekat ? AppColors.mintBg : AppColors.amberBg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '${pct >= 0 ? '+' : ''}${pct.toStringAsFixed(1).replaceAll('.', ',')}%',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: dekat ? AppColors.mintLight : AppColors.amber,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- Tab 3

class _SentimentTab extends StatelessWidget {
  const _SentimentTab();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: _tabPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Row(
            children: <Widget>[
              _Counter(value: StaticData.countPositif, label: 'Positif', color: AppColors.mint),
              SizedBox(width: 8),
              _Counter(value: StaticData.countNetral, label: 'Netral', color: AppColors.amber),
              SizedBox(width: 8),
              _Counter(value: StaticData.countNegatif, label: 'Negatif', color: AppColors.coral),
            ],
          ),
          const SizedBox(height: 14),
          const ProportionBar(
            values: <int>[StaticData.countPositif, StaticData.countNetral, StaticData.countNegatif],
          ),
          const SizedBox(height: 22),
          Text('Analisis terbaru', style: AppText.cardTitle),
          const SizedBox(height: 10),
          for (final ReviewEntry r in StaticData.recentReviews)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SectionCard(
                radius: 18,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        SentimentPill(label: r.label, compact: true),
                        const Spacer(),
                        Text(formatTanggalPendek(r.date), style: AppText.caption),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(r.text, style: AppText.body, maxLines: 2, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Counter extends StatelessWidget {
  final int value;
  final String label;
  final Color color;

  const _Counter({required this.value, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: SectionCard(
        radius: 18,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                SentimentDot(color: color, size: 7),
                const SizedBox(width: 6),
                Text(label, style: AppText.caption),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '$value',
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
            ),
          ],
        ),
      ),
    );
  }
}
