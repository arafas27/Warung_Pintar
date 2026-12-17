import 'package:flutter/material.dart';

import '../../app/app_state.dart';
import '../../app/shop_state.dart';
import '../../app/theme.dart';
import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../data/holiday_store.dart';
import '../../data/review_store.dart';
import '../../data/sales_models.dart';
import '../../data/sales_store.dart';
import '../../data/static_data.dart';
import '../../ml/sales_forecaster.dart';
import '../../shared/widgets/app_bottom_nav.dart';
import '../../shared/widgets/category_icons.dart';
import '../../shared/widgets/proportion_bar.dart';
import '../../shared/widgets/section_card.dart';
import '../../shared/widgets/sentiment_pill.dart';
import '../../shared/widgets/trend_line_chart.dart';
import '../profile/profile_screen.dart';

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
            ListenableBuilder(
              listenable: SalesStore.instance,
              builder: (BuildContext context, _) => _ForecastCard(),
            ),
            const SizedBox(height: 14),
            const _TopProductsMini(),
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
    return ListenableBuilder(
      // Ikut dibangun ulang saat pindah tab, supaya sapaannya sesuai jam.
      listenable: Listenable.merge(<Listenable>[
        ShopState.instance,
        AppTab.index,
      ]),
      builder: (BuildContext context, _) {
        final shop = ShopState.instance;
        return Row(
          children: <Widget>[
            GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ProfileScreen()),
                );
              },
              child: Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppColors.ringGradient,
                ),
                child: Text(
                  shop.shopInitials,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(sapaan(DateTime.now()), style: AppText.label),
                  const SizedBox(height: 2),
                  Text(shop.shopName, style: AppText.h3),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    final SalesStore store = SalesStore.instance;

    return ListenableBuilder(
      listenable: store,
      builder: (BuildContext context, _) {
        final String angka = formatRupiah(store.weekTotal)
            .replaceFirst('Rp ', '');
        final double? delta = store.weekDeltaPct;
        final bool naik = (delta ?? 0) >= 0;
        final Color c = naik ? AppColors.mintLight : AppColors.coral;
        final DailySale? hariIni = store.saleOn(SalesStore.today);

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
                    TextSpan(
                      text: angka,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                style: AppText.hero,
              ),
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  if (delta != null)
                    _Chip(
                      icon: naik
                          ? Icons.trending_up_rounded
                          : Icons.trending_down_rounded,
                      text:
                          '${naik ? '+' : ''}${delta.toStringAsFixed(1).replaceAll('.', ',')}% dari minggu lalu',
                      color: c,
                    ),
                  _Chip(
                    icon: hariIni == null
                        ? (SalesStore.instance.isClosed(SalesStore.today)
                              ? Icons.event_busy_rounded
                              : Icons.edit_calendar_rounded)
                        : Icons.check_circle_rounded,
                    text: hariIni == null
                        ? (SalesStore.instance.isClosed(SalesStore.today)
                              ? 'Hari ini libur'
                              : 'Hari ini belum dicatat')
                        : 'Hari ini ${formatRupiahRingkas(hariIni.total)}',
                    color: hariIni == null
                        ? AppColors.amber
                        : AppColors.mintLight,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Chip extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;

  const _Chip({required this.icon, required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withAlpha(0x24),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _TopProductsMini extends StatelessWidget {
  const _TopProductsMini();

  @override
  Widget build(BuildContext context) {
    final SalesStore store = SalesStore.instance;

    return ListenableBuilder(
      listenable: store,
      builder: (BuildContext context, _) {
        final List<ProductRank> top = store.topProducts(days: 7, limit: 3);
        return SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const Icon(
                    Icons.local_fire_department_rounded,
                    size: 18,
                    color: AppColors.amber,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Terlaris minggu ini',
                      style: AppText.cardTitle,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (top.isEmpty)
                Text(
                  'Catat dengan mode "Rinci per barang" untuk melihat barang terlaris.',
                  style: AppText.bodySecondary,
                ),
              for (int i = 0; i < top.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: <Widget>[
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: i == 0
                              ? AppColors.amberBg
                              : AppColors.surfaceRaised,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(
                          categoryIcon(top[i].category),
                          size: 18,
                          color: i == 0 ? AppColors.amber : AppColors.textSoft,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          top[i].name,
                          style: AppText.listTitle,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: <Widget>[
                          Text(
                            '${top[i].qty} terjual',
                            style: AppText.labelStrong,
                          ),
                          Text(
                            formatRupiahRingkas(top[i].revenue),
                            style: AppText.caption,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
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
    return ListenableBuilder(
      listenable:
          HolidayStore.instance, // kalender selesai dimuat -> hitung ulang
      builder: (BuildContext context, Widget? _) => _build(context),
    );
  }

  Widget _build(BuildContext context) {
    final SalesStore store = SalesStore.instance;
    final SalesForecast? f = store.forecastNext7();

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
                    Text(
                      f == null
                          ? 'Model butuh minimal $kMinDaysForPrediction hari data'
                          : 'Model regresi · dari ${f.basisDays} hari data tercatat',
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
              if (f != null) ...<Widget>[
                const SizedBox(width: 10),
                Text(formatRupiahRingkas(f.total), style: AppText.amountMid),
              ],
            ],
          ),
          const SizedBox(height: 14),
          if (f == null)
            _ForecastEmpty(days: store.recordedDays)
          else
            TrendLineChart(
              values: f.values,
              labels: f.dates.map(namaHariPendek).toList(),
              peakLabel: formatRupiahRingkas(
                f.values.reduce((int a, int b) => a > b ? a : b),
              ).replaceFirst('Rp ', ''),
              height: 104,
              pointLabels: <String>[
                for (int i = 0; i < f.dates.length; i++)
                  '${namaHariPendek(f.dates[i])}, ${formatTanggalPendek(f.dates[i])} · ${formatRupiahRingkas(f.values[i])}',
              ],
            ),
          if (f != null) HolidayNotes(dates: f.dates),
        ],
      ),
    );
  }
}

/// Daftar tanggal merah yang jatuh dalam rentang prediksi.
class HolidayNotes extends StatelessWidget {
  final List<DateTime> dates;

  const HolidayNotes({super.key, required this.dates});

  @override
  Widget build(BuildContext context) {
    if (dates.isEmpty) return const SizedBox.shrink();
    final List<MapEntry<DateTime, String>> libur = HolidayStore.instance
        .inRange(dates.first, dates.last);
    if (libur.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        children: <Widget>[
          for (final MapEntry<DateTime, String> e in libur)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Icon(
                    Icons.event_rounded,
                    size: 15,
                    color: AppColors.amber,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${namaHariPendek(e.key)}, ${formatTanggalPendek(e.key)} · ${e.value}',
                      style: AppText.caption.copyWith(color: AppColors.amber),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ForecastEmpty extends StatelessWidget {
  final int days;

  const _ForecastEmpty({required this.days});

  @override
  Widget build(BuildContext context) {
    final int sisa = (kMinDaysForPrediction - days).clamp(
      0,
      kMinDaysForPrediction,
    );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.amberBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.timelapse_rounded, color: AppColors.amber, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              sisa > 0
                  ? 'Catat penjualan $sisa hari lagi supaya prediksi bisa dihitung.'
                  : 'Lengkapi catatan 7 hari terakhir supaya prediksi bisa dihitung.',
              style: AppText.body,
            ),
          ),
          TextButton(
            onPressed: () => AppTab.go(AppTab.input),
            child: const Text(
              'Catat',
              style: TextStyle(
                color: AppColors.amber,
                fontWeight: FontWeight.w700,
              ),
            ),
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
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        ReviewStore.instance,
        ShopState.instance,
      ]),
      builder: (BuildContext context, Widget? _) {
        final ReviewStore rs = ReviewStore.instance;
        final bool real = rs.hasData;
        // Warung dengan data kosong tidak boleh melihat angka contoh.
        if (!real && !ShopState.instance.useSampleData) {
          return SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Sentimen ulasan', style: AppText.cardTitle),
                const SizedBox(height: 8),
                Text(
                  'Belum ada ulasan tersimpan. Ambil lewat Sentimen → Google Review.',
                  style: AppText.bodySecondary,
                ),
              ],
            ),
          );
        }
        final int pos = real ? rs.positifPct : StaticData.sentimentPositifPct;
        final int net = real ? rs.netralPct : StaticData.sentimentNetralPct;
        final int neg = real ? rs.negatifPct : StaticData.sentimentNegatifPct;
        return SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text('Sentimen ulasan', style: AppText.cardTitle),
                  ),
                  GestureDetector(
                    onTap: () => AppTab.goHistory(AppTab.historySentiment),
                    child: Text(
                      'Lihat riwayat',
                      style: AppText.label.copyWith(
                        color: AppColors.mintLight,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              if (real) ...<Widget>[
                const SizedBox(height: 2),
                Text(
                  'Dari ${rs.history.length} ulasan Google',
                  style: AppText.caption,
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: <Widget>[
                  _SentimentTile(
                    label: 'Positif',
                    pct: pos,
                    color: AppColors.mint,
                  ),
                  const SizedBox(width: 8),
                  _SentimentTile(
                    label: 'Netral',
                    pct: net,
                    color: AppColors.amber,
                  ),
                  const SizedBox(width: 8),
                  _SentimentTile(
                    label: 'Negatif',
                    pct: neg,
                    color: AppColors.coral,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ProportionBar(values: <int>[pos, net, neg]),
            ],
          ),
        );
      },
    );
  }
}

class _SentimentTile extends StatelessWidget {
  final String label;
  final int pct;
  final Color color;

  const _SentimentTile({
    required this.label,
    required this.pct,
    required this.color,
  });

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
                Flexible(
                  child: Text(
                    label,
                    style: AppText.caption,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              '$pct%',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
