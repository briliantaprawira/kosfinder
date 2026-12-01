import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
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

  test('add sukses menambah kos ke daftar dan mengubah status ke data',
      () async {
    final p = OwnerKosProvider(KosRepository(
      currentUserId: () => 'o1',
      byOwnerFetcher: (_) async => [],
      inserter: (payload) async => {
        ...payload,
        'id': 'k-new',
        'owner_id': 'o1',
        'created_at': '2026-01-01T00:00:00Z',
      },
    ));
    await p.load();
    expect(p.status, KosStatus.empty);

    final ok = await p.add(const Kos(
      id: '',
      ownerId: '',
      nama: 'Kos Baru',
      area: 'Singaraja',
      harga: 700000,
      kamarKosong: 2,
      kontak: '08123456789',
      fasilitas: ['WiFi'],
    ));

    expect(ok, isTrue);
    expect(p.submitting, isFalse);
    expect(p.submitError, isNull);
    expect(p.status, KosStatus.data);
    expect(p.items.length, 1);
    expect(p.items.single.id, 'k-new');
    expect(p.items.single.nama, 'Kos Baru');
  });

  test('add gagal jaringan -> submitError terisi, items tetap utuh', () async {
    final p = OwnerKosProvider(KosRepository(
      currentUserId: () => 'o1',
      byOwnerFetcher: (_) async => [_row('1', 'o1', 'Kos Lama')],
      inserter: (_) async => throw const SocketException('offline'),
    ));
    await p.load();

    final ok = await p.add(const Kos(
      id: '',
      ownerId: '',
      nama: 'Kos Gagal',
      area: 'Singaraja',
      harga: 700000,
      kamarKosong: 1,
      kontak: '08123',
    ));

    expect(ok, isFalse);
    expect(p.submitting, isFalse);
    expect(p.submitError, contains('internet'));
    expect(p.status, KosStatus.data);
    expect(p.items.length, 1);
    expect(p.items.single.nama, 'Kos Lama');
  });

  test('add mencegah pengiriman ganda saat proses masih berjalan', () async {
    final completer = Completer<Map<String, dynamic>>();
    var insertCalls = 0;
    final p = OwnerKosProvider(KosRepository(
      currentUserId: () => 'o1',
      byOwnerFetcher: (_) async => [],
      inserter: (payload) {
        insertCalls++;
        return completer.future;
      },
    ));

    const kos = Kos(
      id: '',
      ownerId: '',
      nama: 'Kos Ganda',
      area: 'Singaraja',
      harga: 650000,
      kamarKosong: 2,
      kontak: '08123',
    );

    final first = p.add(kos);
    expect(p.submitting, isTrue);
    final second = await p.add(kos);
    expect(second, isFalse);
    expect(insertCalls, 1);

    completer.complete(_row('k1', 'o1', 'Kos Ganda'));
    expect(await first, isTrue);
    expect(p.submitting, isFalse);
    expect(p.items.length, 1);
  });

  test('update sukses memperbarui item yang sesuai di daftar', () async {
    final p = OwnerKosProvider(KosRepository(
      currentUserId: () => 'o1',
      byOwnerFetcher: (_) async => [
        _row('1', 'o1', 'Kos Pertama'),
        _row('2', 'o1', 'Kos Kedua'),
      ],
      updater: (id, payload) async => {
        ...payload,
        'id': id,
        'owner_id': 'o1',
        'created_at': null,
      },
    ));
    await p.load();

    final ok = await p.update(const Kos(
      id: '1',
      ownerId: 'o1',
      nama: 'Kos Pertama Diubah',
      area: 'Singaraja',
      harga: 900000,
      kamarKosong: 0,
      kontak: '08199',
      fasilitas: ['WiFi', 'AC'],
    ));

    expect(ok, isTrue);
    expect(p.submitting, isFalse);
    expect(p.submitError, isNull);
    expect(p.status, KosStatus.data);
    expect(p.items.length, 2);
    expect(p.items[0].id, '1');
    expect(p.items[0].nama, 'Kos Pertama Diubah');
    expect(p.items[0].harga, 900000);
    expect(p.items[0].penuh, isTrue);
    expect(p.items[1].id, '2');
    expect(p.items[1].nama, 'Kos Kedua');
  });

  test('update gagal jaringan -> submitError terisi, data lama tetap utuh',
      () async {
    final p = OwnerKosProvider(KosRepository(
      currentUserId: () => 'o1',
      byOwnerFetcher: (_) async => [
        _row('1', 'o1', 'Kos Lama'),
      ],
      updater: (_, _) async => throw const SocketException('offline'),
    ));
    await p.load();

    final ok = await p.update(const Kos(
      id: '1',
      ownerId: 'o1',
      nama: 'Kos Gagal Diubah',
      area: 'Denpasar',
      harga: 999000,
      kamarKosong: 0,
      kontak: '08999',
    ));

    expect(ok, isFalse);
    expect(p.submitting, isFalse);
    expect(p.submitError, contains('internet'));
    expect(p.status, KosStatus.data);
    expect(p.items.length, 1);
    expect(p.items.single.nama, 'Kos Lama');
    expect(p.items.single.harga, 500000);
    expect(p.items.single.kamarKosong, 2);
  });

  test('update mencegah pengiriman ganda saat proses masih berjalan', () async {
    final completer = Completer<Map<String, dynamic>>();
    var updateCalls = 0;
    final p = OwnerKosProvider(KosRepository(
      currentUserId: () => 'o1',
      byOwnerFetcher: (_) async => [_row('1', 'o1', 'Kos Lama')],
      updater: (id, payload) {
        updateCalls++;
        return completer.future;
      },
    ));
    await p.load();

    const kos = Kos(
      id: '1',
      ownerId: 'o1',
      nama: 'Kos Baru',
      area: 'Singaraja',
      harga: 650000,
      kamarKosong: 1,
      kontak: '08123',
    );

    final first = p.update(kos);
    expect(p.submitting, isTrue);
    final second = await p.update(kos);
    expect(second, isFalse);
    expect(updateCalls, 1);

    completer.complete(_row('1', 'o1', 'Kos Baru'));
    expect(await first, isTrue);
    expect(p.submitting, isFalse);
    expect(p.items.single.nama, 'Kos Baru');
  });

  test('delete sukses menghapus item yang sesuai dari daftar', () async {
    String? deletedId;
    final p = OwnerKosProvider(KosRepository(
      currentUserId: () => 'o1',
      byOwnerFetcher: (_) async => [
        _row('1', 'o1', 'Kos Pertama'),
        _row('2', 'o1', 'Kos Kedua'),
      ],
      deleter: (id) async {
        deletedId = id;
      },
    ));
    await p.load();

    final ok = await p.delete('1');

    expect(ok, isTrue);
    expect(deletedId, '1');
    expect(p.submitting, isFalse);
    expect(p.submitError, isNull);
    expect(p.status, KosStatus.data);
    expect(p.items.length, 1);
    expect(p.items.single.id, '2');
    expect(p.items.single.nama, 'Kos Kedua');
  });

  test('delete item terakhir mengubah status ke empty', () async {
    final p = OwnerKosProvider(KosRepository(
      currentUserId: () => 'o1',
      byOwnerFetcher: (_) async => [
        _row('1', 'o1', 'Kos Satu-satunya'),
      ],
      deleter: (_) async {},
    ));
    await p.load();

    final ok = await p.delete('1');

    expect(ok, isTrue);
    expect(p.submitting, isFalse);
    expect(p.submitError, isNull);
    expect(p.status, KosStatus.empty);
    expect(p.items, isEmpty);
  });

  test('delete gagal jaringan -> submitError terisi, kos tetap ada', () async {
    final p = OwnerKosProvider(KosRepository(
      currentUserId: () => 'o1',
      byOwnerFetcher: (_) async => [
        _row('1', 'o1', 'Kos Lama'),
      ],
      deleter: (_) async => throw const SocketException('offline'),
    ));
    await p.load();

    final ok = await p.delete('1');

    expect(ok, isFalse);
    expect(p.submitting, isFalse);
    expect(p.submitError, contains('internet'));
    expect(p.status, KosStatus.data);
    expect(p.items.length, 1);
    expect(p.items.single.id, '1');
    expect(p.items.single.nama, 'Kos Lama');
  });

  test('delete mencegah pengiriman ganda saat proses masih berjalan', () async {
    final completer = Completer<void>();
    var deleteCalls = 0;
    final p = OwnerKosProvider(KosRepository(
      currentUserId: () => 'o1',
      byOwnerFetcher: (_) async => [_row('1', 'o1', 'Kos Lama')],
      deleter: (_) {
        deleteCalls++;
        return completer.future;
      },
    ));
    await p.load();

    final first = p.delete('1');
    expect(p.submitting, isTrue);
    final second = await p.delete('1');
    expect(second, isFalse);
    expect(deleteCalls, 1);

    completer.complete();
    expect(await first, isTrue);
    expect(p.submitting, isFalse);
    expect(p.status, KosStatus.empty);
    expect(p.items, isEmpty);
  });
}

