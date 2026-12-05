import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sekolahku/views/auth/auth_screen.dart';

/// Uji perilaku form: yang ditolak hanya kolom yang salah.
///
/// Dulu form daftar wali murid hanya menampilkan satu pesan
/// "Lengkapi data pendaftaran wali murid" tanpa menunjuk kolom mana —
/// pengguna sudah mengisi semuanya tapi tetap ditolak tanpa tahu sebabnya.
void main() {
  /// Layar uji dibuat tinggi supaya seluruh form (login & daftar) muat tanpa
  /// perlu digulir; ukuran bawaan 800x600 membuat tombol di bawah keluar layar.
  Future<void> pasang(WidgetTester tester) async {
    tester.view.physicalSize = const Size(520, 1700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: AuthScreen()));
    await tester.pump(const Duration(milliseconds: 600));
  }

  Future<void> bukaDaftar(WidgetTester tester) async {
    await pasang(tester);
    // Tekan tombol langsung (hit-test di layar uji tidak selalu pas);
    // yang diuji di sini perilaku form, bukan posisi tombol.
    tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed!();
    await tester.pumpAndSettle();
    expect(find.text('Daftar Wali Murid'), findsOneWidget);
  }

  testWidgets('kolom kosong ditandai satu per satu, bukan pesan umum',
      (tester) async {
    await bukaDaftar(tester);
    await tester.tap(find.text('Daftar Sekarang'));
    await tester.pump(const Duration(milliseconds: 500));

    // Pesan umum lama tidak boleh muncul lagi.
    expect(find.text('Lengkapi data pendaftaran wali murid'), findsNothing);

    // Pesan per kolom muncul di bawah kolomnya masing-masing.
    expect(find.text('Nama lengkap wajib diisi'), findsOneWidget);
    expect(find.text('Email wajib diisi'), findsOneWidget);
    expect(find.text('Kata sandi wajib diisi'), findsOneWidget);
    expect(find.text('Nama anak wajib diisi'), findsOneWidget);
    expect(find.text('NIS anak wajib diisi'), findsOneWidget);
    expect(find.text('Pilih kelas anak'), findsOneWidget);
  });

  testWidgets('form daftar hanya menerima email @sekolahku.id', (tester) async {
    await bukaDaftar(tester);
    await tester.enterText(
        find.widgetWithText(TextField, 'nama@sekolahku.id'), 'budi@gmail.com');
    await tester.tap(find.text('Daftar Sekarang'));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Pakai email sekolah (@sekolahku.id)'), findsOneWidget);
    // Kolom yang diketik tidak boleh berubah jadi "wajib diisi".
    expect(find.text('Email wajib diisi'), findsNothing);
  });

  testWidgets('login menolak NIS / email non-sekolah', (tester) async {
    await pasang(tester);

    // Label kolom login sudah bukan "Email / NIS / NIP" lagi.
    expect(find.text('EMAIL / NIS / NIP'), findsNothing);
    expect(find.text('EMAIL SEKOLAH'), findsOneWidget);

    await tester.enterText(
        find.widgetWithText(TextField, 'nama@sekolahku.id'), '2526001');
    await tester.enterText(
        find.widgetWithText(TextField, 'Masukkan kata sandi Anda'), 'rahasia');
    await tester.tap(find.text('Masuk'));
    await tester.pump(const Duration(milliseconds: 500));

    // NIS ditolak sebagai email, dan pesannya menyebut format yang benar.
    expect(find.textContaining('Format email belum benar'), findsOneWidget);
    expect(find.textContaining('nama@sekolahku.id'), findsWidgets);
  });

  testWidgets('deskripsi halaman masuk sudah diganti', (tester) async {
    await pasang(tester);

    expect(find.text('Komunikasi dan administrasi sekolah.'), findsOneWidget);
    expect(
        find.text(
            'Pantau kehadiran, nilai, dan informasi sekolah dengan mudah dan aman.'),
        findsNothing);
  });

  testWidgets('logo halaman masuk diperbesar (168x168)', (tester) async {
    tester.view.physicalSize = const Size(520, 1700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(const MaterialApp(home: AuthScreen()));
    await tester.pump(const Duration(milliseconds: 600));

    final adaKartu = tester
        .widgetList<Container>(find.byType(Container))
        .any((c) => c.constraints?.maxWidth == 168 && c.constraints?.maxHeight == 168);
    expect(adaKartu, isTrue, reason: 'kartu logo 168x168');
    expect(find.text('SEKOLAHKU'), findsOneWidget);
  });
}
