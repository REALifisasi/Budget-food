import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:budget_food/resources/themes/app_theme_extension.dart';
import 'package:budget_food/resources/services/favorites_service.dart';

// ---------------------------------------------------------------------------
// Model
// ---------------------------------------------------------------------------

class _ResepResult {
  final String namaResep;
  final String kategori;
  final double totalHarga;
  final double sisaAnggaran;
  final Map<String, dynamic> komposisi;
  final Map<String, double> hargaBahan;

  const _ResepResult({
    required this.namaResep,
    required this.kategori,
    required this.totalHarga,
    required this.sisaAnggaran,
    required this.komposisi,
    required this.hargaBahan,
  });
}

// ---------------------------------------------------------------------------
// Main Widget
// ---------------------------------------------------------------------------

class SearchTab extends StatefulWidget {
  const SearchTab({super.key});

  @override
  State<SearchTab> createState() => _SearchTabState();
}

class _SearchTabState extends State<SearchTab> {
  static const _mealTimes = ['Sarapan', 'Makan Siang', 'Makan Malam', 'Cemilan'];
  static const double _budgetMin = 5000;
  static const double _budgetMax = 30000;
  static const int _budgetDivisions = 50;

  final _currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  String _selectedMealTime = 'Sarapan';
  double _budget = 15000;
  bool _isSearching = false;

