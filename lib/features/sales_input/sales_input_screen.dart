import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../data/static_data.dart';
import '../../shared/widgets/app_bottom_nav.dart';
import '../../shared/widgets/category_icons.dart';
import '../../shared/widgets/section_card.dart';

class SalesInputScreen extends StatefulWidget {
  const SalesInputScreen({super.key});

  @override
  State<SalesInputScreen> createState() => _SalesInputScreenState();
}

class _SalesInputScreenState extends State<SalesInputScreen> {
  late DateTime _tanggal;
  String _kategori = kCategories.first;
  final TextEditingController _jumlahCtrl = TextEditingController();
  final TextEditingController _hargaCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tanggal = kToday;
    _jumlahCtrl.text = StaticData.formJumlah.toString();
    _hargaCtrl.text = StaticData.formHarga.toString();
    _jumlahCtrl.addListener(_refresh);
    _hargaCtrl.addListener(_refresh);
  }

  @override
  void dispose() {
    _jumlahCtrl.dispose();
    _hargaCtrl.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {});

  int get _jumlah => int.tryParse(_jumlahCtrl.text.trim()) ?? 0;
  int get _harga => int.tryParse(_hargaCtrl.text.trim()) ?? 0;
  int get _total => _jumlah * _harga;

  void _ubahJumlah(int delta) {
    final int baru = (_jumlah + delta).clamp(0, 99999);
    _jumlahCtrl.text = baru.toString();
  }

  Future<void> _pilihTanggal() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime(2020),
      lastDate: kToday,
      helpText: 'Pilih tanggal',
    );
    if (picked != null) setState(() => _tanggal = picked);
  }

  void _simpan() {
    if (_jumlah <= 0) {
      _showError('Jumlah harus lebih dari 0');
      return;
    }
    if (_harga < 0) {
      _showError('Harga tidak boleh negatif');
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Penjualan hari ini tersimpan. Prediksi sudah diperbarui.')),
    );
    AppTab.go(AppTab.dashboard);
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(color: AppColors.textPrimary)),
        backgroundColor: const Color(0xFF3A1618),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, kNavClearance),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Input Penjualan', style: AppText.h1),
            const SizedBox(height: 6),
            Text('Catat penjualan harian untuk memperbarui prediksi.', style: AppText.bodySecondary),
            const SizedBox(height: 20),

            _TotalCard(total: _total, jumlah: _jumlah, harga: _harga),
            const SizedBox(height: 22),

            const _FieldLabel('Tanggal'),
            SectionCard(
              radius: 18,
              onTap: _pilihTanggal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
              child: Row(
                children: <Widget>[
                  const Icon(Icons.calendar_month_rounded, size: 19, color: AppColors.mintLight),
                  const SizedBox(width: 12),
                  Expanded(child: Text(formatTanggalPanjang(_tanggal), style: AppText.value)),
                  const Icon(Icons.expand_more_rounded, size: 20, color: AppColors.textSecondary),
                ],
              ),
            ),
            const SizedBox(height: 20),

            const _FieldLabel('Kategori produk'),
            Row(
              children: <Widget>[
                for (int i = 0; i < kCategories.length; i++) ...<Widget>[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: _CategoryTile(
                      label: kCategories[i],
                      icon: categoryIcon(kCategories[i]),
                      selected: _kategori == kCategories[i],
                      onTap: () => setState(() => _kategori = kCategories[i]),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 20),

            const _FieldLabel('Jumlah terjual'),
            Row(
              children: <Widget>[
                _StepButton(icon: Icons.remove_rounded, onTap: () => _ubahJumlah(-1)),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _jumlahCtrl,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                    decoration: const InputDecoration(suffixText: 'item'),
                  ),
                ),
                const SizedBox(width: 10),
                _StepButton(icon: Icons.add_rounded, onTap: () => _ubahJumlah(1)),
              ],
            ),
            const SizedBox(height: 20),

            const _FieldLabel('Harga satuan'),
            TextFormField(
              controller: _hargaCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
              decoration: const InputDecoration(prefixText: 'Rp  '),
            ),
            const SizedBox(height: 26),

            FilledButton(
              onPressed: _simpan,
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(Icons.check_rounded, size: 20),
                  SizedBox(width: 8),
                  Text('Simpan Penjualan'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TotalCard extends StatelessWidget {
  final int total;
  final int jumlah;
  final int harga;

  const _TotalCard({required this.total, required this.jumlah, required this.harga});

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
          colors: <Color>[AppColors.mint.withAlpha(0x2E), AppColors.violet.withAlpha(0x1F)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Total penjualan', style: AppText.label.copyWith(color: AppColors.textSoft)),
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
            '$jumlah item × ${formatRupiah(harga)}',
            style: AppText.caption.copyWith(color: AppColors.mintLight),
          ),
        ],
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

class _CategoryTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryTile({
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
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.mint : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? AppColors.mint : AppColors.border),
        ),
        child: Column(
          children: <Widget>[
            Icon(icon, size: 22, color: selected ? AppColors.onAccent : AppColors.textSoft),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: selected ? AppColors.onAccent : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _StepButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceRaised,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          width: 56,
          height: 58,
          child: Icon(icon, color: AppColors.mintLight),
        ),
      ),
    );
  }
}
