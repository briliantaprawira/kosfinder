import 'package:flutter/foundation.dart';

import '../models/kos.dart';
import '../models/kos_filter.dart';
import '../repositories/kos_repository.dart';

enum KosStatus { loading, data, empty, error }

class KosProvider extends ChangeNotifier {
  final KosRepository _repository;

  KosProvider(this._repository);

  KosStatus _status = KosStatus.loading;
  List<Kos> _items = const [];
  String? _errorMessage;

  KosStatus get status => _status;
  List<Kos> get items => _items;
  String? get errorMessage => _errorMessage;

  String _area = '';
  String get area => _area;

  /// Mengatur kata kunci area lalu memuat ulang. Kosong = semua kos.
  Future<void> setArea(String area) {
    _area = area;
    return load();
  }

  KosFilter _filter = KosFilter.empty;
  KosFilter get filter => _filter;

  /// Mengatur filter lalu memuat ulang. Filter tidak valid tidak dijalankan.
  Future<void> setFilter(KosFilter filter) {
    if (!filter.valid) return Future.value();
    _filter = filter;
    return load();
  }

  KosStatus _detailStatus = KosStatus.loading;
  Kos? _detail;
  String? _detailError;

  /// Status detail: loading, data (ada), empty (tidak tersedia), error.
  KosStatus get detailStatus => _detailStatus;
  Kos? get detail => _detail;
  String? get detailError => _detailError;

  /// Memuat detail satu kos. Juga dipakai untuk "Coba lagi".
  Future<void> loadDetail(String id) async {
    _detailStatus = KosStatus.loading;
    _detail = null;
    _detailError = null;
    notifyListeners();
    try {
      _detail = await _repository.fetchById(id);
      _detailStatus = _detail == null ? KosStatus.empty : KosStatus.data;
    } on AppException catch (e) {
      _detailError = e.message;
      _detailStatus = KosStatus.error;
    } catch (_) {
      _detailError = 'Terjadi kesalahan. Coba lagi.';
      _detailStatus = KosStatus.error;
    }
    notifyListeners();
  }

  int _loadSeq = 0;

  /// Memuat daftar kos. Juga dipakai untuk "Coba lagi".
  Future<void> load() async {
    final seq = ++_loadSeq;
    _status = KosStatus.loading;
    _errorMessage = null;
    notifyListeners();
    try {
      final items = await _repository.fetchAll(area: _area, filter: _filter);
      if (seq != _loadSeq) return;
      _items = items;
      _status = _items.isEmpty ? KosStatus.empty : KosStatus.data;
    } on AppException catch (e) {
      if (seq != _loadSeq) return;
      _items = const [];
      _errorMessage = e.message;
      _status = KosStatus.error;
    } catch (_) {
      if (seq != _loadSeq) return;
      _items = const [];
      _errorMessage = 'Terjadi kesalahan. Coba lagi.';
      _status = KosStatus.error;
    }
    notifyListeners();
  }
}