  Map<String, double> _hargaBahan = {};
  List<Map<String, dynamic>> _resepList = [];
  List<_ResepResult> _results = [];
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _fetchInitialData();
  }

  Future<void> _fetchInitialData() async {
    try {
      final supabase = Supabase.instance.client;
      final results = await Future.wait([
        supabase.from('harga_bahan').select('nama_bahan, harga_per_gram'),
        supabase.from('resep').select('nama, kategori, bahan_komposisi'),
      ]);

      final hargaRows = results[0] as List<dynamic>;
      final resepRows = results[1] as List<dynamic>;

      if (mounted) {
        setState(() {
          _hargaBahan = {
            for (final r in hargaRows)
              (r['nama_bahan'] as String): (r['harga_per_gram'] as num).toDouble(),
          };
          _resepList = resepRows.cast<Map<String, dynamic>>();
          _loadError = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loadError = e.toString());
    }
  }

  Future<void> _doSearch() async {
    if (_isSearching) return;
    setState(() {
      _isSearching = true;
      _results = [];
    });

    await Future.delayed(const Duration(milliseconds: 300));

    final filtered = _resepList.where((r) {
      final kategori = (r['kategori'] as String?) ?? '';
      return kategori.toLowerCase() == _selectedMealTime.toLowerCase();
    }).toList();

    final computed = <_ResepResult>[];
    for (final resep in filtered) {
      final komposisi = resep['bahan_komposisi'] as Map<String, dynamic>? ?? {};
      double total = 0;
      final hargaBahan = <String, double>{};
      bool allFound = true;

      for (final entry in komposisi.entries) {
        final bahan = entry.key;
        final gram = (entry.value as num).toDouble();
        final hargaPerGram = _hargaBahan[bahan];
        // Skip resep jika ada bahan yang tidak ada di database harga
        if (hargaPerGram == null) {
          allFound = false;
          break;
        }
        final harga = gram * hargaPerGram;
        hargaBahan[bahan] = harga;
        total += harga;
      }

      // Hanya tampilkan jika semua bahan ditemukan DAN total <= budget user
      if (allFound && total <= _budget) {
        computed.add(_ResepResult(
          namaResep: resep['nama'] as String,
          kategori: resep['kategori'] as String? ?? '',
          totalHarga: total,
          sisaAnggaran: _budget - total,
          komposisi: komposisi,
          hargaBahan: hargaBahan,
        ));
      }
    }

    // Sort: paling mendekati budget (sisa anggaran terkecil) = rank 1
    computed.sort((a, b) => a.sisaAnggaran.compareTo(b.sisaAnggaran));

    if (mounted) setState(() => _isSearching = false);
    if (mounted) setState(() => _results = computed);
  }

  Future<void> _toggleFavorite(_ResepResult result) async {
    final svc = FavoritesService.instance;
    final already = await svc.isFavorite(result.namaResep);
    if (already) {
      await svc.remove(result.namaResep);
    } else {
      await svc.add(FavoriteRecipe(
        namaResep: result.namaResep,
        kategori: result.kategori,
        totalHarga: result.totalHarga,
        komposisi: result.komposisi,
        hargaBahan: result.hargaBahan,
      ));
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Scaffold(
      backgroundColor: colors.bgColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: _loadError != null
                  ? _buildErrorState(context)
                  : SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 20),
                          _buildMealTimeSection(context),
                          const SizedBox(height: 20),
                          _buildBudgetSection(context),
                          const SizedBox(height: 24),
                          _buildSearchButton(context),
                          if (_results.isNotEmpty) ...[
                            const SizedBox(height: 28),
                            _buildResultsSection(context),
                          ] else if (!_isSearching && _results.isEmpty) ...[
                            const SizedBox(height: 28),
                            _buildIdleState(context),
                          ],
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Cari Resep',
                style: GoogleFonts.inter(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                  letterSpacing: -0.5,
                ),
              ),
              Text(
                'Sesuaikan budget & waktu makan',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  color: colors.textSecondary,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: colors.primaryLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.restaurant_menu_rounded,
                color: colors.primaryColor, size: 20),
          ),
        ],
      ),
    );
  }

  Widget _buildMealTimeSection(BuildContext context) {
    final colors = context.appColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Waktu Makan',
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: colors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _mealTimes.map((time) {
            final isSelected = _selectedMealTime == time;
            return _PressableWidget(
              onTap: () => setState(() => _selectedMealTime = time),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                decoration: BoxDecoration(
                  color: isSelected ? colors.primaryColor : colors.cardColor,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: isSelected
                          ? colors.primaryColor.withOpacity(0.25)
                          : Colors.black.withOpacity(0.05),
                      blurRadius: isSelected ? 12 : 6,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Text(
                  time,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.white : colors.textSecondary,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildBudgetSection(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Anggaran',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: colors.textPrimary,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: colors.primaryLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _currencyFormat.format(_budget),
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: colors.primaryColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: colors.primaryColor,
              inactiveTrackColor: colors.borderColor,
              thumbColor: colors.primaryColor,
              overlayColor: colors.primaryColor.withOpacity(0.12),
              trackHeight: 4,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
            ),
            child: Slider(
              value: _budget,
              min: _budgetMin,
              max: _budgetMax,
              divisions: _budgetDivisions,
              onChanged: (v) => setState(() => _budget = v),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _currencyFormat.format(_budgetMin),
                style: GoogleFonts.inter(
                    fontSize: 11, color: colors.textSecondary),
              ),
              Text(
                _currencyFormat.format(_budgetMax),
                style: GoogleFonts.inter(
                    fontSize: 11, color: colors.textSecondary),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearchButton(BuildContext context) {
    final colors = context.appColors;
    return _PressableWidget(
      onTap: _doSearch,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: double.infinity,
        height: 52,
        decoration: BoxDecoration(
          color: _isSearching
              ? colors.primaryColor.withOpacity(0.7)
              : colors.primaryColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: colors.primaryColor.withOpacity(0.35),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (_isSearching)
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                    strokeWidth: 2.5, color: Colors.white),
              )
            else
              const Icon(Icons.search_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Text(
              _isSearching ? 'Mencari...' : 'Cari Resep',
              style: GoogleFonts.inter(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 15,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIdleState(BuildContext context) {
    final colors = context.appColors;
    return Center(
      child: Column(
        children: [
          const SizedBox(height: 16),
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: colors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Image.asset('assets/images/cutlery.png', width: 28, height: 28, color: colors.primaryColor),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Temukan resep terjangkau',
            style: GoogleFonts.inter(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Pilih waktu makan & atur budget\nlalu tekan Cari Resep',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 13,
              color: colors.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(BuildContext context) {
    final colors = context.appColors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.wifi_off_rounded, size: 48, color: colors.textSecondary),
            const SizedBox(height: 16),
            Text(
              'Gagal memuat data',
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Periksa koneksi internet kamu',
              style: GoogleFonts.inter(
                fontSize: 13,
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: 20),
            _PressableWidget(
              onTap: _fetchInitialData,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  color: colors.primaryColor,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: colors.primaryColor.withOpacity(0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.refresh_rounded,
                        color: Colors.white, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      'Coba Lagi',
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultsSection(BuildContext context) {
    final colors = context.appColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 3,
              height: 18,
              decoration: BoxDecoration(
                color: colors.primaryColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${_results.length} Resep Ditemukan',
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: colors.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ..._results.asMap().entries.map((entry) {
          final index = entry.key;
          final result = entry.value;
          return _ResultCard(
            result: result,
            rank: index + 1,
            currencyFormat: _currencyFormat,
            onFavorite: () => _toggleFavorite(result),
          );
        }),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Result Card
// ---------------------------------------------------------------------------

class _ResultCard extends StatefulWidget {
  final _ResepResult result;
  final int rank;
  final NumberFormat currencyFormat;
  final Future<void> Function() onFavorite;

  const _ResultCard({
    required this.result,
    required this.rank,
    required this.currencyFormat,
    required this.onFavorite,
  });

  @override
  State<_ResultCard> createState() => _ResultCardState();
}

class _ResultCardState extends State<_ResultCard>
    with SingleTickerProviderStateMixin {
  bool _isFav = false;
  late AnimationController _shinyCtrl;
  late Animation<double> _shinyAnim;

  @override
  void initState() {
    super.initState();
    _checkFav();
    // Shiny sweep animation — only runs for rank 1
    _shinyCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _shinyAnim = Tween<double>(begin: -1.5, end: 2.5).animate(
      CurvedAnimation(parent: _shinyCtrl, curve: Curves.easeInOut),
    );
    if (widget.rank == 1) {
      // Loop with a pause between sweeps
      Future.delayed(const Duration(milliseconds: 600), () {
        if (mounted) _shinyCtrl.repeat(reverse: false, period: const Duration(milliseconds: 2600));
      });
    }
  }

  @override
  void dispose() {
    _shinyCtrl.dispose();
    super.dispose();
  }

  Future<void> _checkFav() async {
    final fav =
        await FavoritesService.instance.isFavorite(widget.result.namaResep);
    if (mounted) setState(() => _isFav = fav);
  }

  void _showDetailSheet(BuildContext context) {
    final colors = context.appColors;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Container(
            decoration: BoxDecoration(
              color: colors.bgColor,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.10),
                  blurRadius: 24,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            padding: EdgeInsets.fromLTRB(
                20, 12, 20, MediaQuery.of(ctx).viewInsets.bottom + 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Drag handle
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colors.borderColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                // Header
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Icon
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: colors.primaryLight,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Image.asset('assets/images/cutlery.png', width: 24, height: 24, color: colors.primaryColor),
                    ),
                    const SizedBox(width: 12),
                    // Name + badges
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.result.namaResep,
                            style: GoogleFonts.inter(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: colors.primaryLight,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  widget.result.kategori,
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: colors.primaryColor,
                                  ),
                                ),
                              ),
                              if (widget.rank == 1) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: colors.primaryColor
                                        .withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.workspace_premium_rounded,
                                        size: 11,
                                        color: colors.primaryColor,
                                      ),
                                      const SizedBox(width: 3),
                                      Text(
                                        'Top Pick',
                                        style: GoogleFonts.inter(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: colors.primaryColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                    // Fav button
                    _PressableWidget(
                      onTap: () async {
                        await widget.onFavorite();
                        await _checkFav();
                        setSheetState(() {});
                      },
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: _isFav
                              ? colors.errorColor.withOpacity(0.12)
                              : colors.primaryLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Image.asset(
                          'assets/images/heart.png',
                          width: 20,
                          height: 20,
                          color: _isFav ? colors.errorColor : colors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                // Price summary row
                Row(
                  children: [
                    Expanded(
                      child: _SummaryTile(
                        label: 'Total Harga',
                        value: widget.currencyFormat
                            .format(widget.result.totalHarga),
                        color: colors.primaryColor,
                        bgColor: colors.primaryLight,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _SummaryTile(
                        label: 'Sisa Anggaran',
                        value: widget.currencyFormat
                            .format(widget.result.sisaAnggaran),
                        color: colors.successColor,
                        bgColor: colors.successColor.withOpacity(0.10),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                // Ingredients header
                Text(
                  'Bahan-bahan',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: colors.textSecondary,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 10),
                // Ingredients list
                ...widget.result.komposisi.entries.map((e) {
                  final harga = widget.result.hargaBahan[e.key] ?? 0;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: colors.primaryColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${e.key} (${e.value}g)',
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                        Text(
                          widget.currencyFormat.format(harga),
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          );
        },
      ),
    ).then((_) => _checkFav());
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final isTopPick = widget.rank == 1;

    final cardContent = Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: colors.cardColor,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: isTopPick
                ? colors.primaryColor.withOpacity(0.18)
                : Colors.black.withOpacity(0.05),
            blurRadius: isTopPick ? 20 : 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          children: [
            // Card content
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  // Rank badge
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: isTopPick ? colors.primaryColor : colors.primaryLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: isTopPick
                          ? Icon(Icons.workspace_premium_rounded,
                              color: Colors.white, size: 20)
                          : Text(
                              '${widget.rank}',
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: colors.primaryColor,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Name + category
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                widget.result.namaResep,
                                style: GoogleFonts.inter(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: colors.textPrimary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (isTopPick)
                              Container(
                                margin: const EdgeInsets.only(left: 6),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: colors.primaryLight,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'Top Pick',
                                  style: GoogleFonts.inter(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: colors.primaryColor,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          widget.result.kategori,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Price + arrow
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        widget.currencyFormat.format(widget.result.totalHarga),
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: colors.primaryColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Icon(Icons.chevron_right_rounded,
                          color: colors.textSecondary, size: 18),
                    ],
                  ),
                ],
              ),
            ),
            // Shiny sweep overlay for top pick
            if (isTopPick)
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _shinyAnim,
                  builder: (_, __) {
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: CustomPaint(
                        painter: _ShinePainter(_shinyAnim.value),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );

    return _PressableWidget(
      onTap: () => _showDetailSheet(context),
      child: cardContent,
    );
  }
}

// ---------------------------------------------------------------------------
// Shiny sweep painter for top pick card
// ---------------------------------------------------------------------------

class _ShinePainter extends CustomPainter {
  final double progress;
  _ShinePainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    // Only draw when sweep is within visible range
    if (progress < -1.0 || progress > 2.0) return;

    final sweepX = size.width * progress;
    final sweepWidth = size.width * 0.45;

    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          Colors.white.withOpacity(0.0),
          Colors.white.withOpacity(0.18),
          Colors.white.withOpacity(0.28),
          Colors.white.withOpacity(0.18),
          Colors.white.withOpacity(0.0),
        ],
        stops: const [0.0, 0.3, 0.5, 0.7, 1.0],
      ).createShader(Rect.fromLTWH(
        sweepX - sweepWidth / 2,
        0,
        sweepWidth,
        size.height,
      ));

    canvas.drawRect(
      Rect.fromLTWH(sweepX - sweepWidth / 2, 0, sweepWidth, size.height),
      paint,
    );
  }

  @override
  bool shouldRepaint(_ShinePainter old) => old.progress != progress;
}

// ---------------------------------------------------------------------------
// Summary tile helper
// ---------------------------------------------------------------------------

class _SummaryTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final Color bgColor;

  const _SummaryTile({
    required this.label,
    required this.value,
    required this.color,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 11,
              color: color.withOpacity(0.7),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Reusable pressable widget
// ---------------------------------------------------------------------------

class _PressableWidget extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;

  const _PressableWidget({required this.child, required this.onTap});

  @override
  State<_PressableWidget> createState() => _PressableWidgetState();
}

class _PressableWidgetState extends State<_PressableWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 100));
    _scale = Tween<double>(begin: 1.0, end: 0.95)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _ctrl.forward(),
      onTapUp: (_) {
        _ctrl.reverse();
        widget.onTap();
      },
      onTapCancel: () => _ctrl.reverse(),
      child: ScaleTransition(scale: _scale, child: widget.child),
    );
  }
}
