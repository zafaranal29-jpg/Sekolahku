import 'package:flutter_test/flutter_test.dart';
import 'package:sekolahku/models/academic.dart';
import 'package:sekolahku/models/role.dart';

Grade g(String jenis, double nilai,
        {String mapel = 'Matematika', String kelas = 'XA', String tanggal = '2026-01-01'}) =>
    Grade(
      id: '$mapel-$jenis',
      nis: '2526001',
      kelas: kelas,
      mapel: mapel,
      jenis: jenis,
      nilai: nilai,
      tanggal: DateTime.parse(tanggal),
      guruUid: 'g1',
      guruName: 'Rina',
    );

void main() {
  test('petaNilai: per NIS + komponen, terbaru menang, mapel/kelas lain dibuang',
      () {
    final peta = petaNilai([
      g('UTS', 70, tanggal: '2026-01-01'),
      g('UTS', 90, tanggal: '2026-02-01'),
      g('Tugas', 80),
      g('UTS', 50, kelas: 'XB'),
      g('UTS', 50, mapel: 'PKN'),
    ], 'Matematika', 'XA');
    expect(peta.length, 2);
    expect(peta['2526001|UTS']!.nilai, 90);
    expect(peta['2526001|Tugas']!.nilai, 80);
  });

  test('rekapNilai: komponen kosong dihitung 0, rata-rata dibagi 4', () {
    final r = rekapNilai([g('UTS', 80), g('Tugas', 60)]);
    expect(r.single.mapel, 'Matematika');
    expect(r.single.nilaiKomponen('UTS'), 80);
    expect(r.single.nilaiKomponen('UAS'), 0);
    expect(r.single.nilaiKomponen('Project'), 0);
    expect(r.single.rata, 35); // (80 + 60) / 4
    expect(r.single.terisi, {'UTS', 'Tugas'});
  });

  test('rekapNilai: satu kartu per mapel+kelas walau mapelnya sama', () {
    final r = rekapNilai([
      g('UTS', 80),
      g('UTS', 90, kelas: 'XB'),
      g('UTS', 70, mapel: 'PKN'),
    ]);
    expect(r.length, 3);
    expect([for (final x in r) '${x.mapel}/${x.kelas}'],
        ['Matematika/XA', 'Matematika/XB', 'PKN/XA']);
  });

  test('komponenNilaiList: tepat empat komponen rapor', () {
    expect(komponenNilaiList, ['UTS', 'UAS', 'Project', 'Tugas']);
  });

  test('parseNilai: koma diterima, di luar 0-100 ditolak', () {
    expect(parseNilai('87,5'), 87.5);
    expect(parseNilai('87.5'), 87.5);
    expect(parseNilai('100'), 100);
    expect(parseNilai('0'), 0);
    expect(parseNilai('101'), isNull);
    expect(parseNilai('-5'), isNull);
    expect(parseNilai(''), isNull);
    expect(parseNilai('abc'), isNull);
  });

  test('angkaNilai: desimal bulat tidak pakai koma', () {
    expect(angkaNilai(90), '90');
    expect(angkaNilai(87.5), '87.5');
  });
}
