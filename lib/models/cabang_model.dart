class CabangModel {
  const CabangModel({
    required this.id,
    required this.kode,
    required this.nama,
    this.alamat,
    this.telepon,
  });

  final int id;
  final String kode;
  final String nama;
  final String? alamat;
  final String? telepon;

  factory CabangModel.fromJson(Map<String, dynamic> json) => CabangModel(
    id: int.tryParse('${json['id']}') ?? 0,
    kode: '${json['kode_cabang'] ?? ''}',
    nama: '${json['nama_cabang'] ?? ''}',
    alamat: json['alamat']?.toString(),
    telepon: json['telepon']?.toString(),
  );
}
