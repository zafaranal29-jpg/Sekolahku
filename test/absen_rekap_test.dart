import 'package:flutter_test/flutter_test.dart';
import 'package:sekolahku/models/academic.dart';

Attendance a(String mapel, int pertemuan, String status,
        {String tanggal = '2026-01-01', String kelas = 'XA'}) =>
    Attendance(
      id: '$mapel-$pertemuan',
      nis: '2526001',
      kelas: kelas,
      mapel: mapel,
      tanggal: DateTime.parse(tanggal),
      status: status,
      pertemuan: pertemuan,
      guruUid: 'g1',
      guruName: 'Rina',
    );

void main() {
  test('absenTerbaru: satu catatan per pertemuan, terbaru menang', () {
    final u = absenTerbaru([
      a('Matematika', 1, 'Alpa', tanggal: '2026-01-01'),
      a('Matematika', 1, 'Hadir', tanggal: '2026-03-01'),
      a('Kriptografi', 1, 'Hadir'),
    ]);
    expect(u.length, 2);
    expect(u.firstWhere((x) => x.mapel == 'Matematika').status, 'Hadir');
  });

  test('rekapPerMapel: persen + jumlah tiap status', () {
    final r = rekapPerMapel([
      a('Kriptografi', 1, 'Hadir'),
      a('Kriptografi', 2, 'Alpa'),
      a('Kriptografi', 3, 'Izin'),
      a('Jaringan Mobile', 1, 'Hadir'),
    ]);
    expect(r.length, 2);
    expect(r.first.mapel, 'Jaringan Mobile'); // urut alfabet
    expect(r.first.persen, 100);
    expect(r.last.persen, 33);
    expect(r.last.hitung, {'Hadir': 1, 'Alpa': 1, 'Izin': 1});
  });

  test('rekapPerMapel: satu pertemuan dihitung sekali, catatan terbaru menang',
      () {
    final r = rekapPerMapel([
      a('Matematika', 1, 'Alpa', tanggal: '2026-01-01'),
      a('Matematika', 1, 'Hadir', tanggal: '2026-02-01'),
      a('Matematika', 2, 'Hadir'),
    ]);
    expect(r.single.total, 2);
    expect(r.single.persen, 100);
    expect(r.single.hitung['Alpa'], isNull);
  });
}
