import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/kos.dart';
import '../models/kos_filter.dart';

class AppException implements Exception {
  final String message;
  const AppException(this.message);

  @override
  String toString() => message;
}

/// Klien data: mengembalikan baris JSON tabel `kos`. Bisa diganti fake di test.
/// [areaPattern] berisi pola `ilike` (mis. `%singaraja%`), null = semua.
typedef KosFetcher = Future<List<Map<String, dynamic>>> Function(
    {String? areaPattern});

/// Seperti [KosFetcher] tetapi dengan [filter] (dipakai saat filter tidak kosong).
typedef FilteredKosFetcher = Future<List<Map<String, dynamic>>> Function(
    {String? areaPattern, required KosFilter filter});

class KosRepository {
  final KosFetcher _fetcher;
  final FilteredKosFetcher _filteredFetcher;

  KosRepository({KosFetcher? fetcher, FilteredKosFetcher? filteredFetcher})
      : _fetcher = fetcher ?? _defaultFetcher,
        _filteredFetcher = filteredFetcher ?? _defaultFilteredFetcher;

  static Future<List<Map<String, dynamic>>> _defaultFetcher(
          {String? areaPattern}) =>
      _defaultFilteredFetcher(areaPattern: areaPattern, filter: KosFilter.empty);

  static Future<List<Map<String, dynamic>>> _defaultFilteredFetcher(
      {String? areaPattern, required KosFilter filter}) async {
    var query = Supabase.instance.client.from('kos').select();
    if (areaPattern != null) {
      query = query.ilike('area', areaPattern);
    }
    if (filter.minHarga != null) query = query.gte('harga', filter.minHarga!);
    if (filter.maxHarga != null) query = query.lte('harga', filter.maxHarga!);
    if (filter.fasilitas.isNotEmpty) {
      query = query.contains('fasilitas', filter.fasilitas);
    }
    final rows = await query.order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  /// Pola `ilike` untuk [area]; null bila kosong/spasi saja (= semua).
  static String? areaPatternOf(String? area) {
    final a = area?.trim() ?? '';
    return a.isEmpty ? null : '%$a%';
  }

  Future<List<Kos>> fetchAll({String? area, KosFilter? filter}) async {
    final f = filter ?? KosFilter.empty;
    if (!f.valid) {
      throw const AppException('Filter harga tidak valid.');
    }
    try {
      final pattern = areaPatternOf(area);
      final rows = f.isEmpty
          ? await _fetcher(areaPattern: pattern)
          : await _filteredFetcher(areaPattern: pattern, filter: f);
      return rows.map(Kos.fromJson).toList();
    } on SocketException {
      throw const AppException(
          'Tidak dapat terhubung ke internet. Periksa koneksi Anda.');
    } on TimeoutException {
      throw const AppException('Koneksi terlalu lama. Coba lagi.');
    } on HttpException {
      throw const AppException(
          'Tidak dapat terhubung ke server. Coba lagi.');
    } on PostgrestException {
      throw const AppException('Terjadi kesalahan pada server. Coba lagi.');
    } catch (_) {
      throw const AppException('Terjadi kesalahan. Coba lagi.');
    }
  }
}
