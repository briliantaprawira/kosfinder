import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:kosfinder/repositories/kos_repository.dart' show AppException;
import 'package:kosfinder/screens/login_screen.dart';
import 'package:provider/provider.dart';

class FakeGateway implements AuthGateway {
  Object? error;
  int signInCalls = 0;
  int signUpCalls = 0;
  String? _email;

  @override
  String? get currentEmail => _email;

  @override
  Future<void> signIn(String email, String password) async {
    signInCalls++;
    if (error != null) throw error!;
    _email = email;
  }

  @override
  Future<void> signUp(String email, String password) async {
    signUpCalls++;
    if (error != null) throw error!;
    _email = email;
  }

  @override
  Future<void> signOut() async => _email = null;
}

Widget _app(FakeGateway gw) => ChangeNotifierProvider(
      create: (_) => AuthProvider(AuthRepository(gateway: gw)),
      child: const MaterialApp(home: LoginScreen()),
    );

void main() {
  testWidgets('password pendek ditolak, login tidak dipanggil', (t) async {
    final gw = FakeGateway();
    await t.pumpWidget(_app(gw));
    await t.enterText(find.byType(TextFormField).at(0), 'a@b.com');
    await t.enterText(find.byType(TextFormField).at(1), '123');
    await t.tap(find.byType(FilledButton));
    await t.pump();
    expect(find.text('Password minimal 6 karakter'), findsOneWidget);
    expect(gw.signInCalls, 0);
  });

  testWidgets('email tidak valid ditolak', (t) async {
    final gw = FakeGateway();
    await t.pumpWidget(_app(gw));
    await t.enterText(find.byType(TextFormField).at(0), 'abc');
    await t.enterText(find.byType(TextFormField).at(1), '123456');
    await t.tap(find.byType(FilledButton));
    await t.pump();
    expect(find.text('Format email tidak valid'), findsOneWidget);
    expect(gw.signInCalls, 0);
  });

  testWidgets('error tampil dan input tetap terisi', (t) async {
    final gw = FakeGateway()..error = const AppException('Email atau password salah.');
    await t.pumpWidget(_app(gw));
    await t.enterText(find.byType(TextFormField).at(0), 'a@b.com');
    await t.enterText(find.byType(TextFormField).at(1), 'rahasia1');
    await t.tap(find.byType(FilledButton));
    await t.pump();
    await t.pump();
    expect(find.text('Email atau password salah.'), findsOneWidget);
    expect(find.text('a@b.com'), findsOneWidget);
    expect(
      t.widget<TextFormField>(find.byType(TextFormField).at(1)).controller!.text,
      'rahasia1',
    );
  });

  testWidgets('beralih ke mode daftar memanggil signUp', (t) async {
    final gw = FakeGateway();
    await t.pumpWidget(_app(gw));
    await t.tap(find.text('Belum punya akun? Daftar'));
    await t.pump();
    await t.enterText(find.byType(TextFormField).at(0), 'a@b.com');
    await t.enterText(find.byType(TextFormField).at(1), 'rahasia1');
    await t.tap(find.byType(FilledButton));
    await t.pump();
    await t.pump();
    expect(gw.signUpCalls, 1);
  });
}

