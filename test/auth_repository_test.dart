import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FakeGateway implements AuthGateway {
  Object? error;
  String? email;

  @override
  String? get currentEmail => email;

  @override
  Future<void> signUp(String e, String p) async {
    if (error != null) throw error!;
    email = e;
  }

  @override
  Future<void> signIn(String e, String p) async {
    if (error != null) throw error!;
    email = e;
  }

  @override
  Future<void> signOut() async {
    if (error != null) throw error!;
    email = null;
  }
}

void main() {
  late FakeGateway gw;
  late AuthRepository repo;

  setUp(() {
    gw = FakeGateway();
    repo = AuthRepository(gateway: gw);
  });

  Future<String> msgOf(Future<void> Function() f) async {
    try {
      await f();
    } on AppException catch (e) {
      return e.message;
    }
    return 'tidak error';
  }

  test('signIn sukses menyimpan sesi, signOut menghapus', () async {
    expect(repo.isLoggedIn, false);
    await repo.signIn(' a@b.com ', 'secret1');
    expect(repo.currentEmail, 'a@b.com');
    expect(repo.isLoggedIn, true);
    await repo.signOut();
    expect(repo.isLoggedIn, false);
  });

  test('signUp sukses', () async {
    await repo.signUp('a@b.com', 'secret1');
    expect(repo.currentEmail, 'a@b.com');
  });

  test('email sudah terdaftar', () async {
    gw.error = const AuthApiException('User already registered',
        statusCode: '422', code: 'user_already_exists');
    expect(await msgOf(() => repo.signUp('a@b.com', 'secret1')),
        'Email sudah terdaftar.');
  });

  test('email atau password salah', () async {
    gw.error = const AuthApiException('Invalid login credentials',
        statusCode: '400', code: 'invalid_credentials');
    expect(await msgOf(() => repo.signIn('a@b.com', 'salah12')),
        'Email atau password salah.');
  });

  test('error jaringan', () async {
    gw.error = const SocketException('offline');
    expect(await msgOf(() => repo.signIn('a@b.com', 'secret1')),
        'Tidak dapat terhubung ke internet. Periksa koneksi Anda.');
    gw.error = AuthRetryableFetchException(message: 'x');
    expect(await msgOf(() => repo.signOut()),
        'Tidak dapat terhubung ke internet. Periksa koneksi Anda.');
    gw.error = Exception(
        'ClientException with SocketException: Failed host lookup');
    expect(await msgOf(() => repo.signIn('a@b.com', 'secret1')),
        'Tidak dapat terhubung ke internet. Periksa koneksi Anda.');
  });

  test('error lain', () async {
    gw.error = StateError('x');
    expect(await msgOf(() => repo.signUp('a@b.com', 'secret1')),
        'Terjadi kesalahan. Coba lagi.');
  });
}

