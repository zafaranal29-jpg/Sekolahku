import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sekolahku/core/galat.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sekolahku/widgets/widgets.dart';

void main() {
  test('pesanGalat memetakan kode Firestore ke kalimat Indonesia', () {
    expect(pesanGalat(Exception('x'), aksi: 'menyimpan'),
        'Gagal menyimpan. Silakan coba lagi.');
    expect(pesanGalat(Exception('permission-denied')),
        contains('tidak punya akses'));
    expect(pesanGalat(Exception('network-request-failed')),
        contains('koneksi internet'));
    expect(pesanGalat(Exception('jadwal bentrok')),
        'Jadwal bentrok, pilih jam lain.');
  });

  test('penolakan akses dibedakan dari gangguan jaringan', () {
    final tolak = FirebaseException(
        plugin: 'cloud_firestore', code: 'permission-denied');
    final putus = FirebaseException(
        plugin: 'cloud_firestore', code: 'unavailable');

    expect(judulGalat(tolak), 'Data ini tidak bisa diakses');
    expect(saranGalat(tolak), contains('Hubungi admin'));
    expect(galatPermanen(tolak), isTrue,
        reason: 'mengulang permintaan tidak akan mengubah hasilnya');

    expect(judulGalat(putus), 'Data gagal dimuat');
    expect(saranGalat(putus), contains('Periksa koneksi internet'));
    expect(galatPermanen(putus), isFalse);
  });

  testWidgets('panel galat akses-ditolak tidak menawarkan "Coba lagi"',
      (tester) async {
    final tolak = FirebaseException(
        plugin: 'cloud_firestore', code: 'permission-denied');
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: GalatMuatan.dari(tolak))));

    expect(find.text('Data ini tidak bisa diakses'), findsOneWidget);
    expect(find.textContaining('Hubungi admin'), findsOneWidget);
    expect(find.text('Coba lagi'), findsNothing);
    expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
  });

  testWidgets('TundaGalat mengganti skeleton dengan pesan galat + tombol',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: TundaGalat(
          batas: Duration(seconds: 2),
          child: Text('skeleton'),
        ),
      ),
    ));

    // Sebelum batas waktu: skeleton yang tampil.
    expect(find.text('skeleton'), findsOneWidget);
    expect(find.text('Data gagal dimuat'), findsNothing);

    // Lewat batas waktu: pesan galat + tombol coba lagi.
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('skeleton'), findsNothing);
    expect(find.text('Data gagal dimuat'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
    expect(find.textContaining('Silakan coba lagi'), findsOneWidget);
  });

  testWidgets('AplikasiUlang.mulai menaikkan versi (memicu bangun ulang)',
      (tester) async {
    final awal = AplikasiUlang.versi.value;
    AplikasiUlang.mulai();
    expect(AplikasiUlang.versi.value, awal + 1);
  });
}
