/// Validator kolom form tambah/ubah kos (US06/US07).
class KosFormValidator {
  const KosFormValidator._();

  static String? validateNama(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Nama kos wajib diisi.';
    }
    return null;
  }

  static String? validateArea(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Area wajib diisi.';
    }
    return null;
  }

  static String? validateKontak(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Kontak wajib diisi.';
    }
    return null;
  }

  static String? validateHarga(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Harga wajib diisi.';
    }
    final harga = int.tryParse(text);
    if (harga == null) {
      return 'Harga harus berupa angka bulat.';
    }
    if (harga <= 0) {
      return 'Harga harus lebih dari 0.';
    }
    return null;
  }

  static String? validateKamarKosong(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Jumlah kamar kosong wajib diisi.';
    }
    final kamar = int.tryParse(text);
    if (kamar == null) {
      return 'Jumlah kamar kosong harus berupa angka bulat.';
    }
    if (kamar < 0) {
      return 'Jumlah kamar kosong tidak boleh negatif.';
    }
    return null;
  }
}

