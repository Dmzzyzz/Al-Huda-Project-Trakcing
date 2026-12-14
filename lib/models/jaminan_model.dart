class JaminanModel {
  final int id;
  final String noAkad;
  final String namaAnggota;
  final double nominalPby;
  final int cabangId;
  final String? namaCabang;
  final int createdBy;
  final String tglPenyerahan;
  final String? tglAkad;
  final String? jenisJaminan;
  final String? identitasJaminan;
  final String statusAkad;
  final String? noSerahTerima;
  final String jalurProses;
  final String statusDokumen;
  final int? koorId;
  final String? tglCekKoor;
  final String? tglVerifikasi;
  final String? tglMasukBrankas;
  final int? brankasBy;
  final int? validatedBy;
  final String? tglValidasi;
  final String? catatan;
  final String? catatanRevisi;
  final String? statusPengirimanTerakhir;
  final int? pengikatanId;
  final double? pembayaranNominal;
  final List<String> checklistFisik;

  const JaminanModel({
    required this.id,
    required this.noAkad,
    required this.namaAnggota,
    required this.nominalPby,
    required this.cabangId,
    this.namaCabang,
    required this.createdBy,
    required this.tglPenyerahan,
    this.tglAkad,
    this.jenisJaminan,
    this.identitasJaminan,
    this.statusAkad = 'AKTIF',
    this.noSerahTerima,
    required this.jalurProses,
    required this.statusDokumen,
    this.koorId,
    this.tglCekKoor,
    this.tglVerifikasi,
    this.tglMasukBrankas,
    this.brankasBy,
    this.validatedBy,
    this.tglValidasi,
    this.catatan,
    this.catatanRevisi,
    this.statusPengirimanTerakhir,
    this.pengikatanId,
    this.pembayaranNominal,
    this.checklistFisik = const [],
  });

  /// Pembiayaan yang sudah lunas dipindahkan ke riwayat pada dashboard.
  bool get isLunas => statusAkad.toUpperCase() == 'LUNAS';

  bool get isBelumLunas {
    if (isLunas) return false;
    if (jalurProses.toUpperCase() == 'PENGIKATAN') {
      return pengikatanId != null &&
          pembayaranNominal != null &&
          pembayaranNominal! > 0;
    }
    return false;
  }

  factory JaminanModel.fromJson(Map<String, dynamic> json) {
    return JaminanModel(
      id: _toInt(json['id']) ?? 0,
      noAkad: _toCleanString(json['no_akad']) ?? '',
      namaAnggota: _toCleanString(json['nama_anggota']) ?? '',
      nominalPby: _toDouble(json['nominal_pby']) ?? 0.0,
      cabangId: _toInt(json['cabang_id']) ?? 0,
      namaCabang: _toCleanString(json['nama_cabang']),
      createdBy: _toInt(json['created_by']) ?? 0,
      tglPenyerahan: _toCleanString(json['tgl_penyerahan']) ?? '',
      tglAkad: _toCleanString(json['tgl_akad']),
      jenisJaminan: _toCleanString(json['jenis_jaminan']),
      identitasJaminan: _toCleanString(json['identitas_jaminan']),
      statusAkad: _toCleanString(json['status_akad']) ?? 'AKTIF',
      noSerahTerima: _toCleanString(json['no_serah_terima']),
      jalurProses: _toCleanString(json['jalur_proses']) ?? 'BELUM_DITENTUKAN',
      statusDokumen:
          _toCleanString(json['status_dokumen']) ?? 'DITERIMA_CABANG',
      koorId: _toInt(json['koor_id']),
      tglCekKoor: _toCleanString(json['tgl_cek_koor']),
      tglVerifikasi: _toCleanString(json['tgl_verifikasi']),
      tglMasukBrankas: _toCleanString(json['tgl_masuk_brankas']),
      brankasBy: _toInt(json['brankas_by']),
      validatedBy: _toInt(json['validated_by']),
      tglValidasi: _toCleanString(json['tgl_validasi']),
      catatan: _toCleanString(json['catatan']),
      catatanRevisi: _toCleanString(json['catatan_revisi']),
      statusPengirimanTerakhir: _toCleanString(
        json['status_pengiriman_terakhir'],
      ),
      pengikatanId: _toInt(json['pengikatan_id']),
      pembayaranNominal: _toDouble(json['pembayaran_nominal']),
      checklistFisik: json['checklist_fisik'] is List
          ? (json['checklist_fisik'] as List)
                .map((item) => item.toString())
                .toList()
          : const [],
    );
  }

  Map<String, dynamic> toCreateJson() {
    final Map<String, dynamic> payload = {
      'no_akad': noAkad.trim(),
      'nama_anggota': namaAnggota.trim(),
      'nominal_pby': nominalPby,
      'cabang_id': cabangId,
      'created_by': createdBy,
      'tgl_penyerahan': tglPenyerahan.trim(),
      'status_akad': statusAkad,
      'status_dokumen': statusDokumen,
      'jalur_proses': jalurProses,
      'checklist_fisik': checklistFisik,
    };

    if (tglAkad != null && tglAkad!.trim().isNotEmpty) {
      payload['tgl_akad'] = tglAkad!.trim();
    }
    if (jenisJaminan != null && jenisJaminan!.trim().isNotEmpty) {
      payload['jenis_jaminan'] = jenisJaminan!.trim();
    }
    if (identitasJaminan != null && identitasJaminan!.trim().isNotEmpty) {
      payload['identitas_jaminan'] = identitasJaminan!.trim();
    }
    if (noSerahTerima != null && noSerahTerima!.trim().isNotEmpty) {
      payload['no_serah_terima'] = noSerahTerima!.trim();
    }
    if (catatan != null && catatan!.trim().isNotEmpty) {
      payload['catatan'] = catatan!.trim();
    }

    return payload;
  }

  Map<String, dynamic> toUpdateJson() {
    return {
      'id': id,
      'no_akad': noAkad.trim(),
      'nama_anggota': namaAnggota.trim(),
      'nominal_pby': nominalPby,
      'no_serah_terima': noSerahTerima?.trim() ?? '',
      'tgl_penyerahan': tglPenyerahan.trim(),
      'tgl_akad': tglAkad?.trim() ?? '',
      'jenis_jaminan': jenisJaminan?.trim() ?? '',
      'identitas_jaminan': identitasJaminan?.trim() ?? '',
      'status_akad': statusAkad,
      'checklist_fisik': checklistFisik,
      'catatan': catatan?.trim() ?? '',
    };
  }

  JaminanModel copyWith({
    int? id,
    String? noAkad,
    String? namaAnggota,
    double? nominalPby,
    int? cabangId,
    String? namaCabang,
    int? createdBy,
    String? tglPenyerahan,
    String? tglAkad,
    String? jenisJaminan,
    String? identitasJaminan,
    String? statusAkad,
    String? noSerahTerima,
    String? jalurProses,
    String? statusDokumen,
    int? koorId,
    String? tglCekKoor,
    String? tglVerifikasi,
    String? tglMasukBrankas,
    int? brankasBy,
    int? validatedBy,
    String? tglValidasi,
    String? catatan,
    String? catatanRevisi,
    String? statusPengirimanTerakhir,
    List<String>? checklistFisik,
  }) {
    return JaminanModel(
      id: id ?? this.id,
      noAkad: noAkad ?? this.noAkad,
      namaAnggota: namaAnggota ?? this.namaAnggota,
      nominalPby: nominalPby ?? this.nominalPby,
      cabangId: cabangId ?? this.cabangId,
      namaCabang: namaCabang ?? this.namaCabang,
      createdBy: createdBy ?? this.createdBy,
      tglPenyerahan: tglPenyerahan ?? this.tglPenyerahan,
      tglAkad: tglAkad ?? this.tglAkad,
      jenisJaminan: jenisJaminan ?? this.jenisJaminan,
      identitasJaminan: identitasJaminan ?? this.identitasJaminan,
      statusAkad: statusAkad ?? this.statusAkad,
      noSerahTerima: noSerahTerima ?? this.noSerahTerima,
      jalurProses: jalurProses ?? this.jalurProses,
      statusDokumen: statusDokumen ?? this.statusDokumen,
      koorId: koorId ?? this.koorId,
      tglCekKoor: tglCekKoor ?? this.tglCekKoor,
      tglVerifikasi: tglVerifikasi ?? this.tglVerifikasi,
      tglMasukBrankas: tglMasukBrankas ?? this.tglMasukBrankas,
      brankasBy: brankasBy ?? this.brankasBy,
      validatedBy: validatedBy ?? this.validatedBy,
      tglValidasi: tglValidasi ?? this.tglValidasi,
      catatan: catatan ?? this.catatan,
      catatanRevisi: catatanRevisi ?? this.catatanRevisi,
      statusPengirimanTerakhir:
          statusPengirimanTerakhir ?? this.statusPengirimanTerakhir,
      checklistFisik: checklistFisik ?? this.checklistFisik,
    );
  }

  static String? _toCleanString(dynamic value) {
    if (value == null) return null;
    final text = value.toString().trim();
    if (text.isEmpty || text.toLowerCase() == 'null') return null;
    return text;
  }

  static int? _toInt(dynamic value) {
    final clean = _toCleanString(value);
    if (clean == null) return null;
    return int.tryParse(clean) ?? double.tryParse(clean)?.toInt();
  }

  static double? _toDouble(dynamic value) {
    final clean = _toCleanString(value);
    if (clean == null) return null;
    return double.tryParse(clean);
  }
}
