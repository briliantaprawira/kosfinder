class Kos {
  final String id;
  final String ownerId;
  final String nama;
  final String area;
  final int harga;
  final int kamarKosong;
  final String kontak;
  final String? deskripsi;
  final List<String> fasilitas;
  final DateTime? createdAt;

  const Kos({
    required this.id,
    required this.ownerId,
    required this.nama,
    required this.area,
    required this.harga,
    required this.kamarKosong,
    required this.kontak,
    this.deskripsi,
    this.fasilitas = const [],
    this.createdAt,
  });

  bool get penuh => kamarKosong == 0;

  factory Kos.fromJson(Map<String, dynamic> json) {
    return Kos(
      id: json['id'] as String,
      ownerId: json['owner_id'] as String,
      nama: json['nama'] as String,
      area: json['area'] as String,
      harga: (json['harga'] as num).toInt(),
      kamarKosong: (json['kamar_kosong'] as num).toInt(),
      kontak: json['kontak'] as String,
      deskripsi: json['deskripsi'] as String?,
      fasilitas: (json['fasilitas'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
      createdAt: json['created_at'] == null
          ? null
          : DateTime.parse(json['created_at'] as String),
    );
  }

  /// Tanpa `id`, `owner_id`, `created_at`: diisi server (default DB).
  Map<String, dynamic> toJson() => {
        'nama': nama,
        'area': area,
        'harga': harga,
        'kamar_kosong': kamarKosong,
        'kontak': kontak,
        'deskripsi': deskripsi,
        'fasilitas': fasilitas,
      };
}

