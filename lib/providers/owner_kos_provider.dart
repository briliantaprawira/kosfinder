import 'package:flutter/foundation.dart';

import '../models/kos.dart';
import '../repositories/kos_repository.dart';
import 'kos_provider.dart' show KosStatus;

class OwnerKosProvider extends ChangeNotifier {
  final KosRepository _repository;

  OwnerKosProvider(this._repository);

  KosStatus _status = KosStatus.loading;
  List<Kos> _items = const [];
  String? _errorMessage;
  bool _submitting = false;
  String? _submitError;
  String? _currentOwnerId;

  KosStatus get status => _status;
  List<Kos> get items => _items;
  String? get errorMessage => _errorMessage;
  bool get submitting => _submitting;
  String? get submitError => _submitError;
  String? get currentOwnerId => _currentOwnerId ?? _repository.currentUserId;

  bool isOwnedByCurrentUser(Kos kos) {
    final uid = currentOwnerId?.trim() ?? '';
    return uid.isNotEmpty && kos.ownerId == uid;
  }

  /// Memuat daftar kos milik pemilik yang sedang login. Juga dipakai untuk "Coba lagi".
  Future<void> load({String? ownerId}) async {
    _status = KosStatus.loading;
    _errorMessage = null;
    notifyListeners();
    try {
      _currentOwnerId = (ownerId ?? _repository.currentUserId)?.trim();
      _items = await _repository.fetchByOwner(ownerId: ownerId);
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

  /// Menambah kos baru milik pemilik. Mengembalikan true bila berhasil.
  Future<bool> add(Kos kos) async {
    if (_submitting) return false;
    _submitting = true;
    _submitError = null;
    notifyListeners();
    try {
      final created = await _repository.insert(kos);
      _items = [created, ..._items];
      _status = KosStatus.data;
      _submitting = false;
      notifyListeners();
      return true;
    } on AppException catch (e) {
      _submitError = e.message;
      _submitting = false;
      notifyListeners();
      return false;
    } catch (_) {
      _submitError = 'Terjadi kesalahan. Coba lagi.';
      _submitting = false;
      notifyListeners();
      return false;
    }
  }

  /// Memperbarui data kos milik pemilik. Mengembalikan true bila berhasil.
  /// Data lama tetap utuh bila gagal.
  Future<bool> update(Kos kos) async {
    if (_submitting) return false;
    _submitting = true;
    _submitError = null;
    notifyListeners();
    try {
      final updated = await _repository.update(kos);
      _items = _items
          .map((item) => item.id == updated.id ? updated : item)
          .toList();
      _submitting = false;
      notifyListeners();
      return true;
    } on AppException catch (e) {
      _submitError = e.message;
      _submitting = false;
      notifyListeners();
      return false;
    } catch (_) {
      _submitError = 'Terjadi kesalahan. Coba lagi.';
      _submitting = false;
      notifyListeners();
      return false;
    }
  }

  /// Menghapus kos milik pemilik berdasarkan [id]. Mengembalikan true bila berhasil.
  /// Daftar kos tetap utuh bila gagal.
  Future<bool> delete(String id) async {
    if (_submitting) return false;
    _submitting = true;
    _submitError = null;
    notifyListeners();
    try {
      await _repository.delete(id);
      _items = _items.where((item) => item.id != id).toList();
      _status = _items.isEmpty ? KosStatus.empty : KosStatus.data;
      _submitting = false;
      notifyListeners();
      return true;
    } on AppException catch (e) {
      _submitError = e.message;
      _submitting = false;
      notifyListeners();
      return false;
    } catch (_) {
      _submitError = 'Terjadi kesalahan. Coba lagi.';
      _submitting = false;
      notifyListeners();
      return false;
    }
  }
}

