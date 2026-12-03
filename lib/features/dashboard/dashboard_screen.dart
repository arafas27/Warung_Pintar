import 'package:flutter/material.dart';

import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../data/static_data.dart';
import '../../shared/widgets/app_bottom_nav.dart';
import '../../shared/widgets/proportion_bar.dart';
import '../../shared/widgets/section_card.dart';
import '../../shared/widgets/sentiment_pill.dart';
import '../../shared/widgets/trend_line_chart.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, kNavClearance),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const _Header(),
            const SizedBox(height: 30),
            const _Hero(),
            const SizedBox(height: 28),
            const _QuickActions(),
            const SizedBox(height: 16),
            _ForecastCard(),
            const SizedBox(height: 14),
            const _SentimentCard(),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: AppColors.ringGradient,
          ),
          child: const Text(
            kShopInitials,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Selamat pagi', style: AppText.label),
              const SizedBox(height: 2),
              Text(kShopName, style: AppText.h3),
            ],
          ),
        ),
        const _CircleIconButton(icon: Icons.notifications_none_rounded),
      ],
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  final IconData icon;

  const _CircleIconButton({required this.icon});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {},
      customBorder: const CircleBorder(),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.surfaceRaised,
          border: Border.all(color: AppColors.border),
        ),
        child: Icon(icon, size: 21, color: AppColors.textSoft),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    final String angka = formatRupiah(StaticData.salesThisWeek).replaceFirst('Rp ', '');

    return SizedBox(
      width: double.infinity,
      child: Column(
        children: <Widget>[
          Text('Total penjualan minggu ini', style: AppText.label),
          const SizedBox(height: 8),
          Text.rich(
            TextSpan(
              children: <InlineSpan>[
                const TextSpan(text: 'Rp '),
                TextSpan(text: angka, style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
            style: AppText.hero,
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.mintBg,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Icon(Icons.trending_up_rounded, size: 15, color: AppColors.mintLight),
                const SizedBox(width: 6),
                Text(
                  '${StaticData.weekDelta} dari minggu lalu',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.mintLight),
                ),
              ],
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
        Text('Aksi Cepat', style: AppText.overline),
        const SizedBox(height: 10),
        Row(
          children: <Widget>[
            Expanded(
              child: _ActionTile(
                icon: Icons.add_rounded,
                title: 'Input Penjualan',
                subtitle: 'Catat hari ini',
                primary: true,
                onTap: () => AppTab.go(AppTab.input),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ActionTile(
                icon: Icons.auto_awesome_rounded,
                title: 'Analisis Sentimen',
                subtitle: 'Baca ulasan',
                onTap: () => AppTab.go(AppTab.sentiment),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool primary;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.primary = false,
  });

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: primary ? AppColors.mintGradient : null,
              color: primary ? null : AppColors.violetBg,
            ),
            child: Icon(
              icon,
              size: 22,
              color: primary ? AppColors.onAccent : AppColors.violet,
            ),
          ),
          const SizedBox(height: 12),
          Text(title, style: AppText.listTitle),
          const SizedBox(height: 2),
          Text(subtitle, style: AppText.caption),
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
    final int peak = StaticData.forecastValues.reduce((int a, int b) => a > b ? a : b);

    return SectionCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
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
                    Text('Estimasi dari data 30 hari terakhir', style: AppText.caption),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(formatRupiahRingkas(StaticData.forecastTotal), style: AppText.amountMid),
            ],
          ),
          const SizedBox(height: 14),
          TrendLineChart(
            values: StaticData.forecastValues,
            labels: labels,
            peakLabel: '${(peak / 1000).round()}rb',
            height: 104,
          ),
        ],
      ),
    );
  }
}

class _SentimentCard extends StatelessWidget {
  const _SentimentCard();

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
                  style: AppText.label.copyWith(color: AppColors.mintLight, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Row(
            children: <Widget>[
              _SentimentTile(label: 'Positif', pct: StaticData.sentimentPositifPct, color: AppColors.mint),
              SizedBox(width: 8),
              _SentimentTile(label: 'Netral', pct: StaticData.sentimentNetralPct, color: AppColors.amber),
              SizedBox(width: 8),
              _SentimentTile(label: 'Negatif', pct: StaticData.sentimentNegatifPct, color: AppColors.coral),
            ],
          ),
          const SizedBox(height: 14),
          const ProportionBar(
            values: <int>[
              StaticData.sentimentPositifPct,
              StaticData.sentimentNetralPct,
              StaticData.sentimentNegatifPct,
            ],
          ),
        ],
      ),
    );
  }
}

class _SentimentTile extends StatelessWidget {
  final String label;
  final int pct;
  final Color color;

  const _SentimentTile({required this.label, required this.pct, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                SentimentDot(color: color, size: 7),
                const SizedBox(width: 6),
                Flexible(child: Text(label, style: AppText.caption, overflow: TextOverflow.ellipsis)),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              '$pct%',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
            ),
          ],
        ),
      ),
    );
  }
}
