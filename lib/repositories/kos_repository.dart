import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/kos.dart';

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

class KosRepository {
  final KosFetcher _fetcher;

  KosRepository({KosFetcher? fetcher}) : _fetcher = fetcher ?? _defaultFetcher;

  static Future<List<Map<String, dynamic>>> _defaultFetcher(
      {String? areaPattern}) async {
    var query = Supabase.instance.client.from('kos').select();
    if (areaPattern != null) {
      query = query.ilike('area', areaPattern);
    }
    final rows = await query.order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  /// Pola `ilike` untuk [area]; null bila kosong/spasi saja (= semua).
  static String? areaPatternOf(String? area) {
    final a = area?.trim() ?? '';
    return a.isEmpty ? null : '%$a%';
  }

  Future<List<Kos>> fetchAll({String? area}) async {
    try {
      final rows = await _fetcher(areaPattern: areaPatternOf(area));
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
