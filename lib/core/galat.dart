import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Pemicu bangun-ulang seluruh aplikasi.
///
/// Dipakai tombol "Coba lagi" saat data gagal dimuat: menaikkan [versi]
/// membuat MaterialApp membangun ulang BootGate, sehingga semua StreamBuilder
/// membuat langganan Firestore baru (retry) tanpa harus menutup aplikasi.
class AplikasiUlang {
  static final ValueNotifier<int> versi = ValueNotifier<int>(0);
  static void mulai() => versi.value++;
}

/// Pesan galat yang layak dibaca pengguna.
///
/// Sebelumnya 13 tempat menampilkan `'Gagal: $e'` mentah, sehingga pengguna
/// bisa melihat teks seperti `[cloud_firestore/permission-denied] Missing or
/// insufficient permissions.` — itu kesan "belum jadi". Semua kegagalan
/// sekarang dipetakan ke satu kalimat Bahasa Indonesia; detail teknisnya
/// dibuang (tetap tercatat lewat debugPrint di build debug).
String pesanGalat(Object? e, {String? aksi}) {
  final awalan = (aksi == null || aksi.isEmpty) ? 'Gagal' : 'Gagal $aksi';

  if (e is FirebaseException) {
    switch (e.code) {
      case 'permission-denied':
        return '$awalan: Anda tidak punya akses untuk tindakan ini.';
      case 'unavailable':
      case 'network-request-failed':
      case 'deadline-exceeded':
        return '$awalan: koneksi internet bermasalah. Coba lagi.';
      case 'not-found':
        return '$awalan: data yang dimaksud sudah tidak ada.';
      case 'already-exists':
        return '$awalan: data ini sudah ada.';
      case 'resource-exhausted':
        return '$awalan: terlalu banyak permintaan. Tunggu sebentar.';
      case 'unauthenticated':
        return '$awalan: sesi Anda berakhir. Silakan masuk lagi.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau kata sandi salah.';
      case 'user-not-found':
        return 'Akun dengan email itu tidak ditemukan.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Tunggu sebentar lalu coba lagi.';
      case 'email-already-in-use':
        return 'Email tersebut sudah terdaftar.';
      case 'weak-password':
        return 'Kata sandi terlalu lemah (minimal 6 karakter).';
      case 'invalid-email':
        return 'Format email tidak valid.';
    }
    return '$awalan. Silakan coba lagi.';
  }

  final t = (e?.toString() ?? '').toLowerCase();
  if (t.contains('permission-denied') || t.contains('permission denied')) {
    return '$awalan: Anda tidak punya akses untuk tindakan ini.';
  }
  if (t.contains('network') ||
      t.contains('unavailable') ||
      t.contains('timeout') ||
      t.contains('socket') ||
      t.contains('connection') ||
      t.contains('host lookup')) {
    return '$awalan: koneksi internet bermasalah. Coba lagi.';
  }
  if (t.contains('bentrok')) return 'Jadwal bentrok, pilih jam lain.';
  return '$awalan. Silakan coba lagi.';
}


/// Kode galat yang sudah dinormalkan (FirebaseException atau teks bebas).
String? kodeGalat(Object? e) {
  if (e is FirebaseException) return e.code;
  final t = (e?.toString() ?? '').toLowerCase();
  if (t.contains('permission-denied') || t.contains('permission denied')) {
    return 'permission-denied';
  }
  if (t.contains('unavailable') ||
      t.contains('network') ||
      t.contains('timeout') ||
      t.contains('socket') ||
      t.contains('connection')) {
    return 'unavailable';
  }
  if (t.contains('unauthenticated')) return 'unauthenticated';
  return null;
}

/// Judul pendek untuk panel galat.
///
/// Panel butuh kalimat setengah pendek, bukan pesan toast seperti
/// "Gagal: Anda tidak punya akses…". Nada untuk penolakan akses juga berbeda:
/// itu bukan kegagalan sesaat, jadi jangan disuruh "coba lagi".
String judulGalat(Object? e) {
  switch (kodeGalat(e)) {
    case 'permission-denied':
      return 'Data ini tidak bisa diakses';
    case 'unauthenticated':
      return 'Sesi Anda sudah berakhir';
    case 'unavailable':
      return 'Data gagal dimuat';
    default:
      return 'Data gagal dimuat';
  }
}

/// Saran tindakan yang cocok dengan jenis galatnya.
String saranGalat(Object? e) {
  switch (kodeGalat(e)) {
    case 'permission-denied':
      return 'Akun Anda tidak punya izin untuk data ini. '
          'Hubungi admin sekolah kalau menurut Anda ini keliru.';
    case 'unauthenticated':
      return 'Silakan masuk lagi untuk melanjutkan.';
    case 'unavailable':
      return 'Periksa koneksi internet Anda, lalu coba lagi.';
    default:
      return 'Silakan coba lagi sebentar lagi.';
  }
}

/// `true` bila mengulang permintaan tidak akan mengubah apa pun
/// (mis. akses ditolak aturan Firestore).
bool galatPermanen(Object? e) =>
    kodeGalat(e) == 'permission-denied' || kodeGalat(e) == 'unauthenticated';
