import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../data/review_models.dart';
import '../../data/review_store.dart';
import '../../data/reviews_api.dart';
import '../../shared/widgets/section_card.dart';
import '../../shared/widgets/star_row.dart';
import 'google_result_screen.dart';

/// Mode "Google Review" di tab Sentimen: cari warung → Ambil → pratinjau →
/// Analisis Semua. Hasil baru masuk Riwayat saat pengguna menekan Simpan.
class GoogleReviewsPanel extends StatefulWidget {
  const GoogleReviewsPanel({super.key});

  @override
  State<GoogleReviewsPanel> createState() => _GoogleReviewsPanelState();
}

class _GoogleReviewsPanelState extends State<GoogleReviewsPanel> {
  final ReviewStore _store = ReviewStore.instance;
  late final TextEditingController _query = TextEditingController(
    text: _store.place?.name ?? '',
  );

  List<PlaceInfo>? _results;
  bool _searching = false;
  String? _searchError;
  bool _analyzing = false;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  static String _rangeLabel(int? d) => switch (d) {
    30 => '30 hari',
    90 => '90 hari',
    180 => '6 bulan',
    365 => '1 tahun',
    _ => 'Semua',
  };

  static String _seconds(double s) => s.toStringAsFixed(1).replaceAll('.', ',');

  Future<void> _ambil() async {
    final String q = _query.text.trim();
    if (q.length < 2 || _searching || _store.busy) return;
    FocusScope.of(context).unfocus();

    // Nama sama dengan tempat yang sudah dipilih: langsung ambil ulang.
    final PlaceInfo? saved = _store.place;
    if (saved != null && saved.name.toLowerCase() == q.toLowerCase()) {
      setState(() => _results = null);
      await _store.fetch(saved);
      return;
    }

    setState(() {
      _searching = true;
      _searchError = null;
      _results = null;
    });
    try {
      final List<PlaceInfo> found = await _store.api.searchPlaces(q);
      if (!mounted) return;
      if (found.length == 1) {
        await _pick(found.first);
      } else {
        setState(() => _results = found);
      }
    } on ReviewsApiException catch (e) {
      if (!mounted) return;
      setState(() => _searchError = e.message);
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _pick(PlaceInfo p) async {
    setState(() {
      _results = null;
      _query.text = p.name;
    });
    await _store.fetch(p);
  }

  Future<void> _analisis() async {
    if (_analyzing) return;
    setState(() => _analyzing = true);
    final List<GoogleReview> hasil = await _store.analyzeFetched();
    if (!mounted) return;
    setState(() => _analyzing = false);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GoogleResultScreen(
          reviews: hasil,
          placeName: _store.place?.name ?? '',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (BuildContext context, Widget? _) {
        if (!_store.api.isConfigured) return const _NotConfigured();
        final bool busy = _store.busy || _searching;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    controller: _query,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _ambil(),
                    onChanged: (_) => setState(() {}),
                    style: AppText.body.copyWith(
                      color: AppColors.textPrimary,
                      fontSize: 15,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'Nama warung, kota',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton(
                  onPressed: busy || _query.text.trim().length < 2
                      ? null
                      : _ambil,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(92, 54),
                  ),
                  child: Text(busy ? '...' : 'Ambil'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text('Rentang', style: AppText.label),
                for (final int? d in ReviewStore.rangeOptions)
                  ChoiceChip(
                    label: Text(_rangeLabel(d)),
                    selected: _store.rangeDays == d,
                    onSelected: busy ? null : (_) => _store.setRange(d),
                  ),
              ],
            ),
            if (_searchError != null) ...<Widget>[
              const SizedBox(height: 12),
              _Note(
                message: _searchError!,
                color: AppColors.coral,
                bg: AppColors.coralBg,
              ),
            ],
            if (_store.error != null) ...<Widget>[
              const SizedBox(height: 12),
              _Note(
                message: _store.error!,
                color: AppColors.coral,
                bg: AppColors.coralBg,
              ),
            ],
            if (_results != null) ..._buildResults(),
            if (_store.busy && !_searching) _buildProgress(),
            if (!_store.busy && _store.hasFetched) ..._buildPreview(),
          ],
        );
      },
    );
  }

