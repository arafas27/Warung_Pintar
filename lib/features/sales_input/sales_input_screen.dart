import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../core/thousands_formatter.dart';
import '../../data/sales_models.dart';
import '../../data/sales_store.dart';
import '../../shared/widgets/app_bottom_nav.dart';
import '../../shared/widgets/category_icons.dart';
import '../../shared/widgets/rp_prefix.dart';
import '../../shared/widgets/section_card.dart';
import 'product_sheet.dart';

enum _Mode { cepat, rinci }

class SalesInputScreen extends StatefulWidget {
  const SalesInputScreen({super.key});

  @override
  State<SalesInputScreen> createState() => _SalesInputScreenState();
}

class _SalesInputScreenState extends State<SalesInputScreen> {
  final SalesStore _store = SalesStore.instance;

  late DateTime _tanggal;
  _Mode _mode = _Mode.cepat;
  String _filter = 'Semua';

  /// true = sedang mengubah catatan lama → simpan akan menimpa.
  bool _editing = false;

  final TextEditingController _omzetCtrl = TextEditingController();

  /// Barang yang dirinci, kunci = productId.
  final Map<String, SaleItem> _lines = <String, SaleItem>{};

  @override
  void initState() {
    super.initState();
    _tanggal = SalesStore.today;
    _omzetCtrl.addListener(_refresh);
    _store.addListener(_refresh);
    _store.editRequest.addListener(_handleEditRequest);
  }

