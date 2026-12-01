import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/repositories/kos_repository.dart';

void main() {
  test('fetchAll sukses mengembalikan daftar Kos', () async {
    final repo = KosRepository(
      fetcher: ({areaPattern}) async => [
        {
          'id': '1',
          'owner_id': 'o1',
          'nama': 'Kos A',
          'area': 'Singaraja',
          'harga': 500000,
          'kamar_kosong': 0,
          'kontak': '0812',
          'deskripsi': null,
          'fasilitas': ['WiFi'],
          'created_at': null,
        },
      ],
    );
    final result = await repo.fetchAll();
    expect(result.length, 1);
    expect(result.first.nama, 'Kos A');
    expect(result.first.penuh, true);
  });

  test('area dibentuk ilike %x%; kosong/spasi = semua', () async {
    final patterns = <String?>[];
    final repo = KosRepository(fetcher: ({areaPattern}) async {
      patterns.add(areaPattern);
      return [];
    });
    await repo.fetchAll(area: 'singaraja');
    await repo.fetchAll(area: '  Buleleng ');
    await repo.fetchAll(area: '');
    await repo.fetchAll(area: '   ');
    await repo.fetchAll();
    expect(patterns, ['%singaraja%', '%Buleleng%', null, null, null]);
  });

  Map<String, dynamic> row() => {
        'id': '1',
        'owner_id': 'o1',
        'nama': 'Kos A',
        'area': 'Singaraja',
        'harga': 500000,
        'kamar_kosong': 2,
        'kontak': '0812',
        'deskripsi': null,
        'fasilitas': ['WiFi'],
        'created_at': null,
      };

  test('fetchById ada -> Kos', () async {
    final repo = KosRepository(byIdFetcher: (id) async => row());
    final k = await repo.fetchById('1');
    expect(k?.nama, 'Kos A');
  });

  test('fetchById tidak ada -> null', () async {
    final repo = KosRepository(byIdFetcher: (id) async => null);
    expect(await repo.fetchById('x'), isNull);
  });

  test('fetchById error jaringan -> AppException Indonesia', () async {
    final repo = KosRepository(
        byIdFetcher: (id) async => throw const SocketException('offline'));
    expect(
      repo.fetchById('1'),
      throwsA(isA<AppException>().having(
          (e) => e.message, 'message', contains('Tidak dapat terhubung'))),
    );
  });

  test('fetchAll error jaringan -> AppException berpesan Indonesia', () async {
    final repo = KosRepository(
      fetcher: ({areaPattern}) async => throw const SocketException('offline'),
    );
    expect(
      repo.fetchAll(),
      throwsA(isA<AppException>().having((e) => e.message, 'message',
          contains('Tidak dapat terhubung'))),
    );
  });

  test('fetchByOwner hanya mengembalikan kos milik pemilik', () async {
    String? requestedOwner;
    final repo = KosRepository(
      currentUserId: () => 'o1',
      byOwnerFetcher: (ownerId) async {
        requestedOwner = ownerId;
        return [
          row(),
          {...row(), 'id': '2', 'owner_id': 'o2', 'nama': 'Kos Lain'},
        ];
      },
    );
    final result = await repo.fetchByOwner();
    expect(requestedOwner, 'o1');
    expect(result.length, 1);
    expect(result.single.ownerId, 'o1');
    expect(result.single.nama, 'Kos A');
  });

  test('fetchByOwner tanpa sesi -> AppException', () async {
    final repo = KosRepository(
      currentUserId: () => null,
      byOwnerFetcher: (_) async => [],
    );
    expect(
      repo.fetchByOwner(),
      throwsA(isA<AppException>().having(
          (e) => e.message, 'message', contains('Sesi tidak ditemukan'))),
    );
  });

  test('fetchByOwner error jaringan -> AppException Indonesia', () async {
    final repo = KosRepository(
      currentUserId: () => 'o1',
      byOwnerFetcher: (_) async => throw const SocketException('offline'),
    );
    expect(
      repo.fetchByOwner(),
      throwsA(isA<AppException>().having((e) => e.message, 'message',
          contains('Tidak dapat terhubung'))),
    );
  });
}


