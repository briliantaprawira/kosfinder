import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';

Map<String, dynamic> _row() => {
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

void main() {
  test('status awal loading', () {
    final p = KosProvider(KosRepository(fetcher: ({areaPattern}) async => []));
    expect(p.status, KosStatus.loading);
  });

  test('load sukses -> data', () async {
    final p = KosProvider(KosRepository(fetcher: ({areaPattern}) async => [_row()]));
    await p.load();
    expect(p.status, KosStatus.data);
    expect(p.items.length, 1);
  });

  test('load kosong -> empty', () async {
    final p = KosProvider(KosRepository(fetcher: ({areaPattern}) async => []));
    await p.load();
    expect(p.status, KosStatus.empty);
    expect(p.items, isEmpty);
  });

  test('setArea memuat ulang dengan area; kosong = semua', () async {
    final patterns = <String?>[];
    final p = KosProvider(KosRepository(fetcher: ({areaPattern}) async {
      patterns.add(areaPattern);
      return [_row()];
    }));
    await p.setArea('singaraja');
    await p.setArea('');
    expect(p.area, '');
    expect(patterns, ['%singaraja%', null]);
    expect(p.status, KosStatus.data);
  });

  test('loadDetail: ada, tidak ada, error', () async {
    Map<String, dynamic>? result = _row();
    var fail = false;
    final p = KosProvider(KosRepository(byIdFetcher: (id) async {
      if (fail) throw const SocketException('x');
      return result;
    }));
    await p.loadDetail('1');
    expect(p.detailStatus, KosStatus.data);
    expect(p.detail?.nama, 'Kos A');

    result = null;
    await p.loadDetail('1');
    expect(p.detailStatus, KosStatus.empty);
    expect(p.detail, isNull);

    fail = true;
    await p.loadDetail('1');
    expect(p.detailStatus, KosStatus.error);
    expect(p.detailError, contains('internet'));
  });

  test('load gagal -> error, lalu load lagi (coba lagi) pulih', () async {
    var fail = true;
    final p = KosProvider(KosRepository(fetcher: ({areaPattern}) async {
      if (fail) throw const SocketException('x');
      return [_row()];
    }));
    final states = <KosStatus>[];
    p.addListener(() => states.add(p.status));

    await p.load();
    expect(p.status, KosStatus.error);
    expect(p.errorMessage, contains('internet'));

    fail = false;
    await p.load();
    expect(p.status, KosStatus.data);
    expect(p.errorMessage, isNull);
    expect(states, contains(KosStatus.loading));
  });

  test('pencarian cepat: respons lama tidak menimpa hasil terbaru', () async {
    final first = Completer<List<Map<String, dynamic>>>();
    final second = Completer<List<Map<String, dynamic>>>();
    var call = 0;
    final p = KosProvider(KosRepository(fetcher: ({areaPattern}) {
      call++;
      return call == 1 ? first.future : second.future;
    }));

    final f1 = p.setArea('s');
    final f2 = p.setArea('singaraja');

    second.complete([
      {..._row(), 'id': '2', 'nama': 'Kos Baru'}
    ]);
    await f2;
    expect(p.items.single.nama, 'Kos Baru');

    first.complete([
      {..._row(), 'id': '1', 'nama': 'Kos Lama'}
    ]);
    await f1;
    expect(p.items.single.nama, 'Kos Baru');
  });
}


