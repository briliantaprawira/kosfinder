import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/repositories/kos_repository.dart';

void main() {
  test('fetchAll sukses mengembalikan daftar Kos', () async {
    final repo = KosRepository(
      fetcher: () async => [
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

  test('fetchAll error jaringan -> AppException berpesan Indonesia', () async {
    final repo = KosRepository(
      fetcher: () async => throw const SocketException('offline'),
    );
    expect(
      repo.fetchAll(),
      throwsA(isA<AppException>().having((e) => e.message, 'message',
          contains('Tidak dapat terhubung'))),
    );
  });
}

