// Aturan validasi + penanda kolom form.
//
// Dipisah dari UI supaya aturannya bisa diuji tanpa widget, dan pesannya
// dipakai bersama oleh layar Masuk, Daftar Wali Murid, serta semua formulir
// lain di aplikasi.
//
// Cara pakai di layar:
//   final _cEmail = Kolom('Email sekolah');
//   ...
//   Field('Email sekolah', controller: email, kolom: _cEmail);
//   ...
//   final salah = periksa({
//     _cEmail: salahEmail(email.text),
//     _cSandi: salahSandi(pass.text),
//   });
//   if (!salah.cocok) { toast(context, salah.pesan); return; }
//
// Kolom yang gagal jadi merah + bergetar (hanya yang salah, bukan semua).
import 'package:flutter/foundation.dart';

/// Domain email yang dipakai seluruh akun SekolahKu.
const kDomainSekolah = 'sekolahku.id';

/// Panjang minimal kata sandi.
const kMinSandi = 6;

String _rapi(String v) => v.trim().toLowerCase();

/// Email harus berformat `nama@sekolahku.id`.
///
/// Akun SekolahKu diterbitkan sekolah, jadi login memakai email sekolah —
/// bukan NIS/NIP. Aturan ini dipakai layar Masuk dan Daftar Wali Murid.
bool emailSekolah(String v) {
  final s = _rapi(v);
  final pisah = s.split('@');
  if (pisah.length != 2) return false;
  if (pisah.first.isEmpty) return false;
  return pisah.last == kDomainSekolah;
}

/// Pesan galat email sekolah, atau null kalau sudah benar.
String? salahEmail(String v) {
  if (v.trim().isEmpty) return 'Email wajib diisi';
  if (!v.contains('@')) {
    return 'Format email belum benar — contoh: nama@$kDomainSekolah';
  }
  if (!emailSekolah(v)) return 'Pakai email sekolah (@$kDomainSekolah)';
  return null;
}

/// Pesan galat kata sandi, atau null kalau sudah benar.
String? salahSandi(String v, {int min = kMinSandi}) {
  if (v.isEmpty) return 'Kata sandi wajib diisi';
  if (v.length < min) return 'Kata sandi minimal $min karakter';
  return null;
}

/// Kolom yang isinya tidak boleh kosong (nama, judul, catatan, dst).
String? salahWajib(String v, String label, {int min = 1}) {
  if (v.trim().isEmpty) return '$label wajib diisi';
  if (v.trim().length < min) return '$label minimal $min karakter';
  return null;
}

/// Nomor HP/WhatsApp: 10–15 digit, boleh diawali 0 atau +62.
String? salahHp(String v) {
  final tanda = v.replaceAll(RegExp(r'[^0-9+]'), '');
  if (tanda.isEmpty) return 'Nomor HP wajib diisi';
  final digit = tanda.replaceAll('+', '');
  if (digit.length < 10 || digit.length > 15) {
    return 'Nomor HP 10–15 digit — contoh: 081234567890';
  }
  return null;
}

/// Angka 0–100 (dipakai input nilai guru).
String? salahNilai(String v) {
  if (v.trim().isEmpty) return 'Nilai wajib diisi';
  final n = int.tryParse(v.trim());
  if (n == null) return 'Nilai harus berupa angka';
  if (n < 0 || n > 100) return 'Nilai harus antara 0–100';
  return null;
}

/// Satu kolom form yang bisa ditandai bermasalah.
///
/// [goyang] naik tiap kali kolom ditandai. Widget `KolomGetar` memakai angka
/// itu untuk memicu getaran, jadi kolom yang salah tetap bergetar walau
/// pesannya sama seperti sebelumnya.
class Kolom extends ChangeNotifier {
  Kolom(this.label);

  /// Nama yang dibaca pengguna, mis. "Email sekolah".
  final String label;

  String? pesan;
  int goyang = 0;

  bool get salah => pesan != null;

  void tandai(String p) {
    pesan = p;
    goyang++;
    notifyListeners();
  }

  void bersih() {
    if (pesan == null) return;
    pesan = null;
    notifyListeners();
  }
}

/// Hasil pemeriksaan sekumpulan kolom.
class HasilPeriksa {
  const HasilPeriksa(this.bermasalah);

  /// Kolom yang tidak lolos, urut sesuai urutan pemeriksaan di layar.
  final List<Kolom> bermasalah;

  int get jumlah => bermasalah.length;
  bool get cocok => bermasalah.isEmpty;

  /// Kalimat singkat untuk toast: satu kolom menyebut namanya, banyak kolom
  /// menyebut jumlah + daftarnya (maksimal 3, sisanya diringkas).
  String get pesan {
    if (bermasalah.isEmpty) return '';
    if (bermasalah.length == 1) {
      return '${bermasalah.first.label} belum benar';
    }
    final nama = bermasalah.take(3).map((k) => k.label).join(', ');
    final sisa =
        bermasalah.length > 3 ? ' +${bermasalah.length - 3} lagi' : '';
    return '${bermasalah.length} kolom perlu diperbaiki: $nama$sisa';
  }
}

/// Periksa kolom sesuai [aturan]: yang gagal ditandai merah + bergetar, yang
/// lolos dibersihkan. Urutan mengikuti urutan masuk peta (urutan di layar).
///
/// Isi nilai null berarti kolom itu lolos.
HasilPeriksa periksa(Map<Kolom, String?> aturan) {
  final gagal = <Kolom>[];
  aturan.forEach((kolom, pesan) {
    if (pesan == null) {
      kolom.bersih();
    } else {
      gagal.add(kolom);
      kolom.tandai(pesan);
    }
  });
  return HasilPeriksa(gagal);
}
