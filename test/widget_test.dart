import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos_filter.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/kos_list_screen.dart';
import 'package:provider/provider.dart';

Map<String, dynamic> _row(String nama, int kamar) => {
      'id': nama,
      'owner_id': 'o1',
      'nama': nama,
      'area': 'Singaraja',
      'harga': 1500000,
      'kamar_kosong': kamar,
      'kontak': '0812',
      'deskripsi': null,
      'fasilitas': ['WiFi'],
      'created_at': null,
    };

Widget _app(KosFetcher fetcher) => ChangeNotifierProvider(
      create: (_) => KosProvider(KosRepository(fetcher: fetcher)),
      child: const MaterialApp(home: KosListScreen()),
    );

void main() {
  testWidgets('loading menampilkan indikator', (tester) async {
    final c = Completer<List<Map<String, dynamic>>>();
    await tester.pumpWidget(_app(({areaPattern}) => c.future));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    c.complete([]);
    await tester.pump();
  });

  testWidgets('data: kartu nama, area, harga/bulan, label Penuh',
      (tester) async {
    await tester.pumpWidget(
        _app(({areaPattern}) async => [_row('Kos A', 2), _row('Kos B', 0)]));
    await tester.pump();
    await tester.pump();
    expect(find.text('Kos A'), findsOneWidget);
    expect(find.textContaining('Rp 1.500.000/bulan'), findsNWidgets(2));
    expect(find.text('Penuh'), findsOneWidget);
  });

  testWidgets('kosong menampilkan "Belum ada kos"', (tester) async {
    await tester.pumpWidget(_app(({areaPattern}) async => []));
    await tester.pump();
    await tester.pump();
    expect(find.text('Belum ada kos'), findsOneWidget);
  });

  testWidgets('error menampilkan pesan dan Coba lagi memuat ulang',
      (tester) async {
    var fail = true;
    await tester.pumpWidget(_app(({areaPattern}) async {
      if (fail) throw const SocketException('x');
      return [_row('Kos A', 1)];
    }));
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('internet'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);

    fail = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Kos A'), findsOneWidget);
  });

  testWidgets('cari area: ketik -> hasil, kosong, error', (tester) async {
    final patterns = <String?>[];
    var fail = false;
    await tester.pumpWidget(_app(({areaPattern}) async {
      patterns.add(areaPattern);
      if (fail) throw const SocketException('x');
      if (areaPattern == null) return [_row('Kos A', 1), _row('Kos B', 1)];
      if (areaPattern == '%singaraja%') return [_row('Kos A', 1)];
      return [];
    }));
    await tester.pump();
    await tester.pump();
    expect(find.text('Kos B'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'singaraja');
    await tester.pump();
    await tester.pump();
    expect(patterns.last, '%singaraja%');
    expect(find.text('Kos A'), findsOneWidget);
    expect(find.text('Kos B'), findsNothing);

    await tester.enterText(find.byType(TextField), 'xyz');
    await tester.pump();
    await tester.pump();
    expect(find.text('Kos tidak ditemukan'), findsOneWidget);

    fail = true;
    await tester.enterText(find.byType(TextField), 'abc');
    await tester.pump();
    await tester.pump();
    expect(find.text('Coba lagi'), findsOneWidget);
    fail = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Kos tidak ditemukan'), findsOneWidget);
  });

  testWidgets('filter: validasi min>maks tidak menjalankan filter, Terapkan memanggil provider',
      (tester) async {
    final filters = <KosFilter>[];
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => KosProvider(KosRepository(
        fetcher: ({areaPattern}) async => [_row('Kos A', 1), _row('Kos B', 1)],
        filteredFetcher: ({areaPattern, required filter}) async {
          filters.add(filter);
          return [_row('Kos A', 1)];
        },
      )),
      child: const MaterialApp(home: KosListScreen()),
    ));
    await tester.pump();
    await tester.pump();

    await tester.tap(find.byTooltip('Filter'));
    await tester.pumpAndSettle();
    expect(find.byType(CheckboxListTile), findsNWidgets(4));

    await tester.enterText(find.widgetWithText(TextField, 'Harga minimum'), '2000000');
    await tester.enterText(find.widgetWithText(TextField, 'Harga maksimum'), '1000000');
    await tester.tap(find.text('Terapkan'));
    await tester.pump();
    expect(find.textContaining('tidak boleh melebihi'), findsOneWidget);
    expect(filters, isEmpty);

    await tester.enterText(find.widgetWithText(TextField, 'Harga minimum'), '500000');
    await tester.tap(find.text('WiFi'));
    await tester.tap(find.text('AC'));
    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();
    expect(filters.single.minHarga, 500000);
    expect(filters.single.maxHarga, 1000000);
    expect(filters.single.fasilitas, ['WiFi', 'AC']);
    expect(find.text('Kos B'), findsNothing);
  });

  testWidgets('filter + cari kosong: tombol Reset filter memuat ulang semua',
      (tester) async {
    final areas = <String?>[];
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => KosProvider(KosRepository(
        fetcher: ({areaPattern}) async {
          areas.add(areaPattern);
          return [_row('Kos A', 1), _row('Kos B', 1)];
        },
        filteredFetcher: ({areaPattern, required filter}) async => [],
      )),
      child: const MaterialApp(home: KosListScreen()),
    ));
    await tester.pump();
    await tester.pump();
    expect(find.text('Kos B'), findsOneWidget);

    await tester.tap(find.byTooltip('Filter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('WiFi'));
    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();
    expect(find.text('Kos tidak ditemukan'), findsOneWidget);
    expect(find.text('Reset filter'), findsOneWidget);

    await tester.tap(find.text('Reset filter'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Reset filter'), findsNothing);
    expect(find.text('Kos A'), findsOneWidget);
    expect(find.text('Kos B'), findsOneWidget);
  });
}
