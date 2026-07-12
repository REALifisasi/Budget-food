import 'package:flutter/material.dart';
import 'dart:async';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:budget_food/resources/themes/app_theme_extension.dart';
import 'package:budget_food/resources/services/favorites_service.dart';
import 'package:budget_food/resources/services/theme_service.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => HomeTabState();
}

class HomeTabState extends State<HomeTab> {
  void reload() => _loadRecents();

  final _currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  List<FavoriteRecipe> _recentFavorites = [];
  String _timeString = '';
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _loadRecents();
    _timeString = DateFormat('HH:mm:ss').format(DateTime.now());
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _timeString = DateFormat('HH:mm:ss').format(DateTime.now()));
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadRecents() async {
    final favs = await FavoritesService.instance.getAll();
    if (mounted) {
      setState(() => _recentFavorites = favs.reversed.take(5).toList());
    }
  }

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour >= 4 && hour < 11) return 'Selamat Pagi';
    if (hour >= 11 && hour < 15) return 'Selamat Siang';
    if (hour >= 15 && hour < 18) return 'Selamat Sore';
    return 'Selamat Malam';
  }

  String get _greetingEmoji {
    final hour = DateTime.now().hour;
    if (hour >= 4 && hour < 11) return 'sun';
    if (hour >= 11 && hour < 15) return 'sun';
    if (hour >= 15 && hour < 18) return 'sun';
    return 'moon';
  }

  Widget _greetingIcon(Color color) {
    final asset = _greetingEmoji == 'sun'
        ? 'assets/images/sun.png'
        : 'assets/images/moon.png';
    return Image.asset(asset, width: 18, height: 18, color: color);
  }

  Widget _mealTimeIcon(double size) {
    final meal = _mealTimeSuggestion;
    final asset = (meal == 'Makan Siang' || meal == 'Cemilan')
        ? 'assets/images/bento.png'
        : 'assets/images/cutlery.png';
    return Image.asset(asset, width: size, height: size, color: Colors.white);
  }

  String get _mealTimeSuggestion {
    final hour = DateTime.now().hour;
    if (hour >= 4 && hour < 10) return 'Sarapan';
    if (hour >= 10 && hour < 15) return 'Makan Siang';
    if (hour >= 15 && hour < 17) return 'Cemilan';
    return 'Makan Malam';
  }

  String get _mealTimeEmoji {
    switch (_mealTimeSuggestion) {
      case 'Sarapan': return '🍳';
      case 'Makan Siang': return '🍱';
      case 'Cemilan': return '🍪';
      default: return '🌙';
    }
  }

  String get _mealTimeDesc {
    switch (_mealTimeSuggestion) {
      case 'Sarapan': return 'Waktunya sarapan! Mulai hari dengan energi penuh.';
      case 'Makan Siang': return 'Sudah lapar? Yuk cari menu makan siang!';
      case 'Cemilan': return 'Waktu santai, cocok untuk cemilan ringan.';
      default: return 'Saatnya makan malam, istirahat yang baik.';
    }
  }

  String _formatDate() {
    return DateFormat('EEEE, d MMMM', 'id_ID').format(DateTime.now());
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Scaffold(
      backgroundColor: colors.bgColor,
      body: SafeArea(
        child: RefreshIndicator(
          color: colors.primaryColor,
          onRefresh: _loadRecents,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(context),
                const SizedBox(height: 20),
                _buildMealTimeCard(context),
                const SizedBox(height: 28),
                _buildRecentSection(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final colors = context.appColors;
    final isDark = context.isDark;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Date chip
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: colors.primaryLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _formatDate(),
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: colors.primaryColor,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              // Greeting + emoji
              Row(
                children: [
                  _greetingIcon(colors.textSecondary),
                  const SizedBox(width: 6),
                  Text(
                    _greeting,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: colors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Budget Food',
                style: GoogleFonts.inter(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                  letterSpacing: -0.5,
                  height: 1.1,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        // Right side controls
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // Clock
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: colors.cardColor,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                _timeString,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: colors.primaryColor,
                  letterSpacing: 0.5,
                ),
              ),
            ),
            const SizedBox(height: 8),
            // Dark mode toggle
            _PressableWidget(
              onTap: () => ThemeService.instance.toggle(),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: colors.cardColor,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.06),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Image.asset(
                  isDark ? 'assets/images/sun.png' : 'assets/images/moon.png',
                  width: 18,
                  height: 18,
                  color: colors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMealTimeCard(BuildContext context) {
    final colors = context.appColors;
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final iconSize = (w * 0.13).clamp(36.0, 56.0);
        final titleSize = (w * 0.065).clamp(18.0, 26.0);
        final descSize = (w * 0.030).clamp(11.0, 13.0);
        return Container(
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                colors.primaryColor,
                colors.primaryColor.withOpacity(0.8),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: colors.primaryColor.withOpacity(0.3),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          padding: const EdgeInsets.all(20),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.25),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'SEKARANG WAKTUNYA',
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _mealTimeSuggestion,
                      style: GoogleFonts.inter(
                        fontSize: titleSize,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: -0.3,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _mealTimeDesc,
                      style: GoogleFonts.inter(
                        fontSize: descSize,
                        color: Colors.white.withOpacity(0.85),
                        fontWeight: FontWeight.w400,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _mealTimeIcon(iconSize),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRecentSection(BuildContext context) {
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
              'Favorit Terakhir',
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: colors.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.only(left: 11),
          child: Text(
            'Resep yang kamu simpan',
            style: GoogleFonts.inter(
              fontSize: 12,
              color: colors.textSecondary,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (_recentFavorites.isEmpty)
          _buildEmptyFavorites(context)
        else
          ...(_recentFavorites.map((r) => _buildRecentCard(context, r))),
      ],
    );
  }

  Widget _buildEmptyFavorites(BuildContext context) {
    final colors = context.appColors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 24),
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
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: colors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Image(image: AssetImage('assets/images/heart.png'), width: 28, height: 28, color: colors.primaryColor),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Belum ada favorit',
            style: GoogleFonts.inter(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Cari resep dan tekan ikon hati untuk menyimpan',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 13,
              color: colors.textSecondary,
              fontWeight: FontWeight.w400,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentCard(BuildContext context, FavoriteRecipe recipe) {
    final colors = context.appColors;
    return _PressableWidget(
      onTap: () {},
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: colors.cardColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            // Left accent + icon
            Container(
              width: 56,
              height: 64,
              decoration: BoxDecoration(
                color: colors.primaryLight,
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(16),
                ),
              ),
              child: Center(
                child: Image.asset('assets/images/cutlery.png', width: 16, height: 16, color: colors.primaryColor),
              ),
            ),
            const SizedBox(width: 12),
            // Content
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      recipe.namaResep,
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: colors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      recipe.kategori,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: colors.textSecondary,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Price badge
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: colors.primaryLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _currencyFormat.format(recipe.totalHarga),
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: colors.primaryColor,
                  ),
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
// Reusable pressable widget with scale animation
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
