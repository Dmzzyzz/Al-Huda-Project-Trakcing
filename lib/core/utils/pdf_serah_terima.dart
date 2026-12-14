import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../models/jaminan_model.dart';

Future<void> printBuktiSerahTerima(
  JaminanModel jaminan, {
  required String namaPetugas,
}) async {
  final document = pw.Document();
  document.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      build: (context) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Center(
            child: pw.Column(
              children: [
                pw.Text(
                  'BUKTI SERAH TERIMA JAMINAN',
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text('No. ${jaminan.noSerahTerima ?? '-'}'),
              ],
            ),
          ),
          pw.SizedBox(height: 28),
          pw.Text(
            'Telah diterima dokumen jaminan dengan data sebagai berikut:',
          ),
          pw.SizedBox(height: 12),
          _row('No. Akad', jaminan.noAkad),
          _row('Nama anggota', jaminan.namaAnggota),
          _row('Nominal pembiayaan', _formatAmount(jaminan.nominalPby)),
          _row('Cabang', jaminan.namaCabang ?? '${jaminan.cabangId}'),
          _row('Tanggal penyerahan', jaminan.tglPenyerahan),
          _row('Status dokumen', jaminan.statusDokumen),
          pw.Spacer(),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _signature('Penerima', namaPetugas),
              _signature('Penyerah', ''),
            ],
          ),
        ],
      ),
    ),
  );
  await Printing.layoutPdf(onLayout: (_) => document.save());
}

pw.Widget _row(String label, String value) => pw.Padding(
  padding: const pw.EdgeInsets.symmetric(vertical: 5),
  child: pw.Row(
    children: [
      pw.SizedBox(width: 150, child: pw.Text(label)),
      pw.Text(':  $value'),
    ],
  ),
);

pw.Widget _signature(String title, String name) => pw.Column(
  children: [
    pw.Text(title),
    pw.SizedBox(height: 64),
    pw.Text(name.isEmpty ? '(____________________)' : name),
  ],
);

String _formatAmount(double value) =>
    'Rp ${value.round().toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (match) => '${match[1]}.')}';
