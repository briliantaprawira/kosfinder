import 'package:flutter/foundation.dart';

import '../repositories/auth_repository.dart';
import '../repositories/kos_repository.dart' show AppException;

enum AuthStatus { loggedOut, loggedIn }

class AuthProvider extends ChangeNotifier {
  final AuthRepository _repository;

  AuthProvider(this._repository)
      : _status = _repository.isLoggedIn
            ? AuthStatus.loggedIn
            : AuthStatus.loggedOut,
        _email = _repository.currentEmail;

  AuthStatus _status;
  String? _email;
  String? _errorMessage;
  bool _busy = false;

  AuthStatus get status => _status;
  bool get isLoggedIn => _status == AuthStatus.loggedIn;
  String? get email => _email;
  String? get errorMessage => _errorMessage;
  bool get busy => _busy;

  Future<bool> login(String email, String password) =>
      _auth(() => _repository.signIn(email, password));

  Future<bool> daftar(String email, String password) =>
      _auth(() => _repository.signUp(email, password));

  Future<bool> _auth(Future<void> Function() action) async {
    _busy = true;
    _errorMessage = null;
    notifyListeners();
    var ok = false;
    try {
      await action();
      _email = _repository.currentEmail;
      _status = _repository.isLoggedIn
          ? AuthStatus.loggedIn
          : AuthStatus.loggedOut;
      ok = _status == AuthStatus.loggedIn;
    } on AppException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan. Coba lagi.';
    }
    _busy = false;
    notifyListeners();
    return ok;
  }

  /// Selalu keluar secara lokal, walau jaringan gagal.
  Future<void> logout() async {
    _busy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _repository.signOut();
    } catch (_) {
      // Diabaikan: sesi lokal tetap dihapus.
    }
    _status = AuthStatus.loggedOut;
    _email = null;
    _busy = false;
    notifyListeners();
  }
}

