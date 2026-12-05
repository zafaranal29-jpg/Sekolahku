import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sekolahku/widgets/widgets.dart';

void main() {
  testWidgets('daftar halaman menyisakan ruang untuk FAB', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: AppPage.named('Dengan FAB',
          back: false,
          fab: fabAdd(() {}),
          children: [const Text('isi')]),
    ));
    var list = tester.widget<ListView>(find.byType(ListView));
    expect((list.padding as EdgeInsets).bottom, 96,
        reason: 'FAB setinggi ~72px menutupi kartu terakhir tanpa ruang ini');

    await tester.pumpWidget(const MaterialApp(
      home: AppPage.named('Tanpa FAB', back: false, children: [Text('isi')]),
    ));
    list = tester.widget<ListView>(find.byType(ListView));
    expect((list.padding as EdgeInsets).bottom, 24);
  });
}
