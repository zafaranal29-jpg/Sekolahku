import 'package:flutter_test/flutter_test.dart';
import 'package:sekolahku/models/academic.dart';

Attendance _a({
  required String nis,
  required String mapel,
  required int pertemuan,
  required String status,
  required DateTime tanggal,
}) =>
    Attendance(
      id: '$nis-$pertemuan',
      nis: nis,
      kelas: 'XA',
      mapel: mapel,
      tanggal: tanggal,
      status: status,
      pertemuan: pertemuan,
      guruUid: 'g1',
      guruName: 'Rina',
    );

void main() {
  test('hurufAbsen memakai huruf awal status', () {
    expect(hurufAbsen('Hadir'), 'H');
    expect(hurufAbsen('Sakit'), 'S');
    expect(hurufAbsen('Izin'), 'I');
    expect(hurufAbsen('Alpa'), 'A');
    expect(hurufAbsen(''), '');
  });

  test('petaAbsen menyaring mapel lain dan memakai catatan terbaru', () {
    final list = [
      _a(nis: '001', mapel: 'Matematika', pertemuan: 1, status: 'Alpa',
          tanggal: DateTime(2026, 1, 5)),
      _a(nis: '001', mapel: 'Matematika', pertemuan: 1, status: 'Hadir',
          tanggal: DateTime(2026, 1, 8)),
      _a(nis: '001', mapel: 'Matematika', pertemuan: 2, status: 'Sakit',
          tanggal: DateTime(2026, 1, 8)),
      _a(nis: '002', mapel: 'Matematika', pertemuan: 1, status: 'Izin',
          tanggal: DateTime(2026, 1, 8)),
      _a(nis: '001', mapel: 'Bahasa Indonesia', pertemuan: 1, status: 'Hadir',
          tanggal: DateTime(2026, 1, 9)),
    ];
    final peta = petaAbsen(list, 'Matematika');

    expect(peta.length, 3, reason: 'mapel lain tidak boleh ikut');
    expect(peta['001|1']!.status, 'Hadir', reason: 'tanggal terbaru menang');
    expect(peta['001|2']!.status, 'Sakit');
    expect(peta['002|1']!.status, 'Izin');
    expect(peta['001|1']!.mapel, 'Matematika');
  });

  test('petaAbsen kosong bila mapel belum punya catatan', () {
    final list = [
      _a(nis: '001', mapel: 'Kriptografi', pertemuan: 1, status: 'Hadir',
          tanggal: DateTime(2026, 1, 5)),
    ];
    expect(petaAbsen(list, 'Matematika'), isEmpty);
  });
}
