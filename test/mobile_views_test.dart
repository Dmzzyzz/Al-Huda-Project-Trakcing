import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aplication_jaminan/features/dashboard/views/dashboard_view_data.dart';
import 'package:aplication_jaminan/features/dashboard/views/mobile/dashboard_mobile_view.dart';
import 'package:aplication_jaminan/features/master_data/views/mobile/master_data_mobile_view.dart';
import 'package:aplication_jaminan/features/pengikatan/views/mobile/monitoring_pengikatan_mobile_view.dart';
import 'package:aplication_jaminan/features/shared/views/mobile/workflow_mobile_view.dart';
import 'package:aplication_jaminan/features/shared/views/workflow_view_data.dart';

Future<void> _pumpMobile(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));
  await tester.pumpAndSettle();
}

DashboardViewData _dashboardData({required List<Widget> cards}) {
  return DashboardViewData(
    header: const Text('Penugasan & Progres Akta Notaris'),
    metrics: Wrap(
      spacing: 10,
      runSpacing: 10,
      children: const [
        SizedBox(width: 150, height: 80, child: Card(child: Text('KPI 1'))),
        SizedBox(width: 150, height: 80, child: Card(child: Text('KPI 2'))),
        SizedBox(width: 150, height: 80, child: Card(child: Text('KPI 3'))),
        SizedBox(width: 150, height: 80, child: Card(child: Text('KPI 4'))),
      ],
    ),
    quickActions: const Wrap(children: [ActionChip(label: Text('Aksi'))]),
    filterBar: const Wrap(children: [ChoiceChip(label: Text('Semua'), selected: true)]),
    loading: false,
    loadingWidget: const SizedBox.shrink(),
    errorWidget: null,
    emptyWidget: null,
    table: null,
    cards: cards,
    onRefresh: () async {},
  );
}

void main() {
  testWidgets('dashboard mobile tampil satu kolom tanpa overflow', (
    tester,
  ) async {
    await _pumpMobile(
      tester,
      DashboardMobileView(
        data: _dashboardData(
          cards: const [
            Card(child: ListTile(title: Text('No Akad · Anggota'))),
          ],
        ),
      ),
    );

    expect(find.text('Penugasan & Progres Akta Notaris'), findsOneWidget);
    expect(find.text('KPI 1'), findsOneWidget);
    expect(find.text('No Akad · Anggota'), findsOneWidget);
  });

  testWidgets('monitoring pengikatan mobile menampilkan aksi untuk notaris', (
    tester,
  ) async {
    var paymentTapped = false;
    var aktaTapped = false;
    final item = <String, dynamic>{
      'id': 1,
      'no_akad': 'AKD-001',
      'nama_anggota': 'Budi',
      'jenis_pengikatan': 'SKMHT',
      'nominal_pby': 15000000,
      'status_pembayaran': 'BELUM_BAYAR',
      'status_notaris': 'PROSES_NOTARIS',
      'status_cek_akta': 'BELUM_CEK',
      'status_pengiriman': 'BELUM_DIKIRIM',
    };

    await _pumpMobile(
      tester,
      MonitoringPengikatanMobileView(
        items: [item],
        userRole: 'NOTARIS',
        onPayment: (_) => paymentTapped = true,
        onAkta: (_) => aktaTapped = true,
        onRefresh: () async {},
      ),
    );

    expect(find.textContaining('AKD-001'), findsOneWidget);
    expect(find.text('Pembayaran'), findsOneWidget);
    expect(find.text('Cek akta'), findsOneWidget);

    await tester.tap(find.text('Pembayaran'));
    await tester.tap(find.text('Cek akta'));
    expect(paymentTapped, isTrue);
    expect(aktaTapped, isTrue);
  });

  testWidgets('monitoring pengikatan mobile pic hanya boleh cek akta', (
    tester,
  ) async {
    final item = <String, dynamic>{
      'id': 2,
      'no_akad': 'AKD-002',
      'nama_anggota': 'Sari',
      'jenis_pengikatan': 'APHT',
      'nominal_pby': 25000000,
      'status_pembayaran': 'LUNAS',
      'status_notaris': 'SELESAI_NOTARIS',
      'status_cek_akta': 'SESUAI',
      'status_pengiriman': 'TERKIRIM',
    };

    await _pumpMobile(
      tester,
      MonitoringPengikatanMobileView(
        items: [item],
        userRole: 'PIC',
        onPayment: (_) {},
        onAkta: (_) {},
        onRefresh: () async {},
      ),
    );

    expect(find.text('Cek akta'), findsOneWidget);
    expect(find.text('Pembayaran'), findsNothing);
  });

  testWidgets('monitoring pengikatan mobile menampilkan empty state', (
    tester,
  ) async {
    await _pumpMobile(
      tester,
      MonitoringPengikatanMobileView(
        items: const [],
        userRole: 'NOTARIS',
        onPayment: (_) {},
        onAkta: (_) {},
        onRefresh: () async {},
      ),
    );

    expect(find.text('Belum ada data pengikatan.'), findsOneWidget);
  });

  testWidgets('master data mobile menampilkan kartu resource', (tester) async {
    await _pumpMobile(
      tester,
      MasterDataMobileView(
        sections: const [Card(child: ListTile(title: Text('Cabang (2)')))],
        loading: false,
        error: null,
        onRefresh: () async {},
      ),
    );

    expect(find.text('Master Data'), findsOneWidget);
    expect(find.text('Cabang (2)'), findsOneWidget);
  });

  testWidgets('workflow mobile menampilkan heading dan kartu data', (
    tester,
  ) async {
    await _pumpMobile(
      tester,
      WorkflowMobileView(
        data: WorkflowViewData(
          heading: const Text('Penerimaan Jaminan'),
          summaries: const Card(child: Text('Ringkasan')),
          searchField: const TextField(
            decoration: InputDecoration(hintText: 'Cari'),
          ),
          loading: false,
          loadingWidget: const SizedBox.shrink(),
          errorWidget: null,
          emptyWidget: null,
          table: null,
          cards: const [Card(child: ListTile(title: Text('Item 1')))],
          onRefresh: () async {},
        ),
      ),
    );

    expect(find.text('Penerimaan Jaminan'), findsOneWidget);
    expect(find.text('Ringkasan'), findsOneWidget);
    expect(find.text('Item 1'), findsOneWidget);
  });
}
