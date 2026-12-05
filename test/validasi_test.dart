import 'package:flutter_test/flutter_test.dart';
import 'package:sekolahku/core/validasi.dart';

void main() {
  test('email sekolah wajib berdomain @sekolahku.id', () {
    expect(emailSekolah('siswa@sekolahku.id'), isTrue);
    expect(emailSekolah('  Budi@Sekolahku.id '), isTrue, reason: 'spasi & kapital');
    expect(emailSekolah('budi@gmail.com'), isFalse);
    expect(emailSekolah('budi@sekolahku.id.evil.com'), isFalse);
    expect(emailSekolah('budi'), isFalse);
    expect(emailSekolah('@sekolahku.id'), isFalse);
  });

  test('salahEmail memberi pesan yang bisa ditindaklanjuti', () {
    expect(salahEmail(''), 'Email wajib diisi');
    expect(salahEmail('budi'), contains('contoh: nama@sekolahku.id'));
    expect(salahEmail('budi@gmail.com'), 'Pakai email sekolah (@sekolahku.id)');
    expect(salahEmail('budi@sekolahku.id'), isNull);
  });

  test('salahSandi & salahWajib memakai batas minimal', () {
    expect(salahSandi(''), 'Kata sandi wajib diisi');
    expect(salahSandi('123'), 'Kata sandi minimal 6 karakter');
    expect(salahSandi('123456'), isNull);
    expect(salahWajib('  ', 'Nama lengkap'), 'Nama lengkap wajib diisi');
    expect(salahWajib('Al', 'Nama lengkap', min: 3),
        'Nama lengkap minimal 3 karakter');
  });

  test('salahHp menerima 08… dan +62…', () {
    expect(salahHp('081234567890'), isNull);
    expect(salahHp('+62 812 3456 7890'), isNull);
    expect(salahHp('0812'), contains('10–15 digit'));
    expect(salahHp(''), 'Nomor HP wajib diisi');
  });

  test('periksa hanya menandai kolom yang salah', () {
    final email = Kolom('Email sekolah');
    final nama = Kolom('Nama lengkap');
    final sandi = Kolom('Kata sandi');

    final hasil = periksa({
      email: salahEmail('budi@gmail.com'),
      nama: null,
      sandi: salahSandi('123'),
    });

    expect(hasil.jumlah, 2);
    expect(email.salah, isTrue, reason: 'email salah → merah');
    expect(sandi.salah, isTrue);
    expect(nama.salah, isFalse, reason: 'kolom yang benar tidak ikut merah');
    expect(hasil.pesan, startsWith('2 kolom perlu diperbaiki'));
    expect(hasil.pesan, contains('Email sekolah'));
  });

  test('kolom yang diperbaiki langsung bersih, dan ditandai lagi bergetar', () {
    final k = Kolom('Judul');
    periksa({k: 'Judul wajib diisi'});
    expect(k.salah, isTrue);
    final goyangAwal = k.goyang;
    expect(goyangAwal, 1);

    // Ditandai lagi dengan pesan yang sama → tetap bergetar.
    periksa({k: 'Judul wajib diisi'});
    expect(k.goyang, goyangAwal + 1);

    periksa({k: null});
    expect(k.salah, isFalse);
    expect(k.pesan, isNull);
  });

  test('pesan satu kolom menyebut nama kolomnya', () {
    final k = Kolom('NIS anak');
    final hasil = periksa({k: 'NIS anak wajib diisi'});
    expect(hasil.pesan, 'NIS anak belum benar');
  });
}