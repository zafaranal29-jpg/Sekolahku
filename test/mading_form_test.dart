import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sekolahku/views/mading/mading_screen.dart';

void main() {
  testWidgets('Form mading punya foto + lampiran file (PRD F1)',
      (tester) async {
    // Viewport tinggi supaya seluruh isi form ikut dibangun (ListView lazy
    // hanya membangun item yang terlihat).
    tester.view.physicalSize = const Size(1000, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MaterialApp(home: MadingForm()));
    await tester.pump(const Duration(milliseconds: 300));

    // Bagian foto (PhotoPicker) dan lampiran file harus tersedia.
    expect(find.text('Gambar (opsional)'), findsOneWidget);
    expect(find.text('Lampiran file (opsional · maks 5 MB)'), findsOneWidget);
    expect(find.text('Tambah foto / lampiran'), findsOneWidget);
    expect(find.text('Tambah lampiran (PDF/dokumen)'), findsOneWidget);
    expect(find.text('Kirim posting'), findsOneWidget);
  });
}