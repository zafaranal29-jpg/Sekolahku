import 'package:flutter_test/flutter_test.dart';

import 'package:sekolahku/models/content.dart';
import 'package:sekolahku/models/layanan.dart';
import 'package:sekolahku/models/role.dart';
import 'package:sekolahku/models/session.dart';
import 'package:sekolahku/models/user.dart';

AppUser _user(Role role, {String? kelas, String? nis, String? waliKelas, Jabatan? jabatan}) =>
    AppUser(
      uid: 'uid-${role.name}',
      email: '${role.name}@sekolahku.id',
      name: 'Uji ${role.name}',
      role: role,
      active: true,
      kelas: kelas,
      nis: nis,
      waliKelas: waliKelas,
      jabatan: jabatan,
    );

void main() {
  group('Pemetaan role (PRD §5)', () {
    test('role lama "ortu" dipetakan ke wali', () {
      expect(roleFromName('ortu'), Role.wali);
      expect(roleFromName('wali'), Role.wali);
      expect(roleFromName('guru'), Role.guru);
      expect(roleFromName('tidak-dikenal'), isNull);
    });

    test('label role berbahasa Indonesia', () {
      expect(roleLabel(Role.wali), 'Wali Murid');
      expect(roleLabel(Role.koperasi), 'Koperasi');
    });
  });

  group('Status tambahan akun', () {
    test('guru dengan waliKelas dianggap wali kelas', () {
      final guru = _user(Role.guru, waliKelas: 'VII A');
      expect(guru.isWaliKelas, isTrue);
      expect(guru.infoLine, 'Wali kelas VII A');
    });

    test('siswa dengan jabatan aktif dianggap ketua organisasi', () {
      final siswa = _user(Role.siswa,
          kelas: 'VIII B', jabatan: const Jabatan('osis', 'OSIS'));
      expect(siswa.isKetua, isTrue);
      expect(siswa.infoLine.contains('Ketua OSIS'), isTrue);
    });

    test('jabatan yang sudah berakhir tidak aktif', () {
      final siswa = _user(Role.siswa,
          jabatan: Jabatan('ekskul', 'Basket',
              sampai: DateTime.now().subtract(const Duration(days: 1))));
      expect(siswa.isKetua, isFalse);
    });
  });

  group('Matriks hak akses sesi (PRD §7)', () {
    tearDown(Session.clear);

    test('siswa hanya bisa posting lewat status ketua', () {
      Session.user = _user(Role.siswa, kelas: 'VII A');
      expect(Session.canPost, isFalse);
      Session.user = _user(Role.siswa,
          kelas: 'VII A', jabatan: const Jabatan('ekskul', 'Teater'));
      expect(Session.canPost, isTrue);
      expect(Session.canBook, isTrue);
    });

    test('guru boleh booking & posting, wali murid tidak', () {
      Session.user = _user(Role.guru);
      expect(Session.canPost, isTrue);
      expect(Session.canBook, isTrue);
      Session.user = _user(Role.wali);
      expect(Session.canPost, isFalse);
      expect(Session.canBook, isFalse);
    });

    test('hanya admin & wali kelas yang menyetujui akun/tautan', () {
      Session.user = _user(Role.guru);
      expect(Session.canApproveWali, isFalse);
      Session.user = _user(Role.guru, waliKelas: 'IX C');
      expect(Session.canApproveWali, isTrue);
      expect(Session.canReplyAspiration, isTrue);
    });
  });

  group('Target mading (PRD F1)', () {
    Mading mading({
      String status = 'Terbit',
      String targetType = 'Semua',
      String targetValue = '',
    }) =>
        Mading(
          id: 'm1',
          title: 'Uji',
          body: 'Isi',
          status: status,
          targetType: targetType,
          targetValue: targetValue,
          createdAt: DateTime.now(),
        );

    test('posting belum terbit tidak terlihat', () {
      expect(mading(status: 'Menunggu').visibleTo(_user(Role.siswa)),
          isFalse);
      expect(mading(status: 'Draf').visibleTo(_user(Role.admin)), isFalse);
    });

    test('target semua terlihat oleh semua role', () {
      final m = mading();
      for (final r in Role.values) {
        expect(m.visibleTo(_user(r)), isTrue, reason: 'role $r');
      }
    });

    test('target kelas hanya untuk kelas tersebut', () {
      final m = mading(targetType: 'Kelas', targetValue: 'VII A');
      expect(m.visibleTo(_user(Role.siswa, kelas: 'VII A')), isTrue);
      expect(m.visibleTo(_user(Role.siswa, kelas: 'VIII B')), isFalse);
    });

    test('target role hanya untuk role tersebut', () {
      final m = mading(targetType: 'Role', targetValue: 'guru');
      expect(m.visibleTo(_user(Role.guru)), isTrue);
      expect(m.visibleTo(_user(Role.siswa)), isFalse);
    });
  });

  group('Cek bentrok booking (PRD F6)', () {
    BookingReq booking({
      String id = 'b1',
      String facility = 'aula',
      required DateTime date,
      String start = '08:00',
      String end = '10:00',
      String status = 'Disetujui',
    }) =>
        BookingReq(
          id: id,
          facilityId: facility,
          facilityName: 'Aula',
          date: date,
          start: start,
          end: end,
          purpose: 'Rapat',
          by: 'Guru',
          ownerUid: 'u1',
          status: status,
          createdAt: DateTime.now(),
        );

    final hari = DateTime(2026, 12, 1);

    test('jam bertumpuk terdeteksi bentrok', () {
      final a = booking(date: hari);
      final b = booking(id: 'b2', date: hari, start: '09:00', end: '11:00');
      expect(a.bentrokDengan(b), isTrue);
    });

    test('jam bersambung tidak bentrok', () {
      final a = booking(date: hari);
      final b = booking(id: 'b2', date: hari, start: '10:00', end: '12:00');
      expect(a.bentrokDengan(b), isFalse);
    });

    test('beda hari / beda fasilitas tidak bentrok', () {
      final a = booking(date: hari);
      expect(
          a.bentrokDengan(booking(
              id: 'b2', date: hari.add(const Duration(days: 1)))),
          isFalse);
      expect(
          a.bentrokDengan(booking(id: 'b3', facility: 'lab-ipa', date: hari)),
          isFalse);
    });

    test('booking yang sama tidak dianggap bentrok dengan dirinya', () {
      final a = booking(date: hari);
      expect(a.bentrokDengan(a), isFalse);
    });
  });

  group('Format tanggal Indonesia', () {
    test('fmtDate memakai nama bulan singkat', () {
      expect(fmtDate(DateTime(2026, 11, 27)), '27 Nov 2026');
      expect(fmtDateFull(DateTime(2026, 1, 5)), '5 Januari 2026');
    });

    test('fmtTime memakai dua digit', () {
      expect(fmtTime(DateTime(2026, 1, 1, 7, 5)), '07:05');
    });
  });
}
