import 'package:flutter_test/flutter_test.dart';

import 'package:sekolahku/models/role.dart';
import 'package:sekolahku/models/user.dart';

/// Kelas ajar menentukan kelas mana yang boleh diinput gurunya, jadi
/// pembacaan/penulisan field ini harus tepat.
void main() {
  group('kelasAjar guru', () {
    test('dibaca dari dokumen Firestore', () {
      final u = AppUser.fromDoc('u1', {
        'email': 'guru@sekolahku.id',
        'name': 'Rina Kartika',
        'role': 'guru',
        'active': true,
        'mapel': ['Matematika'],
        'waliKelas': 'XA',
        'kelasAjar': ['XA', 'XB', 'XC'],
      });
      expect(u.kelasAjar, ['XA', 'XB', 'XC']);
      expect(u.mapel, ['Matematika']);
      expect(u.waliKelas, 'XA');
    });

    test('kosong bila admin belum mengatur', () {
      final u = AppUser.fromDoc('u2', {'role': 'guru', 'name': 'Guru Baru'});
      expect(u.kelasAjar, isEmpty);
    });

    test('toMap hanya menulis kelasAjar bila ada isinya', () {
      const kosong =
          AppUser(uid: 'u3', email: 'a@b.c', name: 'X', role: Role.guru);
      expect(kosong.toMap().containsKey('kelasAjar'), isFalse);

      final isi = kosong.copyWith(kelasAjar: ['XA']);
      expect(isi.toMap()['kelasAjar'], ['XA']);
    });

    test('akun non-guru tidak menyimpan kelas ajar', () {
      const siswa = AppUser(
        uid: 'u4',
        email: 's@b.c',
        name: 'Siswa',
        role: Role.siswa,
        nis: '2526001',
        kelas: 'XA',
      );
      expect(siswa.toMap().containsKey('kelasAjar'), isFalse);
      expect(siswa.kelasAjar, isEmpty);
    });
  });
}
