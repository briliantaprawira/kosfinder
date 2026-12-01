import 'package:flutter/foundation.dart';

import '../models/kos.dart';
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

  /// Memuat daftar kos. Juga dipakai untuk "Coba lagi".
  Future<void> load() async {
    _status = KosStatus.loading;
    _errorMessage = null;
    notifyListeners();
    try {
      _items = await _repository.fetchAll();
      _status = _items.isEmpty ? KosStatus.empty : KosStatus.data;
    } on AppException catch (e) {
      _items = const [];
      _errorMessage = e.message;
      _status = KosStatus.error;
    } catch (_) {
      _items = const [];
      _errorMessage = 'Terjadi kesalahan. Coba lagi.';
      _status = KosStatus.error;
    }
    notifyListeners();
  }
}

