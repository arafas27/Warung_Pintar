import 'package:flutter/material.dart';

import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../data/static_data.dart';
import '../../shared/widgets/forecast_bar_chart.dart';
import '../../shared/widgets/proportion_bar.dart';
import '../../shared/widgets/section_card.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const _Greeting(),
            const SizedBox(height: 20),
            const _SalesCard(),
            const SizedBox(height: 14),
            _ForecastCard(),
            const SizedBox(height: 14),
            _SentimentCard(),
            const SizedBox(height: 18),
            const _QuickActions(),
          ],
        ),
      ),
    );
  }
}

class _Greeting extends StatelessWidget {
  const _Greeting();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Selamat pagi', style: AppText.bodySecondary),
              const SizedBox(height: 2),
              Text(kShopName, style: AppText.h2),
            ],
          ),
        ),
        Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.greenSoft,
            shape: BoxShape.circle,
          ),
          child: const Text(
            kShopInitials,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.primary),
          ),
        ),
      ],
    );
  }
}

class _SalesCard extends StatelessWidget {
  const _SalesCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'Total penjualan minggu ini',
            style: TextStyle(fontSize: 13, color: AppColors.greenSoft2),
          ),
          const SizedBox(height: 6),
          Text(
            formatRupiah(StaticData.salesThisWeek),
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              const Icon(Icons.trending_up_rounded, size: 14, color: AppColors.greenSoft2),
              const SizedBox(width: 5),
              Text(
                '${StaticData.weekDelta} dibanding minggu lalu',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.white),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ForecastCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final List<String> labels = List<String>.generate(
      7,
      (int i) => namaHariPendek(kToday.add(Duration(days: i + 1))),
    );

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Prediksi 7 hari ke depan', style: AppText.cardTitle),
                    const SizedBox(height: 3),
                    Text('Estimasi dari data 30 hari terakhir', style: AppText.label),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(formatRupiah(StaticData.forecastTotal), style: AppText.amountMid),
            ],
          ),
          const SizedBox(height: 16),
          ForecastBarChart(values: StaticData.forecastValues, labels: labels),
        ],
      ),
    );
  }
}

class _SentimentCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(child: Text('Sentimen ulasan', style: AppText.cardTitle)),
              GestureDetector(
                onTap: () => AppTab.go(AppTab.history),
                child: Text(
                  'Lihat riwayat',
                  style: AppText.label.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const ProportionBar(
            values: <int>[
              StaticData.sentimentPositifPct,
              StaticData.sentimentNetralPct,
              StaticData.sentimentNegatifPct,
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: const <Widget>[
              _SentimentLegend(
                label: 'Positif',
                value: '${StaticData.sentimentPositifPct}%',
                color: AppColors.primary,
              ),
              _SentimentLegend(
                label: 'Netral',
                value: '${StaticData.sentimentNetralPct}%',
                color: AppColors.warningAccent,
              ),
              _SentimentLegend(
                label: 'Negatif',
                value: '${StaticData.sentimentNegatifPct}%',
                color: AppColors.dangerAlt,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SentimentLegend extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SentimentLegend({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Row(
        children: <Widget>[
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              '$label $value',
              style: AppText.caption.copyWith(color: AppColors.textPrimary),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('Aksi Cepat', style: AppText.label),
        const SizedBox(height: 10),
        Row(
          children: <Widget>[
            Expanded(
              child: FilledButton(
                onPressed: () => AppTab.go(AppTab.input),
                child: const Text('Input Penjualan'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton(
                onPressed: () => AppTab.go(AppTab.sentiment),
                child: const Text('Analisis Sentimen'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
