class EkspedisiLogModel {
  const EkspedisiLogModel({
    required this.id,
    required this.jaminanId,
    required this.tahap,
    required this.bentukDokumen,
    required this.tanggal,
    required this.status,
    this.receivedPicAt,
    this.pickedUpAt,
    this.picId,
    this.namaPic,
    this.ttdPicUrl,
    this.fotoBarangUrl,
    this.catatan,
    this.noAkad,
    this.namaAnggota,
    this.namaCabang,
    this.statusDokumen,
    this.asalLokasi,
    this.tujuanLokasi,
    this.tujuanAlamat,
    this.receivedBy,
    this.namaPenerima,
    this.receivedAt,
    this.catatanPenerimaan,
  });

  final int id;
  final int jaminanId;
  final String tahap;
  final String bentukDokumen;
  final String tanggal;
  final String status;
  final String? receivedPicAt;
  final String? pickedUpAt;
  final int? picId;
  final String? namaPic;
  final String? ttdPicUrl;
  final String? fotoBarangUrl;
  final String? catatan;
  final String? noAkad;
  final String? namaAnggota;
  final String? namaCabang;
  final String? statusDokumen;
  final String? asalLokasi;
  final String? tujuanLokasi;
  final String? tujuanAlamat;
  final int? receivedBy;
  final String? namaPenerima;
  final String? receivedAt;
  final String? catatanPenerimaan;

  factory EkspedisiLogModel.fromJson(Map<String, dynamic> json) =>
      EkspedisiLogModel(
        id: int.tryParse('${json['id']}') ?? 0,
        jaminanId: int.tryParse('${json['jaminan_id']}') ?? 0,
        tahap: '${json['tahap_ekspedisi'] ?? ''}',
        bentukDokumen: '${json['bentuk_dokumen'] ?? ''}',
        tanggal: '${json['tgl_ekspedisi'] ?? ''}',
        status: '${json['status_pengiriman'] ?? ''}',
        receivedPicAt: json['received_pic_at']?.toString(),
        pickedUpAt: json['picked_up_at']?.toString(),
        picId: int.tryParse('${json['pic_id']}'),
        namaPic: json['nama_pic']?.toString(),
        ttdPicUrl: json['ttd_pic_url']?.toString(),
        fotoBarangUrl: json['foto_barang_url']?.toString(),
        catatan: json['catatan']?.toString(),
        noAkad: json['no_akad']?.toString(),
        namaAnggota: json['nama_anggota']?.toString(),
        namaCabang: json['nama_cabang']?.toString(),
        statusDokumen: json['status_dokumen']?.toString(),
        asalLokasi: json['asal_lokasi']?.toString(),
        tujuanLokasi: json['tujuan_lokasi']?.toString(),
        tujuanAlamat: json['tujuan_alamat']?.toString(),
        receivedBy: int.tryParse('${json['received_by']}'),
        namaPenerima: json['nama_penerima']?.toString(),
        receivedAt: json['received_at']?.toString(),
        catatanPenerimaan: json['catatan_penerimaan']?.toString(),
      );
}
