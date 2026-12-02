import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sekolahku/core/theme.dart';
import 'package:sekolahku/models/role.dart';
import 'package:sekolahku/models/user.dart';
import 'package:sekolahku/views/profil/profil_screen.dart';

void main() {
  const siswa = AppUser(
    uid: 'u1',
    email: 'siswa@sekolahku.id',
    name: 'Nadia Putri Ramadhani',
    role: Role.siswa,
    active: true,
    nis: '2526001',
    kelas: 'XA',
  );

  /// Layar tinggi supaya seluruh bagian halaman Profil ikut ter-build
  /// (ListView hanya membangun widget yang terlihat).
  Future<void> pumpProfil(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1170, 7800);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(),
      home: const ProfilScreen(user: siswa),
    ));
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('Profil menampilkan identitas & menu akun lengkap',
      (tester) async {
    await pumpProfil(tester);

    // Identitas
    expect(find.text('Nadia Putri Ramadhani'), findsWidgets);
    expect(find.text('siswa@sekolahku.id'), findsWidgets);
    expect(find.text('Ganti foto profil'), findsOneWidget);

    // Grup akun
    expect(find.text('Nama tampilan'), findsOneWidget);
    expect(find.text('Nomor HP'), findsOneWidget);
    expect(find.text('Ganti kata sandi'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);

    // Preferensi + bantuan + keluar
    expect(find.text('Preferensi'), findsOneWidget);
    expect(find.text('Mading & pengumuman'), findsOneWidget);
    expect(find.text('Bantuan & info'), findsOneWidget);
    expect(find.text('Tentang aplikasi'), findsOneWidget);
    expect(find.text('Keluar'), findsWidgets);
  });

  testWidgets('Dialog Tentang aplikasi memakai versi kita, tanpa lisensi',
      (tester) async {
    await pumpProfil(tester);

    await tester.tap(find.text('Tentang aplikasi'));
    await tester.pumpAndSettle();

    expect(find.text('Versi'), findsOneWidget);
    expect(find.text('1.0'), findsOneWidget);
    expect(find.text('Tahun ajaran'), findsOneWidget);
    // Dialog tidak menampilkan tombol lisensi bawaan Flutter.
    expect(find.text('VIEW LICENSES'), findsNothing);
  });

  testWidgets('Tombol Keluar meminta konfirmasi dulu', (tester) async {
    await pumpProfil(tester);

    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();

    expect(find.text('Keluar dari aplikasi?'), findsOneWidget);
    expect(find.text('Batal'), findsOneWidget);
  });

  testWidgets('Toggle preferensi langsung berubah saat disentuh',
      (tester) async {
    await pumpProfil(tester);

    // Semua preferensi default menyala.
    final saklar = find.byType(Switch);
    expect(saklar, findsWidgets);
    expect(tester.widget<Switch>(saklar.first).value, isTrue);

    await tester.tap(saklar.first);
    // Satu frame saja: switch harus sudah berubah, tanpa menunggu Firestore.
    await tester.pump();
    expect(tester.widget<Switch>(saklar.first).value, isFalse,
        reason: 'switch wajib langsung ikut berubah (optimistis)');

    // Balik lagi.
    await tester.tap(saklar.first);
    await tester.pump();
    expect(tester.widget<Switch>(saklar.first).value, isTrue);
  });

  testWidgets('Toggle tidak balik sendiri saat stream kirim objek user baru',
      (tester) async {
    tester.view.physicalSize = const Size(1170, 7800);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // Widget pembungkus yang bisa memaksa rebuild dengan instance AppUser
    // baru (persis seperti StreamBuilder saat dokumen datang lagi).
    final rebuild = ValueNotifier<int>(0);
    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(),
      home: ValueListenableBuilder<int>(
        valueListenable: rebuild,
        builder: (c, _, __) => ProfilScreen(
          user: AppUser(
            uid: siswa.uid,
            email: siswa.email,
            name: siswa.name,
            role: siswa.role,
            active: siswa.active,
            nis: siswa.nis,
            kelas: siswa.kelas,
          ),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 300));

    final saklar = find.byType(Switch).first;
    expect(tester.widget<Switch>(saklar).value, isTrue);
    await tester.tap(saklar);
    await tester.pump();
    expect(tester.widget<Switch>(saklar).value, isFalse);

    // Dokumen user "datang lagi" dengan nilai lama: pilihan user bertahan.
    rebuild.value++;
    await tester.pump();
    expect(tester.widget<Switch>(saklar).value, isFalse,
        reason: 'pilihan user tidak boleh di-reset oleh emit stream');
  });
}