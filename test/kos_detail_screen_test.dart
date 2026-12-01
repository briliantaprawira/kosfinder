import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/kos_detail_screen.dart';
import 'package:kosfinder/screens/kos_list_screen.dart';
import 'package:provider/provider.dart';

Map<String, dynamic> _row({
  int kamar = 2,
  String? deskripsi = 'Dekat kampus',
  List<String> fasilitas = const ['WiFi', 'AC'],
}) =>
    {
      'id': 'k1',
      'owner_id': 'o1',
      'nama': 'Kos A',
      'area': 'Singaraja',
      'harga': 1500000,
      'kamar_kosong': kamar,
      'kontak': '0812',
      'deskripsi': deskripsi,
      'fasilitas': fasilitas,
      'created_at': null,
    };

Widget _app(KosByIdFetcher byId, {Widget? home}) => ChangeNotifierProvider(
      create: (_) => KosProvider(KosRepository(
        fetcher: ({areaPattern}) async => [_row()],
        byIdFetcher: byId,
      )),
      child: MaterialApp(home: home ?? const KosDetailScreen(kosId: 'k1')),
    );

Future<void> _settle(WidgetTester t) async {
  await t.pump();
  await t.pump();
}

void main() {
  testWidgets('data lengkap tampil termasuk label Penuh', (tester) async {
    await tester.pumpWidget(_app((id) async => _row(kamar: 0)));
    await _settle(tester);
    expect(find.text('Kos A'), findsOneWidget);
    expect(find.text('Singaraja'), findsOneWidget);
    expect(find.text('Rp 1.500.000/bulan'), findsOneWidget);
    expect(find.text('Kontak: 0812'), findsOneWidget);
    expect(find.text('Dekat kampus'), findsOneWidget);
    expect(find.text('WiFi'), findsOneWidget);
    expect(find.text('AC'), findsOneWidget);
    expect(find.text('Penuh'), findsOneWidget);
  });

  testWidgets('data opsional kosong tidak menampilkan bagiannya',
      (tester) async {
    await tester.pumpWidget(
        _app((id) async => _row(deskripsi: null, fasilitas: const [])));
    await _settle(tester);
    expect(find.text('Kos A'), findsOneWidget);
    expect(find.text('Deskripsi'), findsNothing);
    expect(find.text('Fasilitas'), findsNothing);
    expect(find.text('Penuh'), findsNothing);
  });

  testWidgets('tidak tersedia lalu kembali ke daftar', (tester) async {
    await tester.pumpWidget(_app((id) async => null, home: const KosListScreen()));
    await _settle(tester);
    await tester.tap(find.text('Kos A'));
    await tester.pumpAndSettle();
    expect(find.text('Kos tidak tersedia'), findsOneWidget);
    await tester.tap(find.text('Kembali ke daftar'));
    await tester.pumpAndSettle();
    expect(find.byType(KosListScreen), findsOneWidget);
    expect(find.text('Kos tidak tersedia'), findsNothing);
  });

  testWidgets('error tampil dan Coba lagi memuat ulang', (tester) async {
    var fail = true;
    await tester.pumpWidget(_app((id) async {
      if (fail) throw const SocketException('x');
      return _row();
    }));
    await _settle(tester);
    expect(find.textContaining('internet'), findsOneWidget);
    fail = false;
    await tester.tap(find.text('Coba lagi'));
    await _settle(tester);
    expect(find.text('Kos A'), findsOneWidget);
  });
}

