import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sekolahku/core/theme.dart';
import 'package:sekolahku/views/home/logo_reveal.dart';
import 'package:sekolahku/widgets/animations.dart';

void main() {
  testWidgets('AnimatedCount sampai ke nilai akhir', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: Center(child: AnimatedCount(84.0, decimals: 1))),
    ));
    await tester.pump(const Duration(milliseconds: 60));
    // Belum sampai nilai akhir saat animasi masih berjalan.
    expect(find.text('84.0'), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('84.0'), findsOneWidget);
  });

  testWidgets('FadeSlideIn selesai dengan opacity 1', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: FadeSlideIn(index: 2, child: Text('kartu')),
      ),
    ));
    await tester.pumpAndSettle();
    final op = tester.widget<FadeTransition>(find.byType(FadeTransition).first);
    expect(op.opacity.value, closeTo(1, .01));
    expect(find.text('kartu'), findsOneWidget);
  });

  testWidgets('Transisi masuk: overlay logo muncul lalu hilang', (tester) async {
    var dipanggil = 0;
    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(),
      home: Builder(
        builder: (c) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => playLoginReveal(c, onPeak: () => dipanggil++),
              child: const Text('masuk'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('masuk'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    // Wordmark di overlay transisi ikut tampil.
    expect(find.text('SekolahKu'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(dipanggil, 1);
    // Pembersihan overlay jalan di microtask setelah frame terakhir animasi,
    // jadi butuh satu pump tambahan sebelum widget-nya benar-benar hilang.
    await tester.pump();
    expect(find.text('SekolahKu'), findsNothing);
  });

  testWidgets('Splash boot: logo langsung tampil tanpa tumbuh dari kecil',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(),
      home: LogoReveal(
        mulaiPenuh: true,
        hold: const Duration(milliseconds: 200),
        onDone: () {},
      ),
    ));
    await tester.pump();
    // Lapisan langsung menutup penuh di frame pertama (tanpa fase tumbuh).
    final lapis = tester.widgetList<Opacity>(find.byType(Opacity)).first;
    expect(lapis.opacity, closeTo(1, .01));
    expect(find.text('SekolahKu'), findsOneWidget);
  });

  testWidgets('PressScale mengecil saat ditekan', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: PressScale(
            onTap: () {},
            child: Container(width: 80, height: 40, color: Colors.blue),
          ),
        ),
      ),
    ));
    final gesture = await tester.startGesture(tester.getCenter(find.byType(Container).first));
    await tester.pump(const Duration(milliseconds: 200));
    final scale = tester.widget<AnimatedScale>(find.byType(AnimatedScale));
    expect(scale.scale, lessThan(1));
    await gesture.up();
  });

  testWidgets('Splash: logo besar, nama di bawah logo, titik memuat di bawahnya',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(),
      home: LogoReveal(
        mulaiPenuh: true,
        hold: const Duration(milliseconds: 200),
        onDone: () {},
      ),
    ));
    await tester.pump();

    // Cincin pembungkus logo (permintaan pengguna: logo diperbesar).
    final adaCincin = tester
        .widgetList<SizedBox>(find.byType(SizedBox))
        .any((s) => s.width == 188 && s.height == 188);
    expect(adaCincin, isTrue, reason: 'cincin logo 188x188');

    // Kartu putih 126 dengan padding 13 -> bidang gambar 100x100.
    final gambar = tester.getSize(find.byType(Image));
    expect(gambar.width, closeTo(100, .5));
    expect(gambar.height, closeTo(100, .5));

    // Nama aplikasi tepat di bawah logo (bukan jauh di bawah layar).
    final bawahLogo = tester.getRect(find.byType(Image)).bottom;
    final atasTeks = tester.getRect(find.text('SekolahKu')).top;
    expect(atasTeks, greaterThan(bawahLogo), reason: 'nama di bawah logo');

    // Tiga titik indikator memuat, juga di bawah logo.
    final titik = tester
        .widgetList<Container>(find.byType(Container))
        .where((c) => c.constraints?.maxWidth == 7)
        .length;
    expect(titik, 3, reason: 'tiga titik memuat');
  });
}
