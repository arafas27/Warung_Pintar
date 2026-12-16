import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../app/app_state.dart';
import '../../app/shop_state.dart';
import '../../data/sales_models.dart';
import '../../data/sales_store.dart';
import '../../data/review_models.dart';
import '../../data/review_store.dart';
import '../../data/static_data.dart';
import '../../ml/sales_forecaster.dart';
import '../../shared/widgets/app_bottom_nav.dart';
import '../../shared/widgets/category_icons.dart';
import '../../shared/widgets/proportion_bar.dart';
import '../../shared/widgets/section_card.dart';
import '../../shared/widgets/sentiment_pill.dart';
import '../../shared/widgets/star_row.dart';
import '../../shared/widgets/trend_line_chart.dart';

const EdgeInsets _tabPadding = EdgeInsets.fromLTRB(20, 16, 20, kNavClearance);

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: AppTab.historyTab.value,
    );
    _tabController.addListener(_rememberTab);
    AppTab.historyTab.addListener(_openRequestedTab);
  }

  void _rememberTab() => AppTab.historyTab.value = _tabController.index;

  void _openRequestedTab() {
    if (_tabController.index != AppTab.historyTab.value) {
      _tabController.index = AppTab.historyTab.value;
    }
  }

  @override
  void dispose() {
    AppTab.historyTab.removeListener(_openRequestedTab);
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
                labelStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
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
    final SalesStore store = SalesStore.instance;

    return ListenableBuilder(
      listenable: store,
      builder: (BuildContext context, _) {
        // Selama hari ini belum dicatat, tren berakhir kemarin (bukan turun ke 0).
        final DateTime akhir = store.saleOn(SalesStore.today) == null
            ? SalesStore.today.subtract(const Duration(days: 1))
            : SalesStore.today;
        final List<int> data = store.dailyTotals(kTrendDays, until: akhir);
        final int total = data.fold<int>(0, (int a, int b) => a + b);
        final int terbaik = data.reduce((int a, int b) => a > b ? a : b);
        final List<int> terisi = data.where((int v) => v > 0).toList();
        final int rata = terisi.isEmpty
            ? 0
            : (terisi.fold<int>(0, (int a, int b) => a + b) / terisi.length)
                  .round();
        final List<ProductRank> top = store.topProducts();
        final List<DailySale> list = store.salesNewestFirst.take(14).toList();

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
                        Expanded(
                          child: Text(
                            'Tren $kTrendDays hari terakhir',
                            style: AppText.cardTitle,
                          ),
                        ),
                        Text(
                          formatRupiahRingkas(total),
                          style: AppText.amountMid,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TrendLineChart(
                      values: data,
                      peakLabel: terbaik > 0
                          ? formatRupiahRingkas(terbaik).replaceFirst('Rp ', '')
                          : null,
                      height: 120,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _StatTile(
                      label: 'Rata-rata / hari',
                      value: formatRupiahRingkas(rata),
                    ),
                  ),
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
              const SizedBox(height: 12),
              _TopProductsCard(top: top),
              const SizedBox(height: 22),
              Text('Catatan terbaru', style: AppText.cardTitle),
              const SizedBox(height: 10),
              if (list.isEmpty)
                Text(
                  'Belum ada catatan penjualan.',
                  style: AppText.bodySecondary,
                ),
              for (final DailySale s in list)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _SaleRow(
                    sale: s,
                    onTap: () => _showSaleDetail(context, s),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _SaleRow extends StatelessWidget {
  final DailySale sale;
  final VoidCallback onTap;

  const _SaleRow({required this.sale, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final bool rinci = sale.items.isNotEmpty;
    final String sub = <String>[
      if (rinci) '${sale.items.length} barang · ${sale.itemCount} item',
      if (sale.quickTotal > 0) rinci ? '+ omzet cepat' : 'Omzet cepat',
    ].join(' ');

    return SectionCard(
      radius: 18,
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: <Widget>[
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: rinci ? AppColors.mintBg : AppColors.violetBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              rinci ? Icons.receipt_long_rounded : Icons.bolt_rounded,
              size: 20,
              color: rinci ? AppColors.mintLight : AppColors.violet,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '${namaHariPendek(sale.date)}, ${formatTanggalPendek(sale.date)}',
                  style: AppText.listTitle,
                ),
                const SizedBox(height: 2),
                Text(sub, style: AppText.caption),
              ],
            ),
          ),
          Text(formatRupiah(sale.total), style: AppText.listTitle),
          const SizedBox(width: 4),
          const Icon(
            Icons.chevron_right_rounded,
            size: 18,
            color: AppColors.textFaint,
          ),
        ],
      ),
    );
  }
}

class _TopProductsCard extends StatelessWidget {
  final List<ProductRank> top;

  const _TopProductsCard({required this.top});

  @override
  Widget build(BuildContext context) {
    final int maxQty = top.isEmpty ? 1 : top.first.qty;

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
                child: Text('Barang terlaris', style: AppText.cardTitle),
              ),
              Text('30 hari', style: AppText.caption),
            ],
          ),
          const SizedBox(height: 10),
          if (top.isEmpty)
            Text(
              'Belum ada data barang. Catat penjualan dengan mode "Rinci per barang" '
              'supaya barang terlaris muncul di sini.',
              style: AppText.bodySecondary,
            ),
          for (int i = 0; i < top.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: <Widget>[
                  SizedBox(
                    width: 22,
                    child: Text(
                      '${i + 1}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: i == 0
                            ? AppColors.amber
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                  Icon(
                    categoryIcon(top[i].category),
                    size: 17,
                    color: AppColors.textSoft,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                top[i].name,
                                style: AppText.labelStrong.copyWith(
                                  fontSize: 13,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              '${top[i].qty} terjual',
                              style: AppText.caption,
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: top[i].qty / maxQty,
                            minHeight: 5,
                            backgroundColor: AppColors.surfaceRaised,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              i == 0 ? AppColors.amber : AppColors.mint,
                            ),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          formatRupiah(top[i].revenue),
                          style: AppText.caption,
                        ),
                      ],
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

Future<void> _showSaleDetail(BuildContext context, DailySale sale) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surfaceStrong,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (BuildContext ctx) {
      final List<SaleItem> items = List<SaleItem>.of(sale.items)
        ..sort((SaleItem a, SaleItem b) => b.subtotal.compareTo(a.subtotal));
      return SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.8,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.borderStrong,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(formatTanggalPanjang(sale.date), style: AppText.label),
                const SizedBox(height: 4),
                Text(
                  formatRupiah(sale.total),
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 14),
                if (sale.quickTotal > 0)
                  _DetailLine(
                    icon: Icons.bolt_rounded,
                    name: 'Omzet cepat',
                    sub: 'tanpa rincian barang',
                    value: sale.quickTotal,
                  ),
                for (final SaleItem i in items)
                  _DetailLine(
                    icon: categoryIcon(i.category),
                    name: i.name,
                    sub: '${i.qty} × ${formatRupiah(i.price)}',
                    value: i.subtotal,
                  ),
                const SizedBox(height: 18),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final bool? ok = await showDialog<bool>(
                            context: ctx,
                            builder: (BuildContext d) => AlertDialog(
                              backgroundColor: AppColors.surfaceStrong,
                              title: const Text('Hapus catatan?'),
                              content: Text(
                                'Catatan ${formatTanggalPanjang(sale.date)} '
                                '(${formatRupiah(sale.total)}) akan dihapus permanen.',
                              ),
                              actions: <Widget>[
                                TextButton(
                                  onPressed: () => Navigator.pop(d, false),
                                  child: const Text('Batal'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(d, true),
                                  child: const Text(
                                    'Hapus',
                                    style: TextStyle(color: AppColors.coral),
                                  ),
                                ),
                              ],
                            ),
                          );
                          if (ok != true) return;
                          await SalesStore.instance.deleteSale(sale.date);
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.coral,
                          side: BorderSide(
                            color: AppColors.coral.withAlpha(0x66),
                          ),
                        ),
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 19,
                        ),
                        label: const Text('Hapus'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          SalesStore.instance.requestEdit(sale.date);
                          AppTab.go(AppTab.input);
                        },
                        icon: const Icon(Icons.edit_rounded, size: 19),
                        label: const Text('Ubah'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _DetailLine extends StatelessWidget {
  final IconData icon;
  final String name;
  final String sub;
  final int value;

  const _DetailLine({
    required this.icon,
    required this.name,
    required this.sub,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 18, color: AppColors.textSoft),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(name, style: AppText.listTitle),
                Text(sub, style: AppText.caption),
              ],
            ),
          ),
          Text(formatRupiah(value), style: AppText.labelStrong),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final Color accent;

  const _StatTile({
    required this.label,
    required this.value,
    this.accent = AppColors.textPrimary,
  });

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
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: accent,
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
    final SalesStore store = SalesStore.instance;

    return ListenableBuilder(
      listenable: store,
      builder: (BuildContext context, _) {
        final List<PredictionEntry> list = store.backtest();
        final double? acc = store.backtestAccuracy();
        final Map<String, double> m = SalesForecaster.instance.metrics;
        String pct(double v) => '${v.toStringAsFixed(1).replaceAll('.', ',')}%';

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
                    colors: <Color>[
                      AppColors.violet.withAlpha(0x33),
                      AppColors.mint.withAlpha(0x1A),
                    ],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Akurasi model di warung Anda',
                      style: AppText.label.copyWith(color: AppColors.textSoft),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      acc == null ? '—' : pct(acc),
                      style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      acc == null
                          ? 'Belum cukup data untuk diuji'
                          : '100% − rata-rata selisih ${list.length} hari terakhir',
                      style: AppText.caption,
                    ),
                    if (m['mape_daily'] != null) ...<Widget>[
                      const SizedBox(height: 12),
                      Text(
                        'Saat diuji di data latih: selisih harian ${pct(m['mape_daily']!)}'
                        '${m['error_weekly_total'] != null ? ', total 7 hari ${pct(m['error_weekly_total']!)}' : ''}.',
                        style: AppText.caption.copyWith(
                          color: AppColors.textSoft,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Prediksi vs penjualan aktual — tebakan model seandainya dibuat sehari sebelumnya.',
                style: AppText.bodySecondary,
              ),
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
                            Expanded(
                              child: Text(
                                '${namaHariPendek(p.date)}, ${formatTanggalPendek(p.date)}',
                                style: AppText.listTitle,
                              ),
                            ),
                            _DeltaBadge(
                              predicted: p.predicted,
                              actual: p.actual,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _CompareBar(
                          label: 'Prediksi',
                          value: p.predicted,
                          max: _maxOf(p),
                          color: AppColors.violet,
                        ),
                        const SizedBox(height: 6),
                        _CompareBar(
                          label: 'Aktual',
                          value: p.actual,
                          max: _maxOf(p),
                          color: AppColors.mint,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  static int _maxOf(PredictionEntry p) =>
      p.predicted > p.actual ? p.predicted : p.actual;
}

class _CompareBar extends StatelessWidget {
  final String label;
  final int value;
  final int max;
  final Color color;

  const _CompareBar({
    required this.label,
    required this.value,
    required this.max,
    required this.color,
  });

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
          child: Text(
            formatRupiah(value),
            textAlign: TextAlign.right,
            style: AppText.labelStrong,
          ),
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

class _SentimentTab extends StatefulWidget {
  const _SentimentTab();

  @override
  State<_SentimentTab> createState() => _SentimentTabState();
}

class _SentimentTabState extends State<_SentimentTab> {
  static const int _pageSize = 100;
  int _limit = _pageSize;

  Future<void> _hapusSatu(BuildContext context, GoogleReview r) async {
    final ReviewStore store = ReviewStore.instance;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final GoogleReview? removed = await store.deleteReview(r.id);
    if (removed == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Ulasan dihapus.'),
          action: SnackBarAction(
            label: 'Urungkan',
            onPressed: () => store.saveToHistory(<GoogleReview>[removed]),
          ),
        ),
      );
  }

  Future<void> _hapusSemua(BuildContext context) async {
    final ReviewStore store = ReviewStore.instance;
    final int n = store.history.length;
    final bool? ya = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceStrong,
        title: const Text('Hapus semua ulasan?'),
        content: Text(
          '$n ulasan tersimpan akan dihapus dari riwayat. Tindakan ini tidak bisa diurungkan.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Hapus semua',
              style: TextStyle(color: AppColors.coral),
            ),
          ),
        ],
      ),
    );
    if (ya != true) return;
    if (context.mounted) {
      // "Urungkan" lama tak relevan lagi.
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
    }
    await store.clearHistory();
  }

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
        if (!real && !ShopState.instance.useSampleData) {
          return Padding(
            padding: _tabPadding,
            child: Text(
              'Belum ada ulasan tersimpan. Ambil lewat Sentimen → Google Review.',
              style: AppText.bodySecondary,
            ),
          );
        }
        final int pos = real ? rs.positif : StaticData.countPositif;
        final int net = real ? rs.netral : StaticData.countNetral;
        final int neg = real ? rs.negatif : StaticData.countNegatif;
        return SingleChildScrollView(
          padding: _tabPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (real)
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Ulasan Google${rs.place == null ? '' : ' • ${rs.place!.name}'}',
                        style: AppText.caption,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    TextButton(
                      key: const ValueKey<String>('hapus-semua'),
                      onPressed: () => _hapusSemua(context),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.coral,
                      ),
                      child: const Text('Hapus semua'),
                    ),
                  ],
                )
              else
                Text(
                  'Data contoh. Simpan ulasan dari Sentimen → Google Review untuk menggantinya.',
                  style: AppText.caption,
                ),
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  _Counter(value: pos, label: 'Positif', color: AppColors.mint),
                  const SizedBox(width: 8),
                  _Counter(value: net, label: 'Netral', color: AppColors.amber),
                  const SizedBox(width: 8),
                  _Counter(
                    value: neg,
                    label: 'Negatif',
                    color: AppColors.coral,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ProportionBar(values: <int>[pos, net, neg]),
              const SizedBox(height: 22),
              Text('Analisis terbaru', style: AppText.cardTitle),
              const SizedBox(height: 10),
              if (real)
                for (final GoogleReview r in rs.history.take(_limit))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: SectionCard(
                      radius: 18,
                      padding: const EdgeInsets.fromLTRB(14, 10, 6, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              SentimentPill(label: r.label, compact: true),
                              if (r.stars != null) ...<Widget>[
                                const SizedBox(width: 8),
                                StarRow(stars: r.stars!, size: 12),
                              ],
                              const Spacer(),
                              if (r.date != null)
                                Text(
                                  formatTanggalPendek(r.date!),
                                  style: AppText.caption,
                                ),
                              IconButton(
                                key: ValueKey<String>('hapus-${r.id}'),
                                tooltip: 'Hapus ulasan',
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 19,
                                  color: AppColors.textSecondary,
                                ),
                                onPressed: () => _hapusSatu(context, r),
                              ),
                            ],
                          ),
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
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
                  )
              else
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
                              Text(
                                formatTanggalPendek(r.date),
                                style: AppText.caption,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            r.text,
                            style: AppText.body,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ),
              if (real && rs.history.length > _limit)
                Center(
                  child: TextButton(
                    onPressed: () => setState(() => _limit += _pageSize),
                    child: Text(
                      'Tampilkan lebih banyak (${rs.history.length - _limit} lagi)',
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Counter extends StatelessWidget {
  final int value;
  final String label;
  final Color color;

  const _Counter({
    required this.value,
    required this.label,
    required this.color,
  });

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
              style: const TextStyle(
                fontSize: 26,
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
