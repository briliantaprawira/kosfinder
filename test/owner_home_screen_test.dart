import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/kos_list_screen.dart';
import 'package:kosfinder/screens/login_screen.dart';
import 'package:kosfinder/screens/owner_home_screen.dart';
import 'package:provider/provider.dart';

class _FakeGateway implements AuthGateway {
  _FakeGateway({String? initialEmail}) : _email = initialEmail;

  String? _email;
  int signOutCalls = 0;

  @override
  String? get currentEmail => _email;

  @override
  Future<void> signIn(String email, String password) async => _email = email;

  @override
  Future<void> signUp(String email, String password) async => _email = email;

  @override
  Future<void> signOut() async {
    signOutCalls++;
    _email = null;
  }
}

Widget _app(_FakeGateway gw) => MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => KosProvider(
            KosRepository(fetcher: ({areaPattern}) async => []),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => AuthProvider(AuthRepository(gateway: gw)),
        ),
      ],
      child: const MaterialApp(home: KosListScreen()),
    );

void main() {
  testWidgets('tombol Pemilik ke Login bila belum login, lalu ke Beranda Pemilik',
      (t) async {
    final gw = _FakeGateway();
    await t.pumpWidget(_app(gw));
    await t.pumpAndSettle();

    await t.tap(find.text('Pemilik'));
    await t.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);

    await t.enterText(find.byType(TextFormField).at(0), 'owner@kos.id');
    await t.enterText(find.byType(TextFormField).at(1), '123456');
    await t.tap(find.byType(FilledButton));
    await t.pumpAndSettle();

    expect(find.byType(OwnerHomeScreen), findsOneWidget);
    expect(find.text('owner@kos.id'), findsOneWidget);
  });

  testWidgets('tombol Pemilik langsung ke Beranda Pemilik bila sudah login, Logout kembali ke Daftar Kos',
      (t) async {
    final gw = _FakeGateway(initialEmail: 'owner@kos.id');
    await t.pumpWidget(_app(gw));
    await t.pumpAndSettle();

    await t.tap(find.text('Pemilik'));
    await t.pumpAndSettle();
    expect(find.byType(OwnerHomeScreen), findsOneWidget);
    expect(find.text('owner@kos.id'), findsOneWidget);

    await t.tap(find.text('Logout'));
    await t.pumpAndSettle();

    expect(gw.signOutCalls, 1);
    expect(find.byType(KosListScreen), findsOneWidget);
    expect(find.byType(OwnerHomeScreen), findsNothing);

    await t.tap(find.text('Pemilik'));
    await t.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });
}

