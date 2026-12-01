import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/providers/owner_kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';

Map<String, dynamic> _row(String id, String ownerId, String nama) => {
      'id': id,
      'owner_id': ownerId,
      'nama': nama,
      'area': 'Singaraja',
      'harga': 500000,
      'kamar_kosong': 2,
      'kontak': '0812',
      'deskripsi': null,
      'fasilitas': ['WiFi'],
      'created_at': null,
    };

void main() {
  test('status awal loading', () {
    final p = OwnerKosProvider(KosRepository(
      currentUserId: () => 'o1',
      byOwnerFetcher: (_) async => [],
    ));
    expect(p.status, KosStatus.loading);
  });

  test('load hanya memuat kos milik pemilik', () async {
    final p = OwnerKosProvider(KosRepository(
      currentUserId: () => 'o1',
      byOwnerFetcher: (_) async => [
        _row('1', 'o1', 'Kos Milikku'),
        _row('2', 'o2', 'Kos Orang Lain'),
      ],
    ));
    await p.load();
    expect(p.status, KosStatus.data);
    expect(p.items.length, 1);
    expect(p.items.single.nama, 'Kos Milikku');
    expect(p.items.single.ownerId, 'o1');
  });

  test('load kosong -> empty', () async {
    final p = OwnerKosProvider(KosRepository(
      currentUserId: () => 'o1',
      byOwnerFetcher: (_) async => [],
    ));
    await p.load();
    expect(p.status, KosStatus.empty);
    expect(p.items, isEmpty);
  });

  test('load gagal -> error, lalu load lagi pulih', () async {
    var fail = true;
    final p = OwnerKosProvider(KosRepository(
      currentUserId: () => 'o1',
      byOwnerFetcher: (_) async {
        if (fail) throw const SocketException('offline');
        return [_row('1', 'o1', 'Kos Milikku')];
      },
    ));
    await p.load();
    expect(p.status, KosStatus.error);
    expect(p.errorMessage, contains('internet'));
    expect(p.items, isEmpty);

    fail = false;
    await p.load();
    expect(p.status, KosStatus.data);
    expect(p.errorMessage, isNull);
    expect(p.items.length, 1);
  });
}

