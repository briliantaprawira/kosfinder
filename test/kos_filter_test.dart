import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos_filter.dart';
import 'package:kosfinder/repositories/kos_repository.dart';

void main() {
  group('KosFilter', () {
    test('filter kosong valid & isEmpty', () {
      expect(KosFilter.empty.isEmpty, true);
      expect(KosFilter.empty.valid, true);
    });

    test('min > maks tidak valid; min == maks valid', () {
      expect(const KosFilter(minHarga: 900, maxHarga: 100).valid, false);
      expect(const KosFilter(minHarga: 100, maxHarga: 100).valid, true);
      expect(const KosFilter(minHarga: 100).valid, true);
    });

    test('reset mengembalikan filter kosong', () {
      const f = KosFilter(minHarga: 1, maxHarga: 2, fasilitas: ['AC']);
      expect(f.isEmpty, false);
      expect(f.reset().isEmpty, true);
    });
  });

  group('KosRepository dengan filter', () {
    test('filter diteruskan utuh (AND: semua fasilitas) bersama area', () async {
      KosFilter? got;
      String? gotArea;
      final repo = KosRepository(
        fetcher: ({areaPattern}) async => fail('tidak boleh dipakai'),
        filteredFetcher: ({areaPattern, required filter}) async {
          got = filter;
          gotArea = areaPattern;
          return [];
        },
      );
      await repo.fetchAll(
        area: 'singaraja',
        filter: const KosFilter(
            minHarga: 100, maxHarga: 900, fasilitas: ['WiFi', 'AC']),
      );
      expect(got!.minHarga, 100);
      expect(got!.maxHarga, 900);
      expect(got!.fasilitas, ['WiFi', 'AC']);
      expect(gotArea, '%singaraja%');
    });

    test('filter kosong memakai query biasa', () async {
      var dipakai = false;
      final repo = KosRepository(
        fetcher: ({areaPattern}) async {
          dipakai = true;
          return [];
        },
        filteredFetcher: ({areaPattern, required filter}) async =>
            fail('tidak boleh dipakai'),
      );
      await repo.fetchAll(filter: KosFilter.empty);
      await repo.fetchAll();
      expect(dipakai, true);
    });

    test('min > maks ditolak tanpa query', () async {
      final repo = KosRepository(
        fetcher: ({areaPattern}) async => fail('tidak boleh dipakai'),
        filteredFetcher: ({areaPattern, required filter}) async =>
            fail('tidak boleh dipakai'),
      );
      expect(
        repo.fetchAll(filter: const KosFilter(minHarga: 9, maxHarga: 1)),
        throwsA(isA<AppException>()),
      );
    });
  });
}

