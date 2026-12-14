class PengikatanModel {
  const PengikatanModel({
    required this.id,
    required this.jaminanId,
    required this.jenis,
    required this.notaris,
    required this.statusNotaris,
    required this.statusCekAkta,
    this.biaya,
    this.tanggalDaftar,
    this.tanggalJadi,
  });

  final int id;
  final int jaminanId;
  final String jenis;
  final String notaris;
  final String statusNotaris;
  final String statusCekAkta;
  final double? biaya;
  final String? tanggalDaftar;
  final String? tanggalJadi;

  factory PengikatanModel.fromJson(Map<String, dynamic> json) =>
      PengikatanModel(
        id: int.tryParse('${json['id']}') ?? 0,
        jaminanId: int.tryParse('${json['jaminan_id']}') ?? 0,
        jenis: '${json['jenis_pengikatan'] ?? json['jenis'] ?? ''}',
        notaris: '${json['nama_notaris'] ?? json['notaris'] ?? ''}',
        statusNotaris: '${json['status_notaris'] ?? 'MENUNGGU'}',
        statusCekAkta: '${json['status_cek_akta'] ?? 'MENUNGGU'}',
        biaya: double.tryParse('${json['biaya_pengikatan']}'),
        tanggalDaftar: json['tgl_daftar']?.toString(),
        tanggalJadi: json['tgl_jadi']?.toString(),
      );
}
