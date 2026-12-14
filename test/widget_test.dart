import 'package:aplication_jaminan/app.dart';
import 'package:aplication_jaminan/core/routing/app_router.dart';
import 'package:aplication_jaminan/core/utils/currency_formatter.dart';
import 'package:aplication_jaminan/core/utils/date_formatter.dart';
import 'package:aplication_jaminan/models/ekspedisi_log_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('login page is the unauthenticated entry point', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const JaminanApp());
    await tester.pumpAndSettle();

    expect(find.text('Sistem Penjaminan'), findsOneWidget);
    expect(find.text('Username atau email'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
  });

  test('role guard restricts master data to admin pusat', () {
    expect(AppRouter.canAccess('master', 'ADMIN_PUSAT'), isTrue);
    expect(AppRouter.canAccess('master', 'ADMIN_CABANG'), isFalse);
    expect(AppRouter.canAccess('dashboard', 'PIC'), isTrue);
  });

  test('formatters handle rupiah and ISO date input', () {
    expect(formatRupiah(1250000), 'Rp 1.250.000');
    expect(formatRupiah(-2000), '-Rp 2.000');
    expect(formatDate('2026-12-04'), '04/12/2026');
    expect(formatDate('unknown'), 'unknown');
  });

  test('expedition task includes shipment and member locations', () {
    final task = EkspedisiLogModel.fromJson({
      'id': 12,
      'jaminan_id': 34,
      'tahap_ekspedisi': 'KE_PUSAT',
      'bentuk_dokumen': 'FISIK',
      'tgl_ekspedisi': '2026-12-04 10:00:00',
      'status_pengiriman': 'DIKIRIM',
      'no_akad': 'AKAD-01',
      'nama_anggota': 'Anggota Uji',
      'asal_lokasi': 'Cabang Bandung',
      'tujuan_lokasi': 'Kantor Pusat',
    });

    expect(task.noAkad, 'AKAD-01');
    expect(task.asalLokasi, 'Cabang Bandung');
    expect(task.tujuanLokasi, 'Kantor Pusat');
    expect(task.status, 'DIKIRIM');
  });
}
