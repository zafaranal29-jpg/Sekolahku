import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:sekolahku/core/stream_ulang.dart';

void main() {
  test('sumber sekali pakai aman didengarkan ulang', () async {
    var dibuat = 0;

    // Sumber meniru `snapshots()` Firestore: stream sekali-pakai (async*),
    // objek yang sama melempar galat kalau didengarkan dua kali.
    Stream<int> buat() async* {
      dibuat++;
      yield dibuat;
    }

    final aliran = aliranUlang<int>(buat);

    final pertama = <int>[];
    final s1 = aliran.listen(pertama.add);
    await Future<void>.delayed(Duration.zero);
    expect(pertama, [1], reason: 'pendengar pertama membuka sambungan baru');
    expect(dibuat, 1);

    // StreamBuilder lama dilepas (mis. anak daftar dibuang saat digulir jauh).
    await s1.cancel();
    await Future<void>.delayed(Duration.zero);

    // Dibangun lagi: harus jalan tanpa "Stream has already been listened to".
    final kedua = <int>[];
    final s2 = aliran.listen(kedua.add);
    await Future<void>.delayed(Duration.zero);
    expect(kedua, [1, 2],
        reason:
            'nilai terakhir diputar ulang (UI tidak kosong), lalu sumber baru');
    expect(dibuat, 2,
        reason: 'sumber dibuka ulang setelah semua pendengar pergi');

    await s2.cancel();
    await Future<void>.delayed(Duration.zero);

    final ketiga = <int>[];
    final s3 = aliran.listen(ketiga.add);
    await Future<void>.delayed(Duration.zero);
    expect(ketiga, [2, 3]);
    expect(dibuat, 3);
    await s3.cancel();
  });

  test('pendengar baru langsung menerima nilai terakhir', () async {
    // Kasus nyata: elemen StreamBuilder dibuang lalu dibangun lagi selagi
    // sambungan sumber masih hidup. Pengendali siaran biasa akan membuatnya
    // menunggu (ConnectionState.waiting) sampai ada kejadian berikutnya —
    // itulah bug "Tautan anak gagal dimuat" di beranda wali.
    final sumber = StreamController<int>.broadcast();
    final aliran = aliranUlang<int>(() => sumber.stream);

    final a = <int>[];
    final s1 = aliran.listen(a.add);
    sumber.add(11); // data pertama tiba sebelum elemen kedua lahir
    await Future<void>.delayed(Duration.zero);
    expect(a, [11]);

    final b = <int>[];
    final s2 = aliran.listen(b.add); // sumber TIDAK dibuka ulang
    await Future<void>.delayed(Duration.zero);
    expect(b, [11],
        reason: 'pendengar baru tidak menunggu kejadian berikutnya');

    sumber.add(12);
    await Future<void>.delayed(Duration.zero);
    expect(b, [11, 12]);

    await s1.cancel();
    await s2.cancel();
    await sumber.close();
  });

  test('beberapa pendengar sekaligus berbagi satu sambungan', () async {
    var dibuat = 0;
    final sumber = StreamController<int>.broadcast();
    final aliran = aliranUlang<int>(() {
      dibuat++;
      return sumber.stream;
    });

    final a = <int>[];
    final b = <int>[];
    final s1 = aliran.listen(a.add);
    final s2 = aliran.listen(b.add);
    expect(dibuat, 1, reason: 'satu sambungan untuk dua pendengar');
    sumber.add(7);
    await Future<void>.delayed(Duration.zero);
    expect(a, [7]);
    expect(b, [7], reason: 'kedua pendengar menerima nilai yang sama');

    // Satu pendengar pergi: sambungan harus tetap hidup.
    await s1.cancel();
    sumber.add(8);
    await Future<void>.delayed(Duration.zero);
    expect(b, [7, 8],
        reason: 'sambungan tetap hidup selama masih ada pendengar');

    // Pendengar terakhir pergi: sambungan sumber ditutup.
    await s2.cancel();
    await Future<void>.delayed(Duration.zero);
    expect(sumber.hasListener, isFalse,
        reason: 'tidak ada listener Firestore yang menggantung');
    await sumber.close();
  });
}
