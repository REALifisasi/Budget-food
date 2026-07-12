import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nylo_framework/nylo_framework.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:budget_food/resources/themes/app_theme_extension.dart';

// ---------------------------------------------------------------------------
// Model
// ---------------------------------------------------------------------------

class ResepResult {
  final String namaResep;
  final double totalHarga;
  final double sisaAnggaran;
  final Map<String, dynamic> komposisi;
  final Map<String, double> hargaBahan;

  const ResepResult({
    required this.namaResep,
    required this.totalHarga,
    required this.sisaAnggaran,
    required this.komposisi,
    required this.hargaBahan,
  });
}

// ---------------------------------------------------------------------------
// Page
// ---------------------------------------------------------------------------

class BudgetFoodPage extends NyStatefulWidget {
  static RouteView path = ("/budget-food", (_) => BudgetFoodPage());

  BudgetFoodPage({super.key}) : super(child: () => _BudgetFoodPageState());
}

class _BudgetFoodPageState extends NyPage<BudgetFoodPage> {
  String _selectedMealTime = 'Sarapan';
  double _budget = 15000;
  bool _isSearching = false;

  Map<String, double> _hargaBahan = {};
  List<Map<String, dynamic>> _resepList = [];
  List<ResepResult> _results = [];
  String? _loadError;

  static const List<String> _mealTimes = [
    'Sarapan',
    'Makan Siang',
    'Makan Malam',
    'Cemilan',
  ];

  static const double _budgetMin = 5000;
  static const double _budgetMax = 50000;
  static const int _budgetDivisions = 45;
  static const double _tolerance = 1500;

  final _currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  @override
  get init => () async {
        await _fetchInitialData();
      };

  @override
  LoadingStyle get loadingStyle => LoadingStyle.none();

  Future<void> _fetchInitialData() async {
    try {
      final supabase = Supabase.instance.client;
      final results = await Future.wait([
        supabase.from('harga_bahan').select('nama_bahan, harga_per_gram'),
        supabase.from('resep').select('nama, kategori, bahan_komposisi'),
      ]);

      final hargaRows = results[0] as List<dynamic>;
      final resepRows = results[1] as List<dynamic>;

      setState(() {
        _hargaBahan = {
          for (final row in hargaRows)
            (row['nama_bahan'] as String):
                (row['harga_per_gram'] as num).toDouble(),
        };
        _resepList = resepRows.cast<Map<String, dynamic>>();
        _loadError = null;
      });
    } catch (e) {
      setState(() => _loadError = e.toString());
    }
  }

  void _onSearch() {
    if (_isSearching) return;
    setState(() {
      _isSearching = true;
      _results = [];
    });

    final lowerBound = _budget - _tolerance;
    final upperBound = _budget;
    final List<ResepResult> matched = [];

    for (final resep in _resepList) {
      final kategori = resep['kategori'] as String? ?? '';
      if (kategori != _selectedMealTime) continue;

      final dynamic komposisiRaw = resep['bahan_komposisi'];
      if (komposisiRaw == null) continue;

      final komposisi = komposisiRaw as Map<String, dynamic>;
      double totalHarga = 0;
      bool allFound = true;

      for (final entry in komposisi.entries) {
        final hargaPerGram = _hargaBahan[entry.key];
        if (hargaPerGram == null) {
          allFound = false;
          break;
        }
        totalHarga += (entry.value as num).toDouble() * hargaPerGram;
      }

      if (!allFound) continue;
      if (totalHarga <= lowerBound || totalHarga > upperBound) continue;

      matched.add(ResepResult(
        namaResep: resep['nama'] as String? ?? '-',
        totalHarga: totalHarga,
        sisaAnggaran: _budget - totalHarga,
        komposisi: komposisi,
        hargaBahan: _hargaBahan,
      ));
    }

    matched.sort((a, b) => a.sisaAnggaran.compareTo(b.sisaAnggaran));

    setState(() {
      _results = matched;
      _isSearching = false;
    });
  }

  @override
  Widget view(BuildContext context) {
    final colors = context.appColors;
    final isDark = context.isDark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: colors.bgColor,
        appBar: _buildAppBar(context, colors),
        body: _loadError != null
            ? _buildErrorState(context, colors)
            : SafeArea(
                top: false,
                child: Column(
                  children: [
                    _buildFilterSection(context, colors),
                    Expanded(child: _buildResultsList(context, colors)),
                  ],
                ),
              ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(
      BuildContext context, AppThemeColors colors) {
    return AppBar(
      backgroundColor: colors.bgColor,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      automaticallyImplyLeading: true,
      leading: IconButton(
        icon: Icon(Icons.arrow_back_ios_new_rounded,
            color: colors.textPrimary, size: 18),
        onPressed: () => Navigator.of(context).pop(),
      ),
      title: Text(
        'Cari Resep',
        style: GoogleFonts.inter(
          color: colors.textPrimary,
          fontWeight: FontWeight.w700,
          fontSize: 18,
          letterSpacing: -0.3,
        ),
      ),
      centerTitle: false,
    );
  }

  Widget _buildFilterSection(BuildContext context, AppThemeColors colors) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Waktu Makan',
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          _buildDropdown(context, colors),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Anggaran',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: colors.textSecondary,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: colors.primaryLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _currencyFormat.format(_budget),
                  style: GoogleFonts.inter(
                    color: colors.primaryColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: colors.primaryColor,
              inactiveTrackColor: colors.borderColor,
              thumbColor: colors.primaryColor,
              overlayColor: colors.primaryColor.withOpacity(0.12),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
              trackHeight: 4,
            ),
            child: Slider(
              value: _budget,
              min: _budgetMin,
              max: _budgetMax,
              divisions: _budgetDivisions,
              onChanged: (val) => setState(() => _budget = val),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(_currencyFormat.format(_budgetMin),
                    style: GoogleFonts.inter(
                        fontSize: 11, color: colors.textSecondary)),
                Text(_currencyFormat.format(_budgetMax),
                    style: GoogleFonts.inter(
                        fontSize: 11, color: colors.textSecondary)),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _buildSearchButton(context, colors),
        ],
      ),
    );
  }

  Widget _buildDropdown(BuildContext context, AppThemeColors colors) {
    return DropdownButtonFormField<String>(
      value: _selectedMealTime,
      dropdownColor: colors.cardColor,
      icon: Icon(Icons.keyboard_arrow_down_rounded,
          color: colors.primaryColor),
      style: GoogleFonts.inter(
        color: colors.textPrimary,
        fontWeight: FontWeight.w500,
        fontSize: 14,
      ),
      decoration: InputDecoration(
        filled: true,
        fillColor: colors.bgColor,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colors.borderColor, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colors.borderColor, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colors.primaryColor, width: 1.5),
        ),
      ),
      items: _mealTimes
          .map((t) => DropdownMenuItem(
                value: t,
                child: Text(t,
                    style: GoogleFonts.inter(
                        color: colors.textPrimary, fontSize: 14)),
              ))
          .toList(),
      onChanged: (val) {
        if (val != null) setState(() => _selectedMealTime = val);
      },
    );
  }

  Widget _buildSearchButton(BuildContext context, AppThemeColors colors) {
    final bool disabled = _hargaBahan.isEmpty || _isSearching;
    return _PressableWidget(
      onTap: disabled ? () {} : _onSearch,
      child: AnimatedOpacity(
        opacity: disabled ? 0.5 : 1.0,
        duration: const Duration(milliseconds: 200),
        child: Container(
          width: double.infinity,
          height: 52,
          decoration: BoxDecoration(
            color: colors.primaryColor,
            borderRadius: BorderRadius.circular(14),
            boxShadow: disabled
                ? null
                : [
                    BoxShadow(
                      color: colors.primaryColor.withOpacity(0.35),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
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
                const Icon(Icons.search_rounded,
                    color: Colors.white, size: 20),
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
      ),
    );
  }

  Widget _buildResultsList(BuildContext context, AppThemeColors colors) {
    if (_hargaBahan.isEmpty && _loadError == null) {
      return Center(
          child: CircularProgressIndicator(
              color: colors.primaryColor, strokeWidth: 2.5));
    }

    if (_results.isEmpty && !_isSearching) {
      return _buildEmptyState(context, colors);
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      itemCount: _results.length,
      itemBuilder: (ctx, index) =>
          _buildRecipeCard(ctx, colors, _results[index], index),
    );
  }

  void _showIngredientDetail(BuildContext context, ResepResult item) {
    final colors = context.appColors;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        final entries = item.komposisi.entries.toList();
        return Container(
          decoration: BoxDecoration(
            color: colors.bgColor,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(24)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 20,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.namaResep,
                          style: GoogleFonts.inter(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: colors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${entries.length} bahan',
                          style: GoogleFonts.inter(
                              fontSize: 13, color: colors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: colors.primaryLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _currencyFormat.format(item.totalHarga),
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
              Divider(color: colors.borderColor, height: 1),
              const SizedBox(height: 12),
              // Header row
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: colors.primaryLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Text('Bahan',
                          style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: colors.textSecondary)),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text('Volume',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: colors.textSecondary)),
                    ),
                    Expanded(
                      flex: 3,
                      child: Text('Subtotal',
                          textAlign: TextAlign.end,
                          style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: colors.textSecondary)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              ...entries.map((e) {
                final gram = (e.value as num).toDouble();
                final hargaPerGram = item.hargaBahan[e.key] ?? 0;
                final subtotal = gram * hargaPerGram;
                final namaFormatted = e.key[0].toUpperCase() +
                    e.key.substring(1).replaceAll('_', ' ');
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Text(namaFormatted,
                            style: GoogleFonts.inter(
                                fontSize: 13, color: colors.textPrimary)),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text('${gram.toInt()}g',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.inter(
                                fontSize: 13, color: colors.textSecondary)),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(_currencyFormat.format(subtotal),
                            textAlign: TextAlign.end,
                            style: GoogleFonts.inter(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: colors.textPrimary)),
                      ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Total',
                        style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: colors.textPrimary)),
                    Text(
                      _currencyFormat.format(item.totalHarga),
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: colors.primaryColor,
                      ),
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

  Widget _buildRecipeCard(
      BuildContext context, AppThemeColors colors, ResepResult item, int index) {
    final isTopPick = index == 0;
    return _PressableWidget(
      onTap: () => _showIngredientDetail(context, item),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: colors.cardColor,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: isTopPick
                  ? colors.primaryColor.withOpacity(0.12)
                  : Colors.black.withOpacity(0.05),
              blurRadius: isTopPick ? 16 : 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Rank badge
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isTopPick
                      ? colors.primaryColor
                      : colors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: isTopPick
                      ? Image.asset('assets/images/cutlery.png', width: 16, height: 16, color: Colors.white)
                      : Text(
                          '${index + 1}',
                          style: GoogleFonts.inter(
                            color: colors.primaryColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 14),
              // Recipe info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            item.namaResep,
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                        if (isTopPick) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: colors.primaryLight,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Top Pick',
                              style: GoogleFonts.inter(
                                color: colors.primaryColor,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.payments_outlined,
                            size: 13, color: colors.primaryColor),
                        const SizedBox(width: 5),
                        Text(
                          'Total: ',
                          style: GoogleFonts.inter(
                              fontSize: 12, color: colors.textSecondary),
                        ),
                        Text(
                          _currencyFormat.format(item.totalHarga),
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: colors.primaryColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Icon(Icons.savings_outlined,
                            size: 13, color: colors.successColor),
                        const SizedBox(width: 5),
                        Text(
                          'Sisa: ',
                          style: GoogleFonts.inter(
                              fontSize: 12, color: colors.textSecondary),
                        ),
                        Text(
                          _currencyFormat.format(item.sisaAnggaran),
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: colors.successColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, AppThemeColors colors) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: colors.primaryLight,
                shape: BoxShape.circle,
              ),
                child: Center(
                child: Image.asset('assets/images/cutlery.png', width: 32, height: 32, color: colors.textSecondary),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Yuk cari resep sesuai budget kamu!',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: colors.textPrimary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Pilih waktu makan & atur anggaranmu',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                  fontSize: 13, color: colors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, AppThemeColors colors) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.wifi_off_rounded,
                size: 52, color: colors.textSecondary),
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
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                  fontSize: 13, color: colors.textSecondary),
            ),
            const SizedBox(height: 24),
            _PressableWidget(
              onTap: () async {
                setState(() => _loadError = null);
                await _fetchInitialData();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  color: colors.primaryColor,
                  borderRadius: BorderRadius.circular(14),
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
