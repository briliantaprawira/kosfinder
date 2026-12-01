import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';

void main() {
  final json = {
    'id': 'a1',
    'owner_id': 'o1',
    'nama': 'Kos Melati',
    'area': 'Singaraja',
    'harga': 750000,
    'kamar_kosong': 2,
    'kontak': '0812',
    'deskripsi': null,
    'fasilitas': ['WiFi', 'AC'],
    'created_at': '2026-12-01T00:00:00Z',
  };

  test('fromJson mem-parsing semua kolom', () {
    final k = Kos.fromJson(json);
    expect(k.id, 'a1');
    expect(k.nama, 'Kos Melati');
    expect(k.harga, 750000);
    expect(k.kamarKosong, 2);
    expect(k.deskripsi, isNull);
    expect(k.fasilitas, ['WiFi', 'AC']);
    expect(k.createdAt, isNotNull);
  });

  test('fasilitas null menjadi list kosong', () {
    final k = Kos.fromJson({...json, 'fasilitas': null});
    expect(k.fasilitas, isEmpty);
  });

  test('penuh true saat kamar 0, false selain itu', () {
    expect(Kos.fromJson({...json, 'kamar_kosong': 0}).penuh, isTrue);
    expect(Kos.fromJson(json).penuh, isFalse);
  });

  test('toJson memakai nama kolom DB tanpa owner_id', () {
    final m = Kos.fromJson(json).toJson();
    expect(m['kamar_kosong'], 2);
    expect(m['fasilitas'], ['WiFi', 'AC']);
    expect(m.containsKey('owner_id'), isFalse);
    expect(m.containsKey('id'), isFalse);
  });
}

