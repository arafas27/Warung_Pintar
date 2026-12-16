import 'package:flutter/material.dart';
import '../../app/theme.dart';
import '../../app/shop_state.dart';
import '../../data/reminder_service.dart';
import '../../data/sales_store.dart';
import '../../data/review_store.dart';
import '../../shared/widgets/glow_background.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return GlowBackground(
      child: ListenableBuilder(
        listenable: ShopState.instance,
        builder: (BuildContext context, _) {
          final shop = ShopState.instance;
          final recordedDays = SalesStore.instance.recordedDays;
          final savedReviews = ReviewStore.instance.history.length;

          return Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
                onPressed: () => Navigator.pop(context),
              ),
              title: const Text('Profil warung', style: TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w600)),
              centerTitle: true,
            ),
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: <Widget>[
                  const SizedBox(height: 10),
                  Center(
                    child: Stack(
                      children: <Widget>[
                        Container(
                          width: 88,
                          height: 88,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: AppColors.ringGradient,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            shop.shopInitials,
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: GestureDetector(
                            onTap: () => _showEditDialog(context),
                            child: Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: AppColors.surfaceStrong,
                                shape: BoxShape.circle,
                                border: Border.all(color: AppColors.mint, width: 1.5),
                              ),
                              child: const Icon(Icons.edit_rounded, size: 16, color: AppColors.mint),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(shop.shopName, style: AppText.h2),
                  const SizedBox(height: 4),
                  Text(
                    shop.city.isEmpty ? shop.category : '${shop.category} • ${shop.city}',
                    style: AppText.bodySecondary,
                  ),
                  const SizedBox(height: 28),

                  Row(
                    children: <Widget>[
                      Expanded(
                        child: _StatCard(
                          title: 'Hari tercatat',
                          value: recordedDays.toString(),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: _StatCard(
                          title: 'Ulasan tersimpan',
                          value: savedReviews.toString(),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surfaceStrong,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: <Widget>[
                        _MenuItem(
                          icon: Icons.storefront_rounded,
                          title: 'Ubah nama dan jenis usaha',
                          onTap: () => _showEditDialog(context),
                        ),
                        const Divider(height: 1, color: AppColors.border, indent: 16, endIndent: 16),
                        _MenuItem(
                          icon: Icons.location_on_rounded,
                          title: 'Alamat warung',
                          onTap: () => _showAddressDialog(context),
                        ),
                        const Divider(height: 1, color: AppColors.border, indent: 16, endIndent: 16),
                        _MenuSwitchItem(
                          icon: Icons.notifications_active_rounded,
                          title: 'Pengingat catat penjualan',
                          subtitle: 'Setiap pukul $kReminderHour.00',
                          value: shop.reminderEnabled,
                          onChanged: (val) => _setReminder(context, val),
                        ),
                        const Divider(height: 1, color: AppColors.border, indent: 16, endIndent: 16),
                        _MenuItem(
                          icon: Icons.info_outline_rounded,
                          title: 'Tentang aplikasi',
                          onTap: () => _showAboutDialog(context),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),

                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.danger),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(26),
                        ),
                      ),
                      onPressed: () => _confirmDeleteData(context),
                      child: const Text('Hapus semua data', style: TextStyle(color: AppColors.danger, fontSize: 16, fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _setReminder(BuildContext context, bool value) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final ReminderService reminder = ReminderService.instance;
    if (await reminder.setEnabled(value)) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          reminder.isSupported
              ? 'Izin notifikasi ditolak. Aktifkan lewat pengaturan HP.'
              : 'Pengingat hanya tersedia di aplikasi Android.',
        ),
      ),
    );
  }

  void _showEditDialog(BuildContext context) {
    final shop = ShopState.instance;
    final nameController = TextEditingController(text: shop.shopName);
    String cat = shop.category;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceStrong,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Ubah Profil Warung', style: TextStyle(color: AppColors.textPrimary)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Nama warung', style: TextStyle(color: AppColors.textSoft, fontSize: 13)),
            const SizedBox(height: 6),
            TextField(
              controller: nameController,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: InputDecoration(
                filled: true,
                fillColor: AppColors.surfaceRaised,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Jenis usaha', style: TextStyle(color: AppColors.textSoft, fontSize: 13)),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              initialValue: cat,
              dropdownColor: AppColors.surfaceStrong,
              style: const TextStyle(color: AppColors.textPrimary),
              items: ['Makanan', 'Minuman', 'Kelontong'].map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
              onChanged: (val) { if (val != null) cat = val; },
              decoration: InputDecoration(
                filled: true,
                fillColor: AppColors.surfaceRaised,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.mint, foregroundColor: AppColors.onAccent),
            onPressed: () {
              shop.updateProfile(name: nameController.text.trim(), cat: cat, address: shop.city);
              Navigator.pop(ctx);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _showAddressDialog(BuildContext context) {
    final shop = ShopState.instance;
    final cityController = TextEditingController(text: shop.city);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceStrong,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Alamat Warung', style: TextStyle(color: AppColors.textPrimary)),
        content: TextField(
          controller: cityController,
          style: const TextStyle(color: AppColors.textPrimary),
          decoration: InputDecoration(
            hintText: 'Contoh: Malang',
            hintStyle: const TextStyle(color: AppColors.textSecondary),
            filled: true,
            fillColor: AppColors.surfaceRaised,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal', style: TextStyle(color: AppColors.textSecondary))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.mint, foregroundColor: AppColors.onAccent),
            onPressed: () {
              shop.updateProfile(name: shop.shopName, cat: shop.category, address: cityController.text.trim());
              Navigator.pop(ctx);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'WarungPandai',
      applicationVersion: '1.0.0',
      applicationLegalese: '© 2026 WarungPandai',
      children: const [
        Padding(
          padding: EdgeInsets.only(top: 15),
          child: Text('Aplikasi cerdas untuk pencatatan penjualan dan analisis ulasan warung Anda.'),
        ),
        Padding(
          padding: EdgeInsets.only(top: 18, bottom: 8),
          child: Text(
            'Dibuat oleh Kelompok 3, TI-3A\nPoliteknik Negeri Malang',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: Text('Nama anggota:'),
        ),
        _Anggota('Ahmad Putra Fajar Shodiq', '244107020130'),
        _Anggota('Qruzeeta Prasna Umeri Al Jawy', '244107020084'),
        _Anggota('Geraldi Akmal Syandana', '244107020165'),
        _Anggota('Mochamad Yunan Helmy Affandi', '244107020101'),
      ],
    );
  }

  void _confirmDeleteData(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceStrong,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Hapus Semua Data?', style: TextStyle(color: AppColors.danger)),
        content: const Text('Tindakan ini akan menghapus seluruh data penjualan dan ulasan secara permanen.', style: TextStyle(color: AppColors.textSoft)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal', style: TextStyle(color: AppColors.textSecondary))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger, foregroundColor: Colors.white),
            onPressed: () {
              SalesStore.instance.clearAll();
              ReviewStore.instance.clearHistory();
              ShopState.instance.markDataCleared();
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Semua data berhasil dihapus.')));
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;

  const _StatCard({required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceStrong,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(title, style: AppText.bodySecondary),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: AppColors.mintLight,
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _MenuItem({required this.icon, required this.title, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: <Widget>[
            Icon(icon, color: AppColors.textSoft, size: 22),
            const SizedBox(width: 14),
            Expanded(child: Text(title, style: const TextStyle(color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w500))),
            const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary, size: 20),
          ],
        ),
      ),
    );
  }
}

class _MenuSwitchItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _MenuSwitchItem({required this.icon, required this.title, required this.subtitle, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: <Widget>[
          Icon(icon, color: AppColors.textSoft, size: 22),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: const TextStyle(color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w500)),
                Text(subtitle, style: AppText.caption),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: AppColors.mint,
            activeTrackColor: AppColors.mintBg,
          ),
        ],
      ),
    );
  }
}

class _Anggota extends StatelessWidget {
  final String nama;
  final String nim;

  const _Anggota(this.nama, this.nim);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(nama),
          Text(nim, style: AppText.caption),
        ],
      ),
    );
  }
}
