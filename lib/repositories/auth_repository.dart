import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'kos_repository.dart' show AppException, KosRepository;

/// Klien auth tipis; bisa diganti fake di test.
abstract class AuthGateway {
  Future<void> signUp(String email, String password);
  Future<void> signIn(String email, String password);
  Future<void> signOut();

  /// Email sesi saat ini; null bila belum login.
  String? get currentEmail;
}

class SupabaseAuthGateway implements AuthGateway {
  GoTrueClient get _auth => Supabase.instance.client.auth;

  @override
  Future<void> signUp(String email, String password) =>
      _auth.signUp(email: email, password: password);

  @override
  Future<void> signIn(String email, String password) =>
      _auth.signInWithPassword(email: email, password: password);

  @override
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (_) {
      try {
        await _auth.signOut(scope: SignOutScope.local);
      } catch (_) {}
      rethrow;
    }
  }

  @override
  String? get currentEmail => _auth.currentSession?.user.email;
}

class AuthRepository {
  final AuthGateway _gateway;

  AuthRepository({AuthGateway? gateway})
      : _gateway = gateway ?? SupabaseAuthGateway();

  String? get currentEmail => _gateway.currentEmail;
  bool get isLoggedIn => _gateway.currentEmail != null;

  Future<void> signUp(String email, String password) =>
      _run(() => _gateway.signUp(email.trim(), password));

  Future<void> signIn(String email, String password) =>
      _run(() => _gateway.signIn(email.trim(), password));

  Future<void> signOut() => _run(_gateway.signOut);

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      throw translate(e);
    }
  }

  static AppException translate(Object e) {
    if (e is AppException) return e;
    if (e is AuthException) {
      final code = e.code ?? '';
      final msg = e.message.toLowerCase();
      if (code == 'user_already_exists' ||
          code == 'email_exists' ||
          msg.contains('already registered') ||
          msg.contains('already been registered')) {
        return const AppException('Email sudah terdaftar.');
      }
      if (code == 'invalid_credentials' ||
          msg.contains('invalid login credentials')) {
        return const AppException('Email atau password salah.');
      }
      if (e is AuthRetryableFetchException) {
        return const AppException(
            'Tidak dapat terhubung ke internet. Periksa koneksi Anda.');
      }
      return const AppException('Terjadi kesalahan. Coba lagi.');
    }
    if (KosRepository.isNetworkError(e) || e is HttpException) {
      return const AppException(
          'Tidak dapat terhubung ke internet. Periksa koneksi Anda.');
    }
    if (e is TimeoutException) {
      return const AppException('Koneksi terlalu lama. Coba lagi.');
    }
    return const AppException('Terjadi kesalahan. Coba lagi.');
  }
}

