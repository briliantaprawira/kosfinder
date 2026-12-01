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

/// Mengambil satu baris kos berdasarkan id; null bila tidak ada.
typedef KosByIdFetcher = Future<Map<String, dynamic>?> Function(String id);

/// Mengambil baris kos milik pemilik berdasarkan [ownerId].
typedef KosByOwnerFetcher = Future<List<Map<String, dynamic>>> Function(
    String ownerId);

/// Mengembalikan id user yang sedang login; null bila belum login.
typedef CurrentUserIdGetter = String? Function();

/// Menyisipkan satu baris kos (tanpa `owner_id`) dan mengembalikan baris hasil DB.
typedef KosInserter = Future<Map<String, dynamic>> Function(
    Map<String, dynamic> payload);

/// Memperbarui satu baris kos berdasarkan [id] dan mengembalikan baris hasil DB.
typedef KosUpdater = Future<Map<String, dynamic>> Function(
    String id, Map<String, dynamic> payload);

/// Menghapus satu baris kos berdasarkan [id].
typedef KosDeleter = Future<void> Function(String id);

class KosRepository {
  final KosFetcher _fetcher;
  final FilteredKosFetcher _filteredFetcher;
  final KosByIdFetcher _byIdFetcher;
  final KosByOwnerFetcher _byOwnerFetcher;
  final CurrentUserIdGetter _currentUserId;
  final KosInserter _inserter;
  final KosUpdater _updater;
  final KosDeleter _deleter;

  KosRepository(
      {KosFetcher? fetcher,
      FilteredKosFetcher? filteredFetcher,
      KosByIdFetcher? byIdFetcher,
      KosByOwnerFetcher? byOwnerFetcher,
      CurrentUserIdGetter? currentUserId,
      KosInserter? inserter,
      KosUpdater? updater,
      KosDeleter? deleter})
      : _fetcher = fetcher ?? _defaultFetcher,
        _filteredFetcher = filteredFetcher ?? _defaultFilteredFetcher,
        _byIdFetcher = byIdFetcher ?? _defaultByIdFetcher,
        _byOwnerFetcher = byOwnerFetcher ?? _defaultByOwnerFetcher,
        _currentUserId = currentUserId ?? _defaultCurrentUserId,
        _inserter = inserter ?? _defaultInserter,
        _updater = updater ?? _defaultUpdater,
        _deleter = deleter ?? _defaultDeleter;

  static String? _defaultCurrentUserId() =>
      Supabase.instance.client.auth.currentUser?.id;

  String? get currentUserId => _currentUserId();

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

  static Future<Map<String, dynamic>?> _defaultByIdFetcher(String id) async {
    return await Supabase.instance.client
        .from('kos')
        .select()
        .eq('id', id)
        .maybeSingle();
  }

  static Future<List<Map<String, dynamic>>> _defaultByOwnerFetcher(
      String ownerId) async {
    final rows = await Supabase.instance.client
        .from('kos')
        .select()
        .eq('owner_id', ownerId)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  static Future<Map<String, dynamic>> _defaultInserter(
      Map<String, dynamic> payload) async {
    final row = await Supabase.instance.client
        .from('kos')
        .insert(payload)
        .select()
        .single();
    return Map<String, dynamic>.from(row);
  }

  static Future<Map<String, dynamic>> _defaultUpdater(
      String id, Map<String, dynamic> payload) async {
    final row = await Supabase.instance.client
        .from('kos')
        .update(payload)
        .eq('id', id)
        .select()
        .single();
    return Map<String, dynamic>.from(row);
  }

  static Future<void> _defaultDeleter(String id) async {
    await Supabase.instance.client.from('kos').delete().eq('id', id);
  }

  static Map<String, dynamic> _buildPayload(Kos kos) {
    final deskripsiTrimmed = kos.deskripsi?.trim();
    return Map<String, dynamic>.from(kos.toJson())
      ..remove('id')
      ..remove('owner_id')
      ..remove('created_at')
      ..['nama'] = kos.nama.trim()
      ..['area'] = kos.area.trim()
      ..['kontak'] = kos.kontak.trim()
      ..['deskripsi'] =
          (deskripsiTrimmed == null || deskripsiTrimmed.isEmpty)
              ? null
              : deskripsiTrimmed
      ..['fasilitas'] = List<String>.from(kos.fasilitas);
  }

  /// Menambah kos baru tanpa mengirim `owner_id` dari klien (diisi default DB).
  Future<Kos> insert(Kos kos) async {
    final payload = _buildPayload(kos);
    try {
      final row = await _inserter(payload);
      return Kos.fromJson(row);
    } catch (e) {
      throw _translate(e);
    }
  }

  /// Memperbarui data kos berdasarkan [kos.id] tanpa mengubah `id`, `owner_id`, atau `created_at`.
  Future<Kos> update(Kos kos) async {
    final id = kos.id.trim();
    if (id.isEmpty) {
      throw const AppException('ID kos tidak valid.');
    }
    final payload = _buildPayload(kos);
    try {
      final row = await _updater(id, payload);
      return Kos.fromJson(row);
    } catch (e) {
      throw _translate(e);
    }
  }

  /// Menghapus satu kos berdasarkan [id].
  Future<void> delete(String id) async {
    final trimmedId = id.trim();
    if (trimmedId.isEmpty) {
      throw const AppException('ID kos tidak valid.');
    }
    try {
      await _deleter(trimmedId);
    } catch (e) {
      throw _translate(e);
    }
  }

  /// Mengambil daftar kos milik pemilik (default: user yang sedang login).
  Future<List<Kos>> fetchByOwner({String? ownerId}) async {
    final uid = (ownerId ?? _currentUserId())?.trim() ?? '';
    if (uid.isEmpty) {
      throw const AppException('Sesi tidak ditemukan. Silakan masuk kembali.');
    }
    try {
      final rows = await _byOwnerFetcher(uid);
      return rows.map(Kos.fromJson).where((k) => k.ownerId == uid).toList();
    } catch (e) {
      throw _translate(e);
    }
  }

  /// Mengambil satu kos; null bila tidak ada (mis. sudah dihapus).
  Future<Kos?> fetchById(String id) async {
    try {
      final row = await _byIdFetcher(id);
      return row == null ? null : Kos.fromJson(row);
    } catch (e) {
      throw _translate(e);
    }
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
    } catch (e) {
      throw _translate(e);
    }
  }

  static bool isNetworkError(Object e) {
    if (e is SocketException || e is HandshakeException) return true;
    final msg = e.toString().toLowerCase();
    return msg.contains('socketexception') ||
        msg.contains('clientexception') ||
        msg.contains('failed host lookup') ||
        msg.contains('network is unreachable') ||
        msg.contains('connection refused') ||
        msg.contains('connection closed') ||
        msg.contains('handshakeexception');
  }

  static AppException _translate(Object e) {
    if (e is AppException) return e;
    if (isNetworkError(e)) {
      return const AppException(
          'Tidak dapat terhubung ke internet. Periksa koneksi Anda.');
    }
    if (e is TimeoutException) {
      return const AppException('Koneksi terlalu lama. Coba lagi.');
    }
    if (e is HttpException) {
      return const AppException('Tidak dapat terhubung ke server. Coba lagi.');
    }
    if (e is PostgrestException) {
      return const AppException('Terjadi kesalahan pada server. Coba lagi.');
    }
    return const AppException('Terjadi kesalahan. Coba lagi.');
  }
}
