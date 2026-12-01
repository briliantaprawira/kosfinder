import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/models/kos_filter.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/owner_kos_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/kos_form_screen.dart';
import 'package:kosfinder/screens/login_screen.dart';
import 'package:kosfinder/screens/owner_home_screen.dart';
import 'package:provider/provider.dart';

class _FakeGateway implements AuthGateway {
  final String? _email;

  _FakeGateway([this._email = 'owner@kos.id']);

  @override
  String? get currentEmail => _email;

  @override
  Future<void> signIn(String email, String password) async {}

  @override
  Future<void> signUp(String email, String password) async {}

  @override
  Future<void> signOut() async {}
}

Widget _wrapForm(
  OwnerKosProvider ownerKos, {
  bool loggedIn = true,
  Kos? initialKos,
}) =>
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider(
            AuthRepository(
              gateway: _FakeGateway(loggedIn ? 'owner@kos.id' : null),
            ),
          ),
        ),
        ChangeNotifierProvider.value(value: ownerKos),
      ],
      child: MaterialApp(home: KosFormScreen(initialKos: initialKos)),
    );

Widget _wrapOwnerFlow(OwnerKosProvider ownerKos) => MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider(AuthRepository(gateway: _FakeGateway())),
        ),
        ChangeNotifierProvider.value(value: ownerKos),
      ],
      child: const MaterialApp(home: OwnerHomeScreen()),
    );

Future<void> _fillValidForm(WidgetTester t) async {
  await t.enterText(
      find.widgetWithText(TextFormField, 'Nama Kos'), 'Kos Melati');
  await t.enterText(find.widgetWithText(TextFormField, 'Area'), 'Singaraja');
  await t.enterText(
      find.widgetWithText(TextFormField, 'Harga per Bulan (Rp)'), '750000');
  await t.enterText(
      find.widgetWithText(TextFormField, 'Jumlah Kamar Kosong'), '3');
  await t.enterText(
      find.widgetWithText(TextFormField, 'Kontak (WhatsApp / Telepon)'),
      '081234567890');
  await t.enterText(
      find.widgetWithText(TextFormField, 'Deskripsi (Opsional)'),
      'Dekat kampus Undiksha');
}

