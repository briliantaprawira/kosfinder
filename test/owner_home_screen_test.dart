import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/providers/owner_kos_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/kos_detail_screen.dart';
import 'package:kosfinder/screens/kos_form_screen.dart';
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

Map<String, dynamic> _row(
  String id,
  String nama, {
  String ownerId = 'owner-1',
  String area = 'Singaraja',
  int harga = 600000,
  int kamarKosong = 2,
}) =>
    {
      'id': id,
      'owner_id': ownerId,
      'nama': nama,
      'area': area,
      'harga': harga,
      'kamar_kosong': kamarKosong,
      'kontak': '08123456789',
      'deskripsi': null,
      'fasilitas': ['WiFi'],
      'created_at': null,
    };

Widget _app(_FakeGateway gw, {KosByOwnerFetcher? byOwnerFetcher}) =>
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => KosProvider(
            KosRepository(fetcher: ({areaPattern}) async => []),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => AuthProvider(AuthRepository(gateway: gw)),
        ),
        ChangeNotifierProvider(
          create: (_) => OwnerKosProvider(
            KosRepository(
              currentUserId: () => 'owner-1',
              byOwnerFetcher: byOwnerFetcher ?? (_) async => [],
            ),
          ),
        ),
      ],
      child: const MaterialApp(home: KosListScreen()),
    );

