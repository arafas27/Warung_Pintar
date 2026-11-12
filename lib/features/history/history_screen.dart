import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../data/static_data.dart';
import '../../shared/widgets/section_card.dart';
import '../../shared/widgets/sentiment_pill.dart';
import '../../shared/widgets/trend_line_chart.dart';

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
          const SizedBox(height: 12),
          TabBar(
            controller: _tabController,
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSecondary,
            labelStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            unselectedLabelStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            indicatorColor: AppColors.primary,
            indicatorSize: TabBarIndicatorSize.label,
            dividerColor: AppColors.neutralSoft,
            tabs: const <Widget>[
              Tab(text: 'Penjualan'),
              Tab(text: 'Prediksi'),
              Tab(text: 'Sentimen'),
            ],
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
    final int total = StaticData.trend14.fold<int>(0, (int a, int b) => a + b);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(child: Text('Tren $kTrendDays hari terakhir', style: AppText.cardTitle)),
              Text(formatRupiahRingkas(total), style: AppText.amountMid),
            ],
          ),
          const SizedBox(height: 16),
          TrendLineChart(values: StaticData.trend14),
          const SizedBox(height: 24),
          Text('Catatan terbaru', style: AppText.label),
          const SizedBox(height: 10),
          for (final SalesEntry entry in StaticData.recentSales)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SectionCard(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(formatTanggalPendek(entry.date), style: AppText.listTitle),
                          const SizedBox(height: 2),
                          Text('${entry.category}, ${entry.qty} item', style: AppText.label),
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

// ---------------------------------------------------------------- Tab 2

class _PredictionTab extends StatelessWidget {
  const _PredictionTab();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Prediksi vs penjualan aktual', style: AppText.cardTitle),
          const SizedBox(height: 4),
          Text('Untuk menilai seberapa dekat tebakan model.', style: AppText.label),
          const SizedBox(height: 16),
          for (final PredictionEntry p in StaticData.predictions)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SectionCard(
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
                    const SizedBox(height: 8),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            'Prediksi  ${formatRupiah(p.predicted)}',
                            style: AppText.label,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            'Aktual  ${formatRupiah(p.actual)}',
                            textAlign: TextAlign.right,
                            style: AppText.label.copyWith(color: AppColors.textPrimary),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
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
    final Color color = dekat ? AppColors.primary : AppColors.warning;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: dekat ? AppColors.greenSoft : AppColors.warningBg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '${pct >= 0 ? '+' : ''}${pct.toStringAsFixed(1).replaceAll('.', ',')}%',
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color),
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
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: const <Widget>[
              _Counter(value: StaticData.countPositif, label: 'Positif', color: AppColors.primary),
              _Counter(value: StaticData.countNetral, label: 'Netral', color: AppColors.warning),
              _Counter(value: StaticData.countNegatif, label: 'Negatif', color: AppColors.danger),
            ],
          ),
          const SizedBox(height: 24),
          Text('Analisis terbaru', style: AppText.label),
          const SizedBox(height: 10),
          for (final ReviewEntry r in StaticData.recentReviews)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SectionCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        SentimentPill(label: r.label, compact: true),
                        const Spacer(),
                        Text(formatTanggalPendek(r.date), style: AppText.label),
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
      child: Column(
        children: <Widget>[
          Text(
            '$value',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: color),
          ),
          const SizedBox(height: 2),
          Text(label, style: AppText.label),
        ],
      ),
    );
  }
}
