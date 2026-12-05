import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sekolahku/core/koneksi.dart';
import 'package:sekolahku/widgets/widgets.dart';

void main() {
  setUp(() {
    Koneksi.reset();
    Koneksi.tunda = const Duration(seconds: 2);
  });

  tearDown(() {
    Koneksi.reset();
    Koneksi.probe = (() async => true);
  });

  testWidgets('petunjuk cache saja tidak membuat banner offline bila server '
      'ternyata menjawab', (tester) async {
    var diuji = 0;
    Koneksi.probe = () async {
      diuji++;
      return true; // server hidup walau snapshot datang dari cache
    };

    Koneksi.catat(true);
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    expect(diuji, 1, reason: 'petunjuk cache harus memicu uji nyata ke server');
    expect(Koneksi.offline.value, isFalse,
        reason: 'isFromCache bisa bertahan true walau perangkat online');
  });

  testWidgets('server tidak menjawab -> banner offline, lalu pulih sendiri',
      (tester) async {
    var hidup = false;
    Koneksi.probe = () async => hidup;
    Koneksi.jedaUji = const Duration(seconds: 5);

    Koneksi.catat(true);
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    expect(Koneksi.offline.value, isTrue);

    // Jaringan pulih: uji berkala berikutnya menghilangkan banner sendiri.
    hidup = true;
    await tester.pump(const Duration(seconds: 6));
    await tester.pump();
    expect(Koneksi.offline.value, isFalse);
  });

  testWidgets('snapshot server langsung menghapus status offline',
      (tester) async {
    Koneksi.probe = () async => false;
    Koneksi.catat(true);
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    expect(Koneksi.offline.value, isTrue);

    Koneksi.catat(false);
    expect(Koneksi.offline.value, isFalse);
  });

  testWidgets('KoneksiBanner hanya tampil saat offline', (tester) async {
    Koneksi.probe = () async => false;
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: Column(children: [KoneksiBanner()]))));
    expect(find.textContaining('Mode offline'), findsNothing);

    Koneksi.catat(true);
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    expect(find.textContaining('Mode offline'), findsOneWidget);

    Koneksi.catat(false);
    await tester.pump();
    expect(find.textContaining('Mode offline'), findsNothing);
  });

  testWidgets('denyut pemeriksaan mendeteksi jaringan putus tanpa snapshot',
      (tester) async {
    Koneksi.denyut = const Duration(seconds: 2);
    var hidup = true;
    var uji = 0;
    Koneksi.probe = () async {
      uji++;
      return hidup;
    };

    Koneksi.mulaiPantau();
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    expect(uji, greaterThan(0));
    expect(Koneksi.offline.value, isFalse);

    // Jaringan putus di tengah pemakaian: Firestore diam, denyut tetap tahu.
    hidup = false;
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    expect(Koneksi.offline.value, isTrue);

    // Pulih: denyut berikutnya menghapus banner tanpa reload.
    hidup = true;
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    expect(Koneksi.offline.value, isFalse);

    Koneksi.hentikanPantau();
  });

  testWidgets('AppPage punya tarik-untuk-menyegarkan', (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: AppPage.named('Uji', back: false, children: [Text('isi')])));
    expect(find.byType(RefreshIndicator), findsOneWidget);
    expect(find.text('isi'), findsOneWidget);

    final awal = Segarkan.versi.value;
    await tester.fling(find.text('isi'), const Offset(0, 320), 1200);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(Segarkan.versi.value, greaterThan(awal),
        reason: 'tarik ke bawah harus memicu langganan ulang data');

    // Biarkan timer RefreshIndicator (650 ms) selesai supaya tidak ada timer
    // menggantung saat tes berakhir.
    await tester.pumpAndSettle();
  });
}
