import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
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
  late AuthProvider provider;

  setUp(() {
    gw = FakeGateway();
    provider = AuthProvider(AuthRepository(gateway: gw));
  });

  test('awal: belum login', () {
    expect(provider.status, AuthStatus.loggedOut);
    expect(provider.isLoggedIn, false);
  });

  test('login sukses', () async {
    final ok = await provider.login('a@b.com', 'secret1');
    expect(ok, true);
    expect(provider.isLoggedIn, true);
    expect(provider.email, 'a@b.com');
    expect(provider.errorMessage, isNull);
  });

  test('daftar sukses', () async {
    final ok = await provider.daftar('a@b.com', 'secret1');
    expect(ok, true);
    expect(provider.isLoggedIn, true);
  });

  test('daftar: email sudah terdaftar', () async {
    gw.error = const AuthException('x', code: 'user_already_exists');
    expect(await provider.daftar('a@b.com', 'secret1'), false);
    expect(provider.errorMessage, 'Email sudah terdaftar.');
    expect(provider.isLoggedIn, false);
  });

  test('login: kredensial salah', () async {
    gw.error = const AuthException('x', code: 'invalid_credentials');
    expect(await provider.login('a@b.com', 'salah1'), false);
    expect(provider.errorMessage, 'Email atau password salah.');
  });

  test('login: error jaringan', () async {
    gw.error = const SocketException('x');
    expect(await provider.login('a@b.com', 'secret1'), false);
    expect(provider.errorMessage,
        'Tidak dapat terhubung ke internet. Periksa koneksi Anda.');
  });

  test('logout sukses', () async {
    await provider.login('a@b.com', 'secret1');
    await provider.logout();
    expect(provider.isLoggedIn, false);
    expect(provider.email, isNull);
  });

  test('logout gagal jaringan tetap keluar', () async {
    await provider.login('a@b.com', 'secret1');
    gw.error = const SocketException('x');
    await provider.logout();
    expect(provider.isLoggedIn, false);
    expect(provider.email, isNull);
  });
}