  List<Widget> _buildResults() {
    final List<PlaceInfo> r = _results!;
    return <Widget>[
      const SizedBox(height: 14),
      if (r.isEmpty)
        Text(
          'Tidak ada tempat yang cocok. Coba tambahkan nama kota.',
          style: AppText.bodySecondary,
        )
      else ...<Widget>[
        Text('Pilih tempat', style: AppText.label),
        const SizedBox(height: 8),
        for (final PlaceInfo p in r)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SectionCard(
              radius: 18,
              padding: const EdgeInsets.all(14),
              onTap: () => _pick(p),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(p.name, style: AppText.listTitle),
                        if (p.address.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 2),
                          Text(
                            p.address,
                            style: AppText.caption,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (p.rating != null) ...<Widget>[
                    const SizedBox(width: 10),
                    const Icon(
                      Icons.star_rounded,
                      size: 16,
                      color: AppColors.amber,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      p.rating!.toStringAsFixed(1).replaceAll('.', ','),
                      style: AppText.labelStrong,
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    ];
  }

  Widget _buildProgress() {
    final int n = _store.fetched.length;
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.mintBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.mint.withAlpha(0x55)),
        ),
        child: Row(
          children: <Widget>[
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.mint,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                n == 0
                    ? 'Mengambil ulasan...'
                    : 'Mengambil ulasan... $n terambil',
                style: AppText.bodySecondary.copyWith(
                  color: AppColors.mint,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildPreview() {
    final List<RawReview> all = _store.fetched;
    final int n = all.length;
    return <Widget>[
      const SizedBox(height: 14),
      if (n == 0)
        _Note(
          message: 'Tidak ada ulasan bertulisan dalam rentang ini. Coba rentang yang lebih lebar.',
          color: AppColors.amber,
          bg: AppColors.amberBg,
        )
      else
        _Note(
          message:
              '$n ulasan diambil via SerpApi (${_seconds(_store.fetchSeconds!)} dtk)',
          color: AppColors.mint,
          bg: AppColors.mintBg,
          dot: true,
        ),
      if (n > 0) ...<Widget>[
        const SizedBox(height: 16),
        Text('Pratinjau Ulasan Terambil', style: AppText.label),
        const SizedBox(height: 8),
        for (final RawReview r in all.take(3))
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
                          r.author.isEmpty ? 'Pengguna Google' : r.author,
                          style: AppText.listTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (r.stars != null) StarRow(stars: r.stars!),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '"${r.text}"',
                    style: AppText.body,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        if (n > 3)
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 4),
            child: Text('+ ${n - 3} ulasan lainnya', style: AppText.caption),
          ),
        const SizedBox(height: 10),
        FilledButton(
          onPressed: _analyzing ? null : _analisis,
          child: Text(
            _analyzing ? 'Menganalisis...' : 'Analisis Semua ($n Ulasan)',
          ),
        ),
      ],
    ];
  }
}

class _Note extends StatelessWidget {
  final String message;
  final Color color;
  final Color bg;
  final bool dot;

  const _Note({
    required this.message,
    required this.color,
    required this.bg,
    this.dot = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withAlpha(0x55)),
      ),
      child: Row(
        children: <Widget>[
          if (dot)
            Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.only(right: 10),
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            )
          else
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Icon(Icons.info_outline_rounded, size: 18, color: color),
            ),
          Expanded(
            child: Text(
              message,
              style: AppText.bodySecondary.copyWith(
                color: dot ? color : AppColors.textSoft,
                fontWeight: dot ? FontWeight.w600 : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NotConfigured extends StatelessWidget {
  const _NotConfigured();

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Backend belum terhubung', style: AppText.h3),
          const SizedBox(height: 8),
          Text(
            'Fitur ini memerlukan server perantara agar API key SerpApi tidak tersimpan di aplikasi. '
            'Deploy folder backend/ ke Vercel, lalu build aplikasi dengan '
            '--dart-define=REVIEWS_API_URL=<alamat server>. Langkahnya ada di backend/README.md.',
            style: AppText.body,
          ),
        ],
      ),
    );
  }
}
