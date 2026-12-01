import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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

  test('fetchAll ClientException (mode pesawat) -> AppException koneksi',
      () async {
    final repo = KosRepository(
      fetcher: ({areaPattern}) async =>
          throw Exception('ClientException with SocketException: Failed host lookup'),
    );
    expect(
      repo.fetchAll(),
      throwsA(isA<AppException>().having((e) => e.message, 'message',
          contains('Tidak dapat terhubung ke internet'))),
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

  test('insert sukses tanpa mengirim owner_id, id, atau created_at', () async {
    Map<String, dynamic>? sentPayload;
    final repo = KosRepository(
      inserter: (payload) async {
        sentPayload = payload;
        return {
          'id': 'new-1',
          'owner_id': 'o1',
          ...payload,
          'created_at': '2026-12-02T00:00:00Z',
        };
      },
    );

    const input = Kos(
      id: 'ignored-id',
      ownerId: 'ignored-owner',
      nama: '  Kos Melati  ',
      area: ' Singaraja ',
      harga: 750000,
      kamarKosong: 3,
      kontak: ' 08123456789 ',
      deskripsi: '   ',
      fasilitas: ['WiFi', 'AC'],
    );

    final created = await repo.insert(input);

    expect(sentPayload, isNotNull);
    expect(sentPayload!.containsKey('owner_id'), isFalse);
    expect(sentPayload!.containsKey('id'), isFalse);
    expect(sentPayload!.containsKey('created_at'), isFalse);
    expect(sentPayload!['nama'], 'Kos Melati');
    expect(sentPayload!['area'], 'Singaraja');
    expect(sentPayload!['harga'], 750000);
    expect(sentPayload!['kamar_kosong'], 3);
    expect(sentPayload!['kontak'], '08123456789');
    expect(sentPayload!['deskripsi'], isNull);
    expect(sentPayload!['fasilitas'], ['WiFi', 'AC']);

    expect(created.id, 'new-1');
    expect(created.ownerId, 'o1');
    expect(created.nama, 'Kos Melati');
  });

  test('insert error jaringan -> AppException Indonesia', () async {
    final repo = KosRepository(
      inserter: (_) async => throw const SocketException('offline'),
    );
    const input = Kos(
      id: '',
      ownerId: '',
      nama: 'Kos A',
      area: 'Singaraja',
      harga: 500000,
      kamarKosong: 1,
      kontak: '0812',
    );
    expect(
      repo.insert(input),
      throwsA(isA<AppException>().having((e) => e.message, 'message',
          contains('Tidak dapat terhubung'))),
    );
  });

  test('insert error server (PostgrestException) -> AppException Indonesia',
      () async {
    final repo = KosRepository(
      inserter: (_) async =>
          throw const PostgrestException(message: 'permission denied'),
    );
    const input = Kos(
      id: '',
      ownerId: '',
      nama: 'Kos A',
      area: 'Singaraja',
      harga: 500000,
      kamarKosong: 1,
      kontak: '0812',
    );
    expect(
      repo.insert(input),
      throwsA(isA<AppException>().having(
          (e) => e.message, 'message', contains('Terjadi kesalahan pada server'))),
    );
  });

  test('update sukses mengirim id dan payload tanpa owner_id, id, atau created_at',
      () async {
    String? sentId;
    Map<String, dynamic>? sentPayload;
    final repo = KosRepository(
      updater: (id, payload) async {
        sentId = id;
        sentPayload = payload;
        return {
          'id': id,
          'owner_id': 'o1',
          ...payload,
          'created_at': '2026-12-02T00:00:00Z',
        };
      },
    );

    const input = Kos(
      id: 'k-1',
      ownerId: 'ignored-owner',
      nama: '  Kos Melati Baru  ',
      area: ' Singaraja ',
      harga: 850000,
      kamarKosong: 0,
      kontak: ' 08123456789 ',
      deskripsi: '   ',
      fasilitas: ['WiFi', 'AC'],
    );

    final updated = await repo.update(input);

    expect(sentId, 'k-1');
    expect(sentPayload, isNotNull);
    expect(sentPayload!.containsKey('owner_id'), isFalse);
    expect(sentPayload!.containsKey('id'), isFalse);
    expect(sentPayload!.containsKey('created_at'), isFalse);
    expect(sentPayload!['nama'], 'Kos Melati Baru');
    expect(sentPayload!['area'], 'Singaraja');
    expect(sentPayload!['harga'], 850000);
    expect(sentPayload!['kamar_kosong'], 0);
    expect(sentPayload!['kontak'], '08123456789');
    expect(sentPayload!['deskripsi'], isNull);
    expect(sentPayload!['fasilitas'], ['WiFi', 'AC']);

    expect(updated.id, 'k-1');
    expect(updated.ownerId, 'o1');
    expect(updated.nama, 'Kos Melati Baru');
    expect(updated.penuh, isTrue);
  });

  test('update dengan id kosong -> AppException', () async {
    final repo = KosRepository(
      updater: (id, payload) async => {...payload, 'id': id, 'owner_id': 'o1'},
    );
    const input = Kos(
      id: '   ',
      ownerId: 'o1',
      nama: 'Kos A',
      area: 'Singaraja',
      harga: 500000,
      kamarKosong: 1,
      kontak: '0812',
    );
    expect(
      repo.update(input),
      throwsA(isA<AppException>().having(
          (e) => e.message, 'message', contains('ID kos tidak valid'))),
    );
  });

  test('update error jaringan -> AppException Indonesia', () async {
    final repo = KosRepository(
      updater: (_, _) async => throw const SocketException('offline'),
    );
    const input = Kos(
      id: 'k-1',
      ownerId: 'o1',
      nama: 'Kos A',
      area: 'Singaraja',
      harga: 500000,
      kamarKosong: 1,
      kontak: '0812',
    );
    expect(
      repo.update(input),
      throwsA(isA<AppException>().having((e) => e.message, 'message',
          contains('Tidak dapat terhubung'))),
    );
  });

  test('update error server (PostgrestException) -> AppException Indonesia',
      () async {
    final repo = KosRepository(
      updater: (_, _) async =>
          throw const PostgrestException(message: 'permission denied'),
    );
    const input = Kos(
      id: 'k-1',
      ownerId: 'o1',
      nama: 'Kos A',
      area: 'Singaraja',
      harga: 500000,
      kamarKosong: 1,
      kontak: '0812',
    );
    expect(
      repo.update(input),
      throwsA(isA<AppException>().having((e) => e.message, 'message',
          contains('Terjadi kesalahan pada server'))),
    );
  });

  test('delete sukses mengirim id', () async {
    String? deletedId;
    final repo = KosRepository(
      deleter: (id) async {
        deletedId = id;
      },
    );

    await repo.delete(' k-1 ');
    expect(deletedId, 'k-1');
  });

  test('delete dengan id kosong -> AppException', () async {
    final repo = KosRepository(
      deleter: (_) async {},
    );

    expect(
      repo.delete('   '),
      throwsA(isA<AppException>().having(
          (e) => e.message, 'message', contains('ID kos tidak valid'))),
    );
  });

  test('delete error jaringan -> AppException Indonesia', () async {
    final repo = KosRepository(
      deleter: (_) async => throw const SocketException('offline'),
    );

    expect(
      repo.delete('k-1'),
      throwsA(isA<AppException>().having((e) => e.message, 'message',
          contains('Tidak dapat terhubung'))),
    );
  });

  test('delete error server (PostgrestException) -> AppException Indonesia',
      () async {
    final repo = KosRepository(
      deleter: (_) async =>
          throw const PostgrestException(message: 'permission denied'),
    );

    expect(
      repo.delete('k-1'),
      throwsA(isA<AppException>().having((e) => e.message, 'message',
          contains('Terjadi kesalahan pada server'))),
    );
  });
}


