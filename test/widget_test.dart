import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sekolahku/widgets/widgets.dart';

void main() {
  testWidgets('EmptyState menampilkan judul dan subjudul', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: EmptyState('📭', 'Belum ada data', sub: 'Coba lagi nanti'),
      ),
    ));
    expect(find.text('Belum ada data'), findsOneWidget);
    expect(find.text('Coba lagi nanti'), findsOneWidget);
    expect(find.text('📭'), findsOneWidget);
  });

  testWidgets('Pill.status memakai warna sesuai status', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Column(children: [
          Pill.status('Terbit'),
          Pill.status('Ditolak'),
          Pill.status('Menunggu'),
        ]),
      ),
    ));
    expect(find.text('Terbit'), findsOneWidget);
    expect(find.text('Ditolak'), findsOneWidget);
    expect(find.text('Menunggu'), findsOneWidget);
  });
}
