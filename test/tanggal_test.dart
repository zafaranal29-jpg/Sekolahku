import 'package:flutter_test/flutter_test.dart';
import 'package:sekolahku/models/role.dart';

void main() {
  test('fmtRelative memakai satuan yang masuk akal', () {
    final now = DateTime.now();
    expect(fmtRelative(now), 'Baru saja');
    expect(fmtRelative(now.subtract(const Duration(minutes: 12))),
        '12 menit lalu');
    expect(fmtRelative(now.subtract(const Duration(hours: 5))), '5 jam lalu');
    expect(fmtRelative(now.subtract(const Duration(days: 4))), '4 hari lalu');
    // Lebih dari sepekan → tanggal absolut, bukan "12 hari lalu".
    expect(fmtRelative(now.subtract(const Duration(days: 40))),
        fmtDate(now.subtract(const Duration(days: 40))));
  });

  test('fmtRelative menyebut "Kemarin" lengkap dengan jam', () {
    final kemarin = DateTime.now().subtract(const Duration(hours: 30));
    final teks = fmtRelative(kemarin);
    expect(teks.startsWith('Kemarin · '), isTrue, reason: teks);
    expect(teks, contains(fmtTime(kemarin)));
  });

  test('fmtDate / fmtDateFull / fmtDateTime konsisten', () {
    final d = DateTime(2026, 11, 15, 8, 5);
    expect(fmtDate(d), '15 Nov 2026');
    expect(fmtDateFull(d), '15 November 2026');
    expect(fmtTime(d), '08:05');
    expect(fmtDateTime(d), '15 Nov 2026 · 08:05');
  });
}
