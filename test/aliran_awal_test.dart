import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:sekolahku/core/aliran_awal.dart';

void main() {
  test('baca awal langsung mengirim isi, lalu ikut pembaruan', () async {
    final sumber = StreamController<int>.broadcast();
    final aliran = aliranAwal<int>(
      baca: () async => 1,
      live: sumber.stream,
    );

    final nilai = <int>[];
    aliran.listen(nilai.add);
    await Future<void>.delayed(Duration.zero);
    expect(nilai, [1], reason: 'isi awal dari pembacaan biasa');

    sumber.add(2);
    await Future<void>.delayed(Duration.zero);
    expect(nilai, [1, 2], reason: 'perubahan lanjutan ikut masuk');

    await sumber.close();
  });

  test('baca awal gagal + listener diam -> galat muncul (tidak menggantung)',
      () async {
    // Kasus nyata: izin ditolak / WebChannel macet. Listener tidak pernah
    // mengirim apa pun dan tidak melempar galat.
    final sumber = StreamController<int>.broadcast();
    final aliran = aliranAwal<int>(
      baca: () async => throw Exception('permission-denied'),
      live: sumber.stream,
      batasDiam: const Duration(milliseconds: 300),
    );

    final nilai = <int>[];
    Object? galat;
    aliran.listen(nilai.add, onError: (Object e) => galat = e);

    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(galat, isNull, reason: 'masih dalam batas diam');
    expect(nilai, isEmpty);

    await Future<void>.delayed(const Duration(milliseconds: 400));
    expect(galat, isNotNull,
        reason: 'layar tidak boleh berputar di skeleton selamanya');
    expect(galat.toString(), contains('permission-denied'));

    await sumber.close();
  });

  test('baca awal gagal tapi listener menjawab -> galat tidak dilaporkan',
      () async {
    final sumber = StreamController<int>.broadcast();
    final aliran = aliranAwal<int>(
      baca: () async => throw Exception('network-request-failed'),
      live: sumber.stream,
      batasDiam: const Duration(milliseconds: 200),
    );

    final nilai = <int>[];
    Object? galat;
    aliran.listen(nilai.add, onError: (Object e) => galat = e);

    await Future<void>.delayed(Duration.zero); // beri kesempatan langganan naik
    sumber.add(9);
    await Future<void>.delayed(const Duration(milliseconds: 350));
    expect(nilai, [9]);
    expect(galat, isNull, reason: 'data sudah datang, tidak perlu galat');

    await sumber.close();
  });

  test('ketikaBacaGagal dipanggil supaya banner offline bisa menyala',
      () async {
    final sumber = StreamController<int>.broadcast();
    var dilaporkan = 0;
    final aliran = aliranAwal<int>(
      baca: () async => throw Exception('gagal'),
      live: sumber.stream,
      batasDiam: const Duration(seconds: 30),
      ketikaBacaGagal: (_) => dilaporkan++,
    );
    aliran.listen((_) {});
    await Future<void>.delayed(Duration.zero);
    expect(dilaporkan, 1);
    await sumber.close();
  });
}