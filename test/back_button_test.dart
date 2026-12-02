import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sekolahku/views/layanan/layanan_screen.dart';
import 'package:sekolahku/widgets/widgets.dart';

/// Regresi: layar yang bisa dibuka sebagai tab *dan* sebagai halaman baru
/// (Kalender, Mading) dulu mematikan tombol kembali, sehingga setelah dibuka
/// dari Menu pengguna tidak punya jalan pulang.
void main() {
  testWidgets('AppPage menampilkan tombol kembali hanya saat bisa pop',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (c) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => Navigator.push(
                c,
                MaterialPageRoute(
                    builder: (_) => const AppPage('Kalender', [Text('isi')])),
              ),
              child: const Text('buka'),
            ),
          ),
        ),
      ),
    ));

    // Halaman akar (tab): tidak ada tombol kembali.
    expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);

    // Setelah ditumpuk sebagai halaman baru: tombol kembali muncul.
    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);

    // Tombol kembali berfungsi.
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.text('buka'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);
  });

  testWidgets('LayananScreen yang dibuka dari menu punya tombol kembali',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (c) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => Navigator.push(c,
                  MaterialPageRoute(builder: (_) => const LayananScreen())),
              child: const Text('pusat layanan'),
            ),
          ),
        ),
      ),
    ));

    await tester.tap(find.text('pusat layanan'));
    await tester.pumpAndSettle();

    expect(find.text('Layanan'), findsWidgets);
    expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.text('pusat layanan'), findsOneWidget);
  });
}
