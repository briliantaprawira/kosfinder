import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/validators/kos_form_validator.dart';

void main() {
  group('KosFormValidator.validateNama', () {
    test('valid bila tidak kosong', () {
      expect(KosFormValidator.validateNama('Kos Melati'), isNull);
      expect(KosFormValidator.validateNama('  Kos A  '), isNull);
    });

    test('tidak valid bila null, kosong, atau spasi saja', () {
      expect(KosFormValidator.validateNama(null), isNotNull);
      expect(KosFormValidator.validateNama(''), isNotNull);
      expect(KosFormValidator.validateNama('   '), isNotNull);
    });
  });

  group('KosFormValidator.validateArea', () {
    test('valid bila tidak kosong', () {
      expect(KosFormValidator.validateArea('Singaraja'), isNull);
      expect(KosFormValidator.validateArea('  Banyuasri '), isNull);
    });

    test('tidak valid bila null, kosong, atau spasi saja', () {
      expect(KosFormValidator.validateArea(null), isNotNull);
      expect(KosFormValidator.validateArea(''), isNotNull);
      expect(KosFormValidator.validateArea('   '), isNotNull);
    });
  });

  group('KosFormValidator.validateKontak', () {
    test('valid bila teks tidak kosong (tanpa validasi format)', () {
      expect(KosFormValidator.validateKontak('08123456789'), isNull);
      expect(KosFormValidator.validateKontak('WA: 0812-3456'), isNull);
    });

    test('tidak valid bila null, kosong, atau spasi saja', () {
      expect(KosFormValidator.validateKontak(null), isNotNull);
      expect(KosFormValidator.validateKontak(''), isNotNull);
      expect(KosFormValidator.validateKontak('   '), isNotNull);
    });
  });

  group('KosFormValidator.validateHarga', () {
    test('valid bila integer > 0', () {
      expect(KosFormValidator.validateHarga('1'), isNull);
      expect(KosFormValidator.validateHarga('750000'), isNull);
      expect(KosFormValidator.validateHarga(' 500000 '), isNull);
    });

    test('tidak valid bila kosong, bukan integer, 0, atau negatif', () {
      expect(KosFormValidator.validateHarga(null), isNotNull);
      expect(KosFormValidator.validateHarga(''), isNotNull);
      expect(KosFormValidator.validateHarga('   '), isNotNull);
      expect(KosFormValidator.validateHarga('abc'), isNotNull);
      expect(KosFormValidator.validateHarga('500.5'), isNotNull);
      expect(KosFormValidator.validateHarga('0'), isNotNull);
      expect(KosFormValidator.validateHarga('-100000'), isNotNull);
    });
  });

  group('KosFormValidator.validateKamarKosong', () {
    test('valid bila integer >= 0', () {
      expect(KosFormValidator.validateKamarKosong('0'), isNull);
      expect(KosFormValidator.validateKamarKosong('3'), isNull);
      expect(KosFormValidator.validateKamarKosong(' 10 '), isNull);
    });

    test('tidak valid bila kosong, bukan integer, atau negatif', () {
      expect(KosFormValidator.validateKamarKosong(null), isNotNull);
      expect(KosFormValidator.validateKamarKosong(''), isNotNull);
      expect(KosFormValidator.validateKamarKosong('   '), isNotNull);
      expect(KosFormValidator.validateKamarKosong('dua'), isNotNull);
      expect(KosFormValidator.validateKamarKosong('1.5'), isNotNull);
      expect(KosFormValidator.validateKamarKosong('-1'), isNotNull);
    });
  });
}