Widget _ownerScreen(OwnerKosProvider ownerKos, {String email = 'owner@kos.id'}) =>
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider(
            AuthRepository(gateway: _FakeGateway(initialEmail: email)),
          ),
        ),
        ChangeNotifierProvider.value(value: ownerKos),
      ],
      child: const MaterialApp(home: OwnerHomeScreen()),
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

  testWidgets('menampilkan daftar kos saya dan tombol Tambah Kos', (t) async {
    final ownerKos = OwnerKosProvider(KosRepository(
      currentUserId: () => 'owner-1',
      byOwnerFetcher: (_) async => [
        _row('1', 'Kos Melati', area: 'Singaraja', harga: 750000, kamarKosong: 3),
        _row('2', 'Kos Mawar', area: 'Denpasar', harga: 900000, kamarKosong: 0),
      ],
    ));

    await t.pumpWidget(_ownerScreen(ownerKos));
    await t.pumpAndSettle();

    expect(find.text('Kos Melati'), findsOneWidget);
    expect(find.text('Singaraja\nRp 750.000/bulan'), findsOneWidget);
    expect(find.text('Kos Mawar'), findsOneWidget);
    expect(find.text('Denpasar\nRp 900.000/bulan'), findsOneWidget);
    expect(find.text('Penuh'), findsOneWidget);
    expect(find.text('Tambah Kos'), findsOneWidget);
  });

  testWidgets('menampilkan pesan kosong saat pemilik belum menambah kos',
      (t) async {
    final ownerKos = OwnerKosProvider(KosRepository(
      currentUserId: () => 'owner-1',
      byOwnerFetcher: (_) async => [],
    ));

    await t.pumpWidget(_ownerScreen(ownerKos));
    await t.pumpAndSettle();

    expect(find.text('Anda belum menambah kos'), findsOneWidget);
    expect(find.text('Tambah Kos'), findsOneWidget);
  });

  testWidgets('menampilkan error dan Coba lagi memuat ulang daftar kos',
      (t) async {
    var fail = true;
    final ownerKos = OwnerKosProvider(KosRepository(
      currentUserId: () => 'owner-1',
      byOwnerFetcher: (_) async {
        if (fail) throw const SocketException('offline');
        return [_row('1', 'Kos Pulih')];
      },
    ));

    await t.pumpWidget(_ownerScreen(ownerKos));
    await t.pumpAndSettle();

    expect(find.textContaining('internet'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
    expect(find.text('Tambah Kos'), findsOneWidget);

    fail = false;
    await t.tap(find.text('Coba lagi'));
    await t.pumpAndSettle();

    expect(find.text('Kos Pulih'), findsOneWidget);
  });

  testWidgets('tombol Ubah dan Hapus hanya tampil untuk kos milik sendiri',
      (t) async {
    final ownerKos = _MixedOwnerKosProvider(
      ownerId: 'owner-1',
      presetItems: [
        Kos.fromJson(_row('1', 'Kos Milik Saya', ownerId: 'owner-1')),
        Kos.fromJson(_row('2', 'Kos Pemilik Lain', ownerId: 'owner-2')),
      ],
    );

    await t.pumpWidget(_ownerScreen(ownerKos));
    await t.pumpAndSettle();

    final ownCard =
        find.ancestor(of: find.text('Kos Milik Saya'), matching: find.byType(Card));
    final otherCard = find.ancestor(
        of: find.text('Kos Pemilik Lain'), matching: find.byType(Card));

    expect(find.descendant(of: ownCard, matching: find.text('Ubah')),
        findsOneWidget);
    expect(find.descendant(of: ownCard, matching: find.text('Hapus')),
        findsOneWidget);
    expect(find.descendant(of: otherCard, matching: find.text('Ubah')),
        findsNothing);
    expect(find.descendant(of: otherCard, matching: find.text('Hapus')),
        findsNothing);
  });

  testWidgets(
      'tombol Ubah dan Hapus tidak tampil di daftar publik maupun detail kos meski sudah login',
      (t) async {
    final gw = _FakeGateway(initialEmail: 'owner@kos.id');
    final publicRow = _row('99', 'Kos Orang Lain', ownerId: 'owner-2');
    await t.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => KosProvider(
            KosRepository(
              fetcher: ({areaPattern}) async => [publicRow],
              byIdFetcher: (_) async => publicRow,
            ),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => AuthProvider(AuthRepository(gateway: gw)),
        ),
        ChangeNotifierProvider(
          create: (_) => OwnerKosProvider(
            KosRepository(
              currentUserId: () => 'owner-1',
              byOwnerFetcher: (_) async => [],
            ),
          ),
        ),
      ],
      child: const MaterialApp(home: KosListScreen()),
    ));
    await t.pumpAndSettle();

    expect(find.text('Kos Orang Lain'), findsOneWidget);
    expect(find.text('Ubah'), findsNothing);
    expect(find.text('Hapus'), findsNothing);

    await t.tap(find.text('Kos Orang Lain'));
    await t.pumpAndSettle();

    expect(find.byType(KosDetailScreen), findsOneWidget);
    expect(find.text('Ubah'), findsNothing);
    expect(find.text('Hapus'), findsNothing);
  });

  testWidgets(
      'ubah kamar kosong dari Beranda Pemilik lewat tombol Ubah selesai <= 3 ketukan',
      (t) async {
    final ownerKos = OwnerKosProvider(KosRepository(
      currentUserId: () => 'owner-1',
      byOwnerFetcher: (_) async => [
        _row('1', 'Kos Melati', ownerId: 'owner-1', kamarKosong: 2),
      ],
      updater: (id, payload) async => {
        ...payload,
        'id': id,
        'owner_id': 'owner-1',
        'created_at': null,
      },
    ));

    await t.pumpWidget(_ownerScreen(ownerKos));
    await t.pumpAndSettle();

    // Ketukan 1: ketuk tombol Ubah pada kartu kos
    await t.tap(find.text('Ubah'));
    await t.pumpAndSettle();
    expect(find.byType(KosFormScreen), findsOneWidget);

    // Ketukan 2: fokus & ubah kolom Jumlah Kamar Kosong
    await t.enterText(
        find.widgetWithText(TextFormField, 'Jumlah Kamar Kosong'), '0');

    // Ketukan 3: ketuk Simpan
    await t.ensureVisible(find.text('Simpan'));
    await t.tap(find.text('Simpan'));
    await t.pumpAndSettle();

    expect(find.byType(OwnerHomeScreen), findsOneWidget);
    expect(find.text('Penuh'), findsOneWidget);
  });

  testWidgets('batal pada dialog konfirmasi hapus tidak menghapus kos',
      (t) async {
    var deleteCalls = 0;
    final ownerKos = OwnerKosProvider(KosRepository(
      currentUserId: () => 'owner-1',
      byOwnerFetcher: (_) async => [
        _row('1', 'Kos Melati', ownerId: 'owner-1'),
      ],
      deleter: (_) async => deleteCalls++,
    ));

    await t.pumpWidget(_ownerScreen(ownerKos));
    await t.pumpAndSettle();

    await t.tap(find.text('Hapus'));
    await t.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Batal'), findsOneWidget);

    await t.tap(find.text('Batal'));
    await t.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(deleteCalls, 0);
    expect(find.text('Kos Melati'), findsOneWidget);
  });

  testWidgets('konfirmasi hapus menghapus kos dari daftar pemilik', (t) async {
    String? deletedId;
    final ownerKos = OwnerKosProvider(KosRepository(
      currentUserId: () => 'owner-1',
      byOwnerFetcher: (_) async => [
        _row('1', 'Kos Melati', ownerId: 'owner-1'),
        _row('2', 'Kos Mawar', ownerId: 'owner-1'),
      ],
      deleter: (id) async => deletedId = id,
    ));

    await t.pumpWidget(_ownerScreen(ownerKos));
    await t.pumpAndSettle();

    final melatiCard =
        find.ancestor(of: find.text('Kos Melati'), matching: find.byType(Card));
    await t.tap(find.descendant(of: melatiCard, matching: find.text('Hapus')));
    await t.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    await t.tap(find.descendant(
        of: find.byType(AlertDialog), matching: find.text('Hapus')));
    await t.pumpAndSettle();

    expect(deletedId, '1');
    expect(find.text('Kos Melati'), findsNothing);
    expect(find.text('Kos Mawar'), findsOneWidget);
  });

  testWidgets('gagal menghapus menampilkan pesan error dan kos tetap ada',
      (t) async {
    final ownerKos = OwnerKosProvider(KosRepository(
      currentUserId: () => 'owner-1',
      byOwnerFetcher: (_) async => [
        _row('1', 'Kos Melati', ownerId: 'owner-1'),
      ],
      deleter: (_) async => throw const SocketException('offline'),
    ));

    await t.pumpWidget(_ownerScreen(ownerKos));
    await t.pumpAndSettle();

    await t.tap(find.text('Hapus'));
    await t.pumpAndSettle();
    await t.tap(find.descendant(
        of: find.byType(AlertDialog), matching: find.text('Hapus')));
    await t.pumpAndSettle();

    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.textContaining('internet'), findsOneWidget);
    expect(find.text('Kos Melati'), findsOneWidget);
  });
}

class _MixedOwnerKosProvider extends OwnerKosProvider {
  final String _ownerId;
  final List<Kos> _presetItems;

  _MixedOwnerKosProvider({
    required String ownerId,
    required this._presetItems,
  })  : _ownerId = ownerId,
        super(KosRepository(currentUserId: () => ownerId));

  @override
  KosStatus get status => KosStatus.data;

  @override
  List<Kos> get items => _presetItems;

  @override
  String? get currentOwnerId => _ownerId;

  @override
  Future<void> load({String? ownerId}) async {}
}

