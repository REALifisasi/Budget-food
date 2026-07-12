import 'dart:convert';
import 'package:nylo_framework/nylo_framework.dart';

// ---------------------------------------------------------------------------
// Model favorit yang disimpan
// ---------------------------------------------------------------------------

class FavoriteRecipe {
  final String namaResep;
  final String kategori;
  final double totalHarga;
  final Map<String, dynamic> komposisi;
  final Map<String, double> hargaBahan;

  const FavoriteRecipe({
    required this.namaResep,
    required this.kategori,
    required this.totalHarga,
    required this.komposisi,
    required this.hargaBahan,
  });

  Map<String, dynamic> toJson() => {
        'namaResep': namaResep,
        'kategori': kategori,
        'totalHarga': totalHarga,
        'komposisi': komposisi,
        'hargaBahan': hargaBahan,
      };

  factory FavoriteRecipe.fromJson(Map<String, dynamic> json) => FavoriteRecipe(
        namaResep: json['namaResep'] as String,
        kategori: json['kategori'] as String,
        totalHarga: (json['totalHarga'] as num).toDouble(),
        komposisi: (json['komposisi'] as Map<String, dynamic>),
        hargaBahan: (json['hargaBahan'] as Map<String, dynamic>)
            .map((k, v) => MapEntry(k, (v as num).toDouble())),
      );
}

// ---------------------------------------------------------------------------
// Service
// ---------------------------------------------------------------------------

class FavoritesService {
  static const _storageKey = 'favorites_v1';

  FavoritesService._();
  static final FavoritesService instance = FavoritesService._();

  Future<List<FavoriteRecipe>> getAll() async {
    try {
      final raw = await NyStorage.read<String>(_storageKey);
      if (raw == null || raw.isEmpty) return [];
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => FavoriteRecipe.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<bool> isFavorite(String namaResep) async {
    final all = await getAll();
    return all.any((r) => r.namaResep == namaResep);
  }

  Future<void> add(FavoriteRecipe recipe) async {
    final all = await getAll();
    if (all.any((r) => r.namaResep == recipe.namaResep)) return;
    all.add(recipe);
    await _save(all);
  }

  Future<void> remove(String namaResep) async {
    final all = await getAll();
    all.removeWhere((r) => r.namaResep == namaResep);
    await _save(all);
  }

  Future<void> toggle(FavoriteRecipe recipe) async {
    if (await isFavorite(recipe.namaResep)) {
      await remove(recipe.namaResep);
    } else {
      await add(recipe);
    }
  }

  Future<void> _save(List<FavoriteRecipe> list) async {
    final encoded = jsonEncode(list.map((r) => r.toJson()).toList());
    await NyStorage.save(_storageKey, encoded);
  }
}
