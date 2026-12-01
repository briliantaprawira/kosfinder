/// Fasilitas yang diizinkan (sesuai skema database).
const List<String> kFasilitasOptions = [
  'WiFi',
  'AC',
  'Kamar Mandi Dalam',
  'Parkir',
];

/// Filter daftar kos: rentang harga & fasilitas (semua fasilitas harus ada = AND).
class KosFilter {
  final int? minHarga;
  final int? maxHarga;
  final List<String> fasilitas;

  const KosFilter({this.minHarga, this.maxHarga, this.fasilitas = const []});

  /// Filter kosong (tidak membatasi apa pun).
  static const KosFilter empty = KosFilter();

  bool get isEmpty =>
      minHarga == null && maxHarga == null && fasilitas.isEmpty;

  /// Tidak valid bila harga negatif atau min > maks.
  bool get valid {
    final min = minHarga;
    final max = maxHarga;
    if (min != null && min < 0) return false;
    if (max != null && max < 0) return false;
    if (min != null && max != null && min > max) return false;
    return true;
  }

  /// Mengembalikan filter kosong.
  KosFilter reset() => empty;
}