  @override
  void dispose() {
    _omzetCtrl.dispose();
    _store.removeListener(_refresh);
    _store.editRequest.removeListener(_handleEditRequest);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  // ------------------------------------------------------------ hitungan

  int get _quick => parseThousands(_omzetCtrl.text);
  int get _itemsTotal =>
      _lines.values.fold<int>(0, (int a, SaleItem i) => a + i.subtotal);
  int get _itemCount =>
      _lines.values.fold<int>(0, (int a, SaleItem i) => a + i.qty);
  int get _total => _quick + _itemsTotal;

  DailySale get _draft => DailySale(
    date: _tanggal,
    quickTotal: _quick,
    items: _lines.values.where((SaleItem i) => i.qty > 0).toList(),
  );

  // ------------------------------------------------------------ aksi

  void _handleEditRequest() {
    final DateTime? d = _store.editRequest.value;
    if (d == null) return;
    _store.editRequest.value = null;
    _resetForm(); // isian tanggal sebelumnya jangan ikut terbawa
    setState(() => _tanggal = d);
    _loadExisting();
  }

  void _loadExisting() {
    final DailySale? s = _store.saleOn(_tanggal);
    if (s == null) return;
    setState(() {
      _editing = true;
      _omzetCtrl.text = s.quickTotal > 0 ? formatThousands(s.quickTotal) : '';
      _lines
        ..clear()
        ..addEntries(
          s.items.map(
            (SaleItem i) => MapEntry<String, SaleItem>(i.productId, i),
          ),
        );
      _mode = s.items.isNotEmpty ? _Mode.rinci : _Mode.cepat;
    });
  }

  void _resetForm() {
    setState(() {
      _editing = false;
      _omzetCtrl.clear();
      _lines.clear();
    });
  }

  void _setQty(Product p, int qty) {
    setState(() {
      if (qty <= 0) {
        _lines.remove(p.id);
      } else {
        final SaleItem? old = _lines[p.id];
        _lines[p.id] =
            old?.withQty(qty) ??
            SaleItem(
              productId: p.id,
              name: p.name,
              category: p.category,
              price: p.price,
              qty: qty,
            );
      }
    });
  }

  void _setLineQty(SaleItem line, int qty) {
    setState(() {
      if (qty <= 0) {
        _lines.remove(line.productId);
      } else {
        _lines[line.productId] = line.withQty(qty);
      }
    });
  }

  void _tambahOmzet(int nominal) {
    _omzetCtrl.text = formatThousands(_quick + nominal);
  }

  Future<void> _pilihTanggal() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime(2020),
      lastDate: SalesStore.today,
      helpText: 'Pilih tanggal',
    );
    if (picked == null) return;
    _gantiTanggal(picked);
  }

  void _gantiTanggal(DateTime d) {
    setState(() {
      _tanggal = dateOnly(d);
      if (_editing) {
        _editing = false;
        _omzetCtrl.clear();
        _lines.clear();
      }
    });
  }

  Future<void> _setLibur(bool libur) async {
    if (libur) _resetForm(); // isian dibuang, hari libur tidak bisa diisi
    await _store.setClosed(_tanggal, libur);
  }

  Future<void> _simpan() async {
    if (_store.isClosed(_tanggal)) return;
    if (_total <= 0) {
      _showError('Total penjualan harus lebih dari 0');
      return;
    }

    bool replace = _editing;
    final DailySale? existing = _store.saleOn(_tanggal);
    if (existing != null && !_editing) {
      final bool? pilihan = await _tanyaDuplikat(existing);
      if (pilihan == null) return;
      replace = pilihan;
    }

    final int total = _total;
    await _store.saveSale(_draft, replace: replace);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Penjualan ${formatTanggalPendek(_tanggal)} tersimpan (${formatRupiah(total)}).',
        ),
      ),
    );
    _resetForm();
    setState(() => _tanggal = SalesStore.today);
    AppTab.go(AppTab.dashboard);
  }

  /// true = ganti, false = tambahkan, null = batal.
  Future<bool?> _tanyaDuplikat(DailySale existing) {
    return showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceStrong,
        title: const Text('Tanggal ini sudah dicatat'),
        content: Text(
          '${formatTanggalPanjang(_tanggal)} sudah tercatat ${formatRupiah(existing.total)}.\n\n'
          'Tambahkan ${formatRupiah(_total)} ke catatan itu, atau ganti catatan lama?',
          style: AppText.body,
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ganti'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Tambahkan'),
          ),
        ],
      ),
    );
  }

  Future<void> _editQtyDialog(
    String name,
    int current,
    ValueChanged<int> onSet,
  ) async {
    final TextEditingController c = TextEditingController(
      text: current > 0 ? '$current' : '',
    );
    final int? v = await showDialog<int>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceStrong,
        title: Text(name),
        content: TextField(
          controller: c,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: <TextInputFormatter>[
            FilteringTextInputFormatter.digitsOnly,
          ],
          decoration: const InputDecoration(
            suffixText: 'item',
            hintText: 'Jumlah terjual',
          ),
          onSubmitted: (String s) => Navigator.pop(ctx, int.tryParse(s) ?? 0),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => Navigator.pop(ctx, int.tryParse(c.text) ?? 0),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    c.dispose();
    if (v != null) onSet(v);
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(color: AppColors.textPrimary),
        ),
        backgroundColor: const Color(0xFF3A1618),
      ),
    );
  }

  // ------------------------------------------------------------ UI

  @override
  Widget build(BuildContext context) {
    final DailySale? existing = _store.saleOn(_tanggal);
    final bool libur = _store.isClosed(_tanggal);

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, kNavClearance),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Input Penjualan', style: AppText.h1),
            const SizedBox(height: 6),
            Text(
              'Catat penjualan harian untuk memperbarui prediksi.',
              style: AppText.bodySecondary,
            ),
            const SizedBox(height: 16),
            _ReadinessStrip(days: _store.recordedDays),
            const SizedBox(height: 12),

            if (!libur) ...<Widget>[
              _TotalCard(total: _total, subtitle: _subtitle()),
              const SizedBox(height: 18),
            ],

            if (existing == null && !_editing) ...<Widget>[
              _LiburButton(
                libur: libur,
                hariIni: _tanggal == SalesStore.today,
                onTap: () => _setLibur(!libur),
              ),
              const SizedBox(height: 14),
            ],

            const _FieldLabel('Tanggal'),
            _DateStrip(selected: _tanggal, onSelect: _gantiTanggal),
            const SizedBox(height: 10),
            SectionCard(
              radius: 18,
              onTap: _pilihTanggal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
              child: Row(
                children: <Widget>[
                  const Icon(
                    Icons.calendar_month_rounded,
                    size: 19,
                    color: AppColors.mintLight,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      formatTanggalPanjang(_tanggal),
                      style: AppText.value,
                    ),
                  ),
                  if (_tanggal == SalesStore.today)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.mintBg,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: const Text(
                        'Hari ini',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.mintLight,
                        ),
                      ),
                    ),
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.expand_more_rounded,
                    size: 20,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
            if (existing != null || _editing) ...<Widget>[
              const SizedBox(height: 10),
              _ExistingBanner(
                existing: existing,
                editing: _editing,
                onEdit: _loadExisting,
                onCancel: _resetForm,
              ),
            ],
            if (libur) ...<Widget>[
              const SizedBox(height: 18),
              SectionCard(
                radius: 18,
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: <Widget>[
                    const Icon(
                      Icons.event_busy_rounded,
                      color: AppColors.amber,
                      size: 28,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        'Warung libur pada tanggal ini. Batalkan libur kalau ingin mencatat penjualan.',
                        style: AppText.bodySecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...<Widget>[
              const SizedBox(height: 18),

              _ModeSwitch(
                mode: _mode,
                onChanged: (_Mode m) => setState(() => _mode = m),
              ),
              const SizedBox(height: 16),

              if (_mode == _Mode.cepat) _buildCepat() else _buildRinci(),

              const SizedBox(height: 24),
              FilledButton(
                onPressed: _simpan,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    const Icon(Icons.check_rounded, size: 20),
                    const SizedBox(width: 8),
                    Text(_editing ? 'Simpan Perubahan' : 'Simpan Penjualan'),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _subtitle() {
    final List<String> parts = <String>[];
    if (_quick > 0) parts.add('Omzet cepat ${formatRupiah(_quick)}');
    if (_lines.isNotEmpty) {
      parts.add('${_lines.length} barang · $_itemCount item');
    }
    return parts.isEmpty ? 'Belum ada yang diisi' : parts.join('  +  ');
  }

  Widget _buildCepat() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const _FieldLabel('Omzet hari ini'),
        TextFormField(
          controller: _omzetCtrl,
          keyboardType: TextInputType.number,
          inputFormatters: const <TextInputFormatter>[ThousandsFormatter()],
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
          decoration: const InputDecoration(
            prefixIcon: RpPrefix(),
            hintText: '0',
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            for (final int n in const <int>[5000, 10000, 20000, 50000, 100000])
              _SmallChip(
                label: '+${n ~/ 1000}rb',
                onTap: () => _tambahOmzet(n),
              ),
            if (_quick > 0)
              _SmallChip(
                label: 'Kosongkan',
                danger: true,
                onTap: _omzetCtrl.clear,
              ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'Cukup isi total uang masuk hari ini. Ingin tahu barang apa yang paling laku? '
          'Pakai mode Rinci.',
          style: AppText.caption,
        ),
      ],
    );
  }

  Widget _buildRinci() {
    final List<Product> all = _store.products;
    final List<Product> shown = _filter == 'Semua'
        ? all
        : all.where((Product p) => p.category == _filter).toList();
    final Set<String> catalogIds = all.map((Product p) => p.id).toSet();
    final List<SaleItem> orphans = _lines.values
        .where((SaleItem i) => !catalogIds.contains(i.productId))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: <Widget>[
              for (final String c in <String>['Semua', ...kCategories])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _FilterChip(
                    label: c,
                    icon: c == 'Semua' ? Icons.apps_rounded : categoryIcon(c),
                    selected: _filter == c,
                    onTap: () => setState(() => _filter = c),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (shown.isEmpty && orphans.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'Belum ada barang di kategori ini.',
              style: AppText.bodySecondary,
            ),
          ),
        for (final Product p in shown)
          _ItemRow(
            name: p.name,
            category: p.category,
            price: p.price,
            qty: _lines[p.id]?.qty ?? 0,
            onMinus: () => _setQty(p, (_lines[p.id]?.qty ?? 0) - 1),
            onPlus: () => _setQty(p, (_lines[p.id]?.qty ?? 0) + 1),
            onTapQty: () => _editQtyDialog(
              p.name,
              _lines[p.id]?.qty ?? 0,
              (int v) => _setQty(p, v),
            ),
            onEdit: () => showProductSheet(context, product: p),
            plusKey: ValueKey<String>('plus-${p.id}'),
          ),
        for (final SaleItem o in orphans)
          _ItemRow(
            name: o.name,
            category: o.category,
            price: o.price,
            qty: o.qty,
            note: 'sudah dihapus dari daftar',
            onMinus: () => _setLineQty(o, o.qty - 1),
            onPlus: () => _setLineQty(o, o.qty + 1),
            onTapQty: () =>
                _editQtyDialog(o.name, o.qty, (int v) => _setLineQty(o, v)),
          ),
        const SizedBox(height: 4),
        SectionCard(
          radius: 18,
          onTap: () async {
            final Product? p = await showProductSheet(context);
            if (p != null) _setQty(p, 1);
          },
          padding: const EdgeInsets.symmetric(vertical: 14),
          borderColor: AppColors.mint.withAlpha(0x55),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(Icons.add_rounded, size: 20, color: AppColors.mintLight),
              SizedBox(width: 8),
              Text(
                'Barang baru',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.mintLight,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Ketuk angka untuk mengetik jumlah. Ketuk ikon pensil untuk mengubah harga.',
          style: AppText.caption,
        ),
      ],
    );
  }
}

// ================================================================ widget kecil

class _LiburButton extends StatelessWidget {
  final bool libur;
  final bool hariIni;
  final VoidCallback onTap;

  const _LiburButton({
    required this.libur,
    required this.hariIni,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: OutlinedButton.icon(
        key: const ValueKey<String>('libur'),
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.amber,
          backgroundColor: libur ? AppColors.amberBg : null,
          side: const BorderSide(color: AppColors.amber),
          shape: const StadiumBorder(),
        ),
        icon: Icon(
          libur ? Icons.undo_rounded : Icons.event_busy_rounded,
          size: 20,
        ),
        label: Text(
          libur
              ? 'Batalkan libur'
              : hariIni
              ? 'Hari ini libur'
              : 'Tandai tanggal ini libur',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

/// 14 hari terakhir beserta statusnya: terisi, kosong, atau libur.
class _DateStrip extends StatelessWidget {
  final DateTime selected;
  final ValueChanged<DateTime> onSelect;

  const _DateStrip({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final DateTime t = SalesStore.today;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      reverse: true, // mulai dari ujung kanan (hari ini)
      child: Row(
        children: <Widget>[
          for (int i = 13; i >= 0; i--)
            _day(DateTime(t.year, t.month, t.day - i)),
        ],
      ),
    );
  }

  Widget _day(DateTime d) {
    final SalesStore store = SalesStore.instance;
    final bool on = d == selected;
    final (String status, Color warna) = store.saleOn(d) != null
        ? ('terisi', AppColors.mintLight)
        : store.isClosed(d)
        ? ('libur', AppColors.amber)
        : store.isUnrecorded(d)
        ? ('kosong', AppColors.coral)
        : ('-', AppColors.textFaint);

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        key: ValueKey<String>('tgl-${dateKey(d)}'),
        onTap: () => onSelect(d),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: 56,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: on ? AppColors.surfaceRaised : AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: on ? AppColors.textPrimary : AppColors.border,
            ),
          ),
          child: Column(
            children: <Widget>[
              Text(namaHariPendek(d), style: AppText.caption),
              const SizedBox(height: 2),
              Text('${d.day}', style: AppText.value),
              const SizedBox(height: 2),
              Text(
                status,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: warna,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReadinessStrip extends StatelessWidget {
  final int days;

  const _ReadinessStrip({required this.days});

  @override
  Widget build(BuildContext context) {
    final bool siap = days >= kQualityDaysForPrediction;
    final int sisa = kQualityDaysForPrediction - days;
    final String teks = siap
        ? 'Data $days hari tercatat — prediksi sudah akurat'
        : days < kMinDaysForPrediction
        ? 'Data $days/$kMinDaysForPrediction hari — prediksi muncul setelah $kMinDaysForPrediction hari'
        : 'Data $days/$kQualityDaysForPrediction hari — $sisa hari lagi agar prediksi akurat';

    return Row(
      children: <Widget>[
        Icon(
          siap ? Icons.verified_rounded : Icons.timelapse_rounded,
          size: 16,
          color: siap ? AppColors.mintLight : AppColors.amber,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            teks,
            style: AppText.caption.copyWith(color: AppColors.textSoft),
          ),
        ),
        SizedBox(
          width: 60,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: (days / kQualityDaysForPrediction).clamp(0.0, 1.0),
              minHeight: 5,
              backgroundColor: AppColors.surfaceRaised,
              valueColor: AlwaysStoppedAnimation<Color>(
                siap ? AppColors.mint : AppColors.amber,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TotalCard extends StatelessWidget {
  final int total;
  final String subtitle;

  const _TotalCard({required this.total, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.mint.withAlpha(0x55)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            AppColors.mint.withAlpha(0x2E),
            AppColors.violet.withAlpha(0x1F),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Total penjualan',
            style: AppText.label.copyWith(color: AppColors.textSoft),
          ),
          const SizedBox(height: 6),
          Text(
            formatRupiah(total),
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              letterSpacing: -0.8,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: AppText.caption.copyWith(color: AppColors.mintLight),
          ),
        ],
      ),
    );
  }
}

class _ExistingBanner extends StatelessWidget {
  final DailySale? existing;
  final bool editing;
  final VoidCallback onEdit;
  final VoidCallback onCancel;

  const _ExistingBanner({
    required this.existing,
    required this.editing,
    required this.onEdit,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final Color c = editing ? AppColors.violet : AppColors.amber;
    final String teks = editing
        ? 'Mengubah catatan ini. Simpan akan mengganti catatan lama.'
        : 'Sudah tercatat ${formatRupiah(existing!.total)}'
              '${existing!.items.isNotEmpty ? ' (${existing!.itemCount} item)' : ''}. '
              'Simpan lagi akan menambah atau mengganti.';

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      decoration: BoxDecoration(
        color: c.withAlpha(0x1F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.withAlpha(0x55)),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            editing ? Icons.edit_note_rounded : Icons.info_outline_rounded,
            size: 18,
            color: c,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              teks,
              style: AppText.caption.copyWith(color: AppColors.textSoft),
            ),
          ),
          TextButton(
            onPressed: editing ? onCancel : onEdit,
            child: Text(
              editing ? 'Batal' : 'Ubah',
              style: TextStyle(color: c, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeSwitch extends StatelessWidget {
  final _Mode mode;
  final ValueChanged<_Mode> onChanged;

  const _ModeSwitch({required this.mode, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    Widget seg(_Mode m, IconData icon, String label) {
      final bool on = mode == m;
      return Expanded(
        child: GestureDetector(
          onTap: () => onChanged(m),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 40,
            decoration: BoxDecoration(
              color: on ? AppColors.textPrimary : Colors.transparent,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(
                  icon,
                  size: 17,
                  color: on ? AppColors.bg : AppColors.textSecondary,
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: on ? FontWeight.w700 : FontWeight.w500,
                    color: on ? AppColors.bg : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: <Widget>[
          seg(_Mode.cepat, Icons.bolt_rounded, 'Cepat'),
          seg(_Mode.rinci, Icons.list_alt_rounded, 'Rinci per barang'),
        ],
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  final String name;
  final String category;
  final int price;
  final int qty;
  final String? note;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  final VoidCallback onTapQty;
  final VoidCallback? onEdit;
  final Key? plusKey;

  const _ItemRow({
    required this.name,
    required this.category,
    required this.price,
    required this.qty,
    required this.onMinus,
    required this.onPlus,
    required this.onTapQty,
    this.note,
    this.onEdit,
    this.plusKey,
  });

  @override
  Widget build(BuildContext context) {
    final bool aktif = qty > 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
        decoration: BoxDecoration(
          color: aktif ? AppColors.mint.withAlpha(0x14) : AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: aktif ? AppColors.mint.withAlpha(0x66) : AppColors.border,
          ),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.surfaceRaised,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                categoryIcon(category),
                size: 19,
                color: AppColors.textSoft,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    name,
                    style: AppText.listTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    note ??
                        (aktif
                            ? '${formatRupiah(price)} · ${formatRupiah(price * qty)}'
                            : formatRupiah(price)),
                    style: AppText.caption.copyWith(
                      color: aktif ? AppColors.mintLight : null,
                    ),
                  ),
                ],
              ),
            ),
            if (onEdit != null)
              IconButton(
                onPressed: onEdit,
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.edit_outlined,
                  size: 17,
                  color: AppColors.textFaint,
                ),
                tooltip: 'Ubah barang',
              ),
            _RoundBtn(
              icon: Icons.remove_rounded,
              onTap: aktif ? onMinus : null,
            ),
            GestureDetector(
              onTap: onTapQty,
              child: SizedBox(
                width: 36,
                child: Text(
                  '$qty',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: aktif ? AppColors.textPrimary : AppColors.textFaint,
                  ),
                ),
              ),
            ),
            _RoundBtn(
              key: plusKey,
              icon: Icons.add_rounded,
              onTap: onPlus,
              primary: true,
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final bool primary;

  const _RoundBtn({
    super.key,
    required this.icon,
    required this.onTap,
    this.primary = false,
  });

  @override
  Widget build(BuildContext context) {
    final bool enabled = onTap != null;
    return Material(
      color: primary ? AppColors.mintBg : AppColors.surfaceRaised,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 34,
          height: 34,
          child: Icon(
            icon,
            size: 18,
            color: !enabled
                ? AppColors.textFaint
                : primary
                ? AppColors.mintLight
                : AppColors.textSoft,
          ),
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.mint : AppColors.surface,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: selected ? AppColors.mint : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              icon,
              size: 15,
              color: selected ? AppColors.onAccent : AppColors.textSoft,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: selected ? AppColors.onAccent : AppColors.textSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SmallChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool danger;

  const _SmallChip({
    required this.label,
    required this.onTap,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceRaised,
      shape: const StadiumBorder(side: BorderSide(color: AppColors.border)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: danger ? AppColors.coral : AppColors.mintLight,
            ),
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;

  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Text(text, style: AppText.label),
    );
  }
}
