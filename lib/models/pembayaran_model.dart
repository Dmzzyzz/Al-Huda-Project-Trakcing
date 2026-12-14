class PembayaranModel {
  const PembayaranModel({
    required this.id,
    required this.pengikatanId,
    required this.nominalBayar,
    required this.status,
    this.tanggalBayar,
    this.buktiBayarUrl,
  });

  final int id;
  final int pengikatanId;
  final double nominalBayar;
  final String status;
  final String? tanggalBayar;
  final String? buktiBayarUrl;

  factory PembayaranModel.fromJson(Map<String, dynamic> json) =>
      PembayaranModel(
        id: int.tryParse('${json['id']}') ?? 0,
        pengikatanId: int.tryParse('${json['pengikatan_id']}') ?? 0,
        nominalBayar: double.tryParse('${json['nominal_bayar']}') ?? 0,
        status: '${json['status_pembayaran'] ?? 'BELUM_BAYAR'}',
        tanggalBayar: json['tgl_bayar']?.toString(),
        buktiBayarUrl: json['bukti_bayar_url']?.toString(),
      );
}
