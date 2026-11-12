import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../data/static_data.dart';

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
        content: Text(message),
        backgroundColor: AppColors.danger,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Input Penjualan', style: AppText.h1),
            const SizedBox(height: 6),
            Text('Catat penjualan harian untuk memperbarui prediksi.', style: AppText.bodySecondary),
            const SizedBox(height: 22),

            // Tanggal
            Text('Tanggal', style: AppText.label),
            const SizedBox(height: 8),
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: _pilihTanggal,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.neutralSoft),
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(child: Text(formatTanggalPanjang(_tanggal), style: AppText.value)),
                    const Icon(Icons.calendar_today_outlined, size: 18, color: AppColors.textSecondary),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Kategori (chip, mengikuti desain)
            Text('Kategori produk', style: AppText.label),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final String kategori in kCategories)
                  ChoiceChip(
                    label: Text(kategori),
                    selected: _kategori == kategori,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _kategori = kategori),
                    labelStyle: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: _kategori == kategori ? Colors.white : AppColors.textPrimary,
                    ),
                    selectedColor: AppColors.primary,
                    backgroundColor: AppColors.surface,
                    side: BorderSide(
                      color: _kategori == kategori ? AppColors.primary : AppColors.neutralSoft,
                    ),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                  ),
              ],
            ),
            const SizedBox(height: 22),

            // Jumlah
            Text('Jumlah terjual', style: AppText.label),
            const SizedBox(height: 8),
            TextFormField(
              controller: _jumlahCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
              style: AppText.value,
              decoration: const InputDecoration(suffixText: 'item'),
            ),
            const SizedBox(height: 20),

            // Harga
            Text('Harga satuan', style: AppText.label),
            const SizedBox(height: 8),
            TextFormField(
              controller: _hargaCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
              style: AppText.value,
              decoration: const InputDecoration(prefixText: 'Rp '),
            ),
            const SizedBox(height: 22),

            // Total
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.greenSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: <Widget>[
                  const Expanded(
                    child: Text('Total penjualan', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.primary)),
                  ),
                  Text(formatRupiah(_total), style: AppText.amountForm),
                ],
              ),
            ),
            const SizedBox(height: 24),

            FilledButton(
              onPressed: _simpan,
              child: const Text('Simpan Penjualan'),
            ),
          ],
        ),
      ),
    );
  }
}
