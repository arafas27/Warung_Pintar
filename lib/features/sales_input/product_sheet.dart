import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../core/constants.dart';
import '../../core/thousands_formatter.dart';
import '../../data/sales_models.dart';
import '../../data/sales_store.dart';
import '../../shared/widgets/category_icons.dart';
import '../../shared/widgets/rp_prefix.dart';

/// Lembar bawah untuk menambah / mengubah / menghapus barang di katalog.
/// Mengembalikan barang yang disimpan (null jika batal atau dihapus).
Future<Product?> showProductSheet(BuildContext context, {Product? product}) {
  return showModalBottomSheet<Product>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surfaceStrong,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (BuildContext ctx) => _ProductSheet(product: product),
  );
}

class _ProductSheet extends StatefulWidget {
  final Product? product;

  const _ProductSheet({this.product});

  @override
  State<_ProductSheet> createState() => _ProductSheetState();
}

class _ProductSheetState extends State<_ProductSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _priceCtrl;
  late String _category;
  String? _error;

  bool get _isEdit => widget.product != null;

  @override
  void initState() {
    super.initState();
    final Product? p = widget.product;
    _nameCtrl = TextEditingController(text: p?.name ?? '');
    _priceCtrl = TextEditingController(
      text: p == null ? '' : formatThousands(p.price),
    );
    _category = p?.category ?? kCategories.first;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final String name = _nameCtrl.text.trim();
    final int price = parseThousands(_priceCtrl.text);
    if (name.isEmpty) {
      setState(() => _error = 'Nama barang wajib diisi');
      return;
    }
    if (price <= 0) {
      setState(() => _error = 'Harga harus lebih dari 0');
      return;
    }
    final SalesStore store = SalesStore.instance;
    final Product saved;
    if (_isEdit) {
      saved = widget.product!.copyWith(
        name: name,
        category: _category,
        price: price,
      );
      await store.updateProduct(saved);
    } else {
      saved = await store.addProduct(
        name: name,
        category: _category,
        price: price,
      );
    }
    if (mounted) Navigator.of(context).pop(saved);
  }

  Future<void> _delete() async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceStrong,
        title: const Text('Hapus barang?'),
        content: Text(
          '"${widget.product!.name}" dihapus dari daftar barang. '
          'Catatan penjualan lama tidak ikut terhapus.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Hapus',
              style: TextStyle(color: AppColors.coral),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await SalesStore.instance.deleteProduct(widget.product!.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
            Text(_isEdit ? 'Ubah barang' : 'Barang baru', style: AppText.h3),
            const SizedBox(height: 16),
            TextField(
              controller: _nameCtrl,
              autofocus: !_isEdit,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: 'Nama barang, mis. Nasi goreng',
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final String c in kCategories)
                  ChoiceChip(
                    avatar: Icon(
                      categoryIcon(c),
                      size: 16,
                      color: _category == c
                          ? AppColors.onAccent
                          : AppColors.textSoft,
                    ),
                    label: Text(c),
                    selected: _category == c,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _category = c),
                    labelStyle: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: _category == c
                          ? AppColors.onAccent
                          : AppColors.textSoft,
                    ),
                    selectedColor: AppColors.mint,
                    backgroundColor: AppColors.surface,
                    side: BorderSide(
                      color: _category == c ? AppColors.mint : AppColors.border,
                    ),
                    shape: const StadiumBorder(),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _priceCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: const <ThousandsFormatter>[ThousandsFormatter()],
              decoration: const InputDecoration(
                prefixIcon: RpPrefix(),
                hintText: 'Harga jual',
              ),
            ),
            if (_error != null) ...<Widget>[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: const TextStyle(color: AppColors.coral, fontSize: 12.5),
              ),
            ],
            const SizedBox(height: 18),
            FilledButton(onPressed: _save, child: const Text('Simpan Barang')),
            if (_isEdit) ...<Widget>[
              const SizedBox(height: 8),
              TextButton(
                onPressed: _delete,
                child: const Text(
                  'Hapus barang',
                  style: TextStyle(color: AppColors.coral),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