void main() {
  testWidgets(
      'validasi per kolom tampil dan tidak menyimpan saat input tidak valid',
      (t) async {
    var insertCalls = 0;
    final ownerKos = OwnerKosProvider(KosRepository(
      inserter: (payload) async {
        insertCalls++;
        return payload;
      },
    ));

    await t.pumpWidget(_wrapForm(ownerKos));

    // Pastikan 4 checkbox fasilitas dan catatan kontak publik tampil
    for (final f in kFasilitasOptions) {
      expect(find.widgetWithText(CheckboxListTile, f), findsOneWidget);
    }
    expect(find.textContaining('kontak bersifat publik'), findsOneWidget);

    // Submit kosong -> validasi semua kolom wajib
    await t.ensureVisible(find.text('Simpan'));
    await t.tap(find.text('Simpan'));
    await t.pump();

    expect(find.text('Nama kos wajib diisi.'), findsOneWidget);
    expect(find.text('Area wajib diisi.'), findsOneWidget);
    expect(find.text('Harga wajib diisi.'), findsOneWidget);
    expect(find.text('Jumlah kamar kosong wajib diisi.'), findsOneWidget);
    expect(find.text('Kontak wajib diisi.'), findsOneWidget);
    expect(insertCalls, 0);

    // Harga <= 0 dan kamar kosong negatif
    await t.enterText(
        find.widgetWithText(TextFormField, 'Harga per Bulan (Rp)'), '0');
    await t.enterText(
        find.widgetWithText(TextFormField, 'Jumlah Kamar Kosong'), '-1');
    await t.ensureVisible(find.text('Simpan'));
    await t.tap(find.text('Simpan'));
    await t.pump();

    expect(find.text('Harga harus lebih dari 0.'), findsOneWidget);
    expect(find.text('Jumlah kamar kosong tidak boleh negatif.'), findsOneWidget);
    expect(insertCalls, 0);
  });

  testWidgets('simpan sukses kembali ke Beranda Pemilik dan kos muncul di daftar',
      (t) async {
    Map<String, dynamic>? sentPayload;
    final ownerKos = OwnerKosProvider(KosRepository(
      currentUserId: () => 'o1',
      byOwnerFetcher: (_) async => [],
      inserter: (payload) async {
        sentPayload = payload;
        return {
          ...payload,
          'id': 'k-1',
          'owner_id': 'o1',
          'created_at': '2026-01-01T00:00:00Z',
        };
      },
    ));

    await t.pumpWidget(_wrapOwnerFlow(ownerKos));
    await t.pumpAndSettle();

    await t.tap(find.text('Tambah Kos'));
    await t.pumpAndSettle();
    expect(find.byType(KosFormScreen), findsOneWidget);

    await _fillValidForm(t);

    await t.ensureVisible(find.widgetWithText(CheckboxListTile, 'WiFi'));
    await t.tap(find.widgetWithText(CheckboxListTile, 'WiFi'));
    await t.ensureVisible(find.widgetWithText(CheckboxListTile, 'AC'));
    await t.tap(find.widgetWithText(CheckboxListTile, 'AC'));

    await t.ensureVisible(find.text('Simpan'));
    await t.tap(find.text('Simpan'));
    await t.pumpAndSettle();

    expect(find.byType(KosFormScreen), findsNothing);
    expect(find.byType(OwnerHomeScreen), findsOneWidget);
    expect(find.text('Kos Melati'), findsOneWidget);
    expect(find.text('Singaraja\nRp 750.000/bulan'), findsOneWidget);
    expect(sentPayload?['fasilitas'], ['WiFi', 'AC']);
    expect(sentPayload?.containsKey('owner_id'), isFalse);
  });

  testWidgets('error jaringan menampilkan pesan error dan input tetap terisi',
      (t) async {
    final ownerKos = OwnerKosProvider(KosRepository(
      inserter: (_) async => throw const SocketException('offline'),
    ));

    await t.pumpWidget(_wrapForm(ownerKos));
    await _fillValidForm(t);

    await t.ensureVisible(find.text('Simpan'));
    await t.tap(find.text('Simpan'));
    await t.pumpAndSettle();

    expect(find.byType(KosFormScreen), findsOneWidget);
    expect(find.textContaining('internet'), findsOneWidget);
    expect(find.text('Kos Melati'), findsOneWidget);
    expect(find.text('Singaraja'), findsOneWidget);
    expect(find.text('750000'), findsOneWidget);
    expect(find.text('081234567890'), findsOneWidget);
  });

  testWidgets('tombol simpan nonaktif saat proses untuk mencegah submit ganda',
      (t) async {
    final completer = Completer<Map<String, dynamic>>();
    var insertCalls = 0;
    final ownerKos = OwnerKosProvider(KosRepository(
      inserter: (payload) {
        insertCalls++;
        return completer.future;
      },
    ));

    await t.pumpWidget(_wrapForm(ownerKos));
    await _fillValidForm(t);

    final simpanButton = find.byType(FilledButton);
    await t.ensureVisible(simpanButton);
    await t.tap(simpanButton);
    await t.pump();

    expect(t.widget<FilledButton>(simpanButton).onPressed, isNull);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await t.tap(simpanButton);
    await t.pump();
    expect(insertCalls, 1);

    completer.complete({
      'id': 'k-1',
      'owner_id': 'o1',
      'nama': 'Kos Melati',
      'area': 'Singaraja',
      'harga': 750000,
      'kamar_kosong': 3,
      'kontak': '081234567890',
      'deskripsi': 'Dekat kampus Undiksha',
      'fasilitas': <String>[],
      'created_at': '2026-01-01T00:00:00Z',
    });
    await t.pumpAndSettle();
  });

  testWidgets('tanpa sesi dialihkan ke LoginScreen', (t) async {
    final ownerKos = OwnerKosProvider(KosRepository());

    await t.pumpWidget(_wrapForm(ownerKos, loggedIn: false));
    await t.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(KosFormScreen), findsNothing);
  });

  testWidgets('mode ubah terisi data lama dengan benar', (t) async {
    const existing = Kos(
      id: 'k-10',
      ownerId: 'o1',
      nama: 'Kos Anggrek',
      area: 'Singaraja',
      harga: 800000,
      kamarKosong: 2,
      kontak: '081122334455',
      deskripsi: 'Bersih dan tenang',
      fasilitas: ['WiFi', 'Parkir'],
    );
    final ownerKos = OwnerKosProvider(KosRepository());

    await t.pumpWidget(_wrapForm(ownerKos, initialKos: existing));

    expect(find.text('Ubah Kos'), findsOneWidget);
    expect(find.text('Kos Anggrek'), findsOneWidget);
    expect(find.text('Singaraja'), findsOneWidget);
    expect(find.text('800000'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('081122334455'), findsOneWidget);
    expect(find.text('Bersih dan tenang'), findsOneWidget);

    expect(
      t
          .widget<CheckboxListTile>(
              find.widgetWithText(CheckboxListTile, 'WiFi'))
          .value,
      isTrue,
    );
    expect(
      t
          .widget<CheckboxListTile>(find.widgetWithText(CheckboxListTile, 'AC'))
          .value,
      isFalse,
    );
    expect(
      t
          .widget<CheckboxListTile>(
              find.widgetWithText(CheckboxListTile, 'Parkir'))
          .value,
      isTrue,
    );
  });

  testWidgets(
      'mode ubah dari kartu Beranda Pemilik memanggil update dan memperbarui daftar',
      (t) async {
    String? updatedId;
    Map<String, dynamic>? updatedPayload;
    final ownerKos = OwnerKosProvider(KosRepository(
      currentUserId: () => 'o1',
      byOwnerFetcher: (_) async => [
        {
          'id': 'k-10',
          'owner_id': 'o1',
          'nama': 'Kos Anggrek',
          'area': 'Singaraja',
          'harga': 800000,
          'kamar_kosong': 2,
          'kontak': '081122334455',
          'deskripsi': 'Dekat kampus',
          'fasilitas': ['WiFi'],
          'created_at': '2026-01-01T00:00:00Z',
        },
      ],
      updater: (id, payload) async {
        updatedId = id;
        updatedPayload = payload;
        return {
          ...payload,
          'id': id,
          'owner_id': 'o1',
          'created_at': '2026-01-01T00:00:00Z',
        };
      },
    ));

    await t.pumpWidget(_wrapOwnerFlow(ownerKos));
    await t.pumpAndSettle();

    await t.tap(find.text('Kos Anggrek'));
    await t.pumpAndSettle();

    expect(find.byType(KosFormScreen), findsOneWidget);
    expect(find.text('Ubah Kos'), findsOneWidget);
    expect(find.text('800000'), findsOneWidget);

    await t.enterText(
        find.widgetWithText(TextFormField, 'Harga per Bulan (Rp)'), '950000');
    await t.enterText(
        find.widgetWithText(TextFormField, 'Jumlah Kamar Kosong'), '0');
    await t.ensureVisible(find.text('Simpan'));
    await t.tap(find.text('Simpan'));
    await t.pumpAndSettle();

    expect(find.byType(KosFormScreen), findsNothing);
    expect(find.byType(OwnerHomeScreen), findsOneWidget);
    expect(updatedId, 'k-10');
    expect(updatedPayload?['harga'], 950000);
    expect(updatedPayload?['kamar_kosong'], 0);
    expect(find.text('Singaraja\nRp 950.000/bulan'), findsOneWidget);
    expect(find.text('Penuh'), findsOneWidget);
  });

  testWidgets('error jaringan saat ubah menampilkan error dan data lama utuh',
      (t) async {
    final ownerKos = OwnerKosProvider(KosRepository(
      currentUserId: () => 'o1',
      byOwnerFetcher: (_) async => [
        {
          'id': 'k-10',
          'owner_id': 'o1',
          'nama': 'Kos Anggrek',
          'area': 'Singaraja',
          'harga': 800000,
          'kamar_kosong': 2,
          'kontak': '081122334455',
          'deskripsi': null,
          'fasilitas': ['WiFi'],
          'created_at': '2026-01-01T00:00:00Z',
        },
      ],
      updater: (_, _) async => throw const SocketException('offline'),
    ));

    await t.pumpWidget(_wrapOwnerFlow(ownerKos));
    await t.pumpAndSettle();

    await t.tap(find.text('Kos Anggrek'));
    await t.pumpAndSettle();

    await t.enterText(
        find.widgetWithText(TextFormField, 'Harga per Bulan (Rp)'), '950000');
    await t.ensureVisible(find.text('Simpan'));
    await t.tap(find.text('Simpan'));
    await t.pumpAndSettle();

    expect(find.byType(KosFormScreen), findsOneWidget);
    expect(find.textContaining('internet'), findsOneWidget);
    expect(find.text('950000'), findsOneWidget);
    expect(ownerKos.items.single.harga, 800000);
  });
}

