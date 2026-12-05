import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Status koneksi data (online / hanya cache).
///
/// Firestore tidak melempar galat saat jaringan putus - ia diam-diam menyajikan
/// cache lokal. Satu-satunya petunjuk dari snapshot adalah
/// [SnapshotMetadata.isFromCache].
///
/// Petunjuk itu **tidak boleh dipercaya sendirian**: di beberapa lingkungan
/// (proxy, WebChannel diblokir, listener yang belum sinkron) `isFromCache`
/// bisa bertahan `true` padahal perangkat online - dan banner "offline" palsu
/// lebih buruk daripada tidak ada banner. Karena itu petunjuk itu hanya
/// memicu **uji nyata**: satu pembacaan kecil dengan `Source.server`. Hanya
/// kalau uji itu gagal, status offline dinyalakan, dan selagi offline diuji
/// ulang berkala supaya banner hilang sendiri saat jaringan pulih.
class Koneksi {
  Koneksi._();

  /// `true` = server tidak terjangkau; banner peringatan ditampilkan.
  static final ValueNotifier<bool> offline = ValueNotifier<bool>(false);

  /// Berapa lama petunjuk cache harus bertahan sebelum diuji ke server.
  static Duration tunda = const Duration(milliseconds: 2500);

  /// Jeda uji ulang selagi offline.
  static Duration jedaUji = const Duration(seconds: 30);

  /// Batas waktu satu uji.
  static Duration batasUji = const Duration(seconds: 6);

  /// Uji yang dipakai: `true` berarti server menjawab. Bisa diganti di tes.
  static Future<bool> Function() probe = _probeAsli;

  /// Jeda denyut pemeriksaan selagi aplikasi dipakai. Tanpa ini, jaringan
  /// yang putus di tengah pemakaian tidak terdeteksi: Firestore tidak
  /// mengirim snapshot baru, jadi tidak ada apa pun yang memicu uji.
  static Duration denyut = const Duration(seconds: 20);

  static Timer? _jam;
  static Timer? _ulang;
  static Timer? _pantau;
  static bool _sedangUji = false;

  /// Mulai pemeriksaan berkala (dipanggil sekali saat aplikasi siap).
  static void mulaiPantau() {
    if (_pantau != null) return;
    _pantau = Timer.periodic(denyut, (_) => ujiSekarang());
  }

  static void hentikanPantau() {
    _pantau?.cancel();
    _pantau = null;
  }

  /// Dipanggil dari setiap snapshot Firestore.
  static void catat(bool dariCache) {
    if (!dariCache) {
      // Snapshot dari server = bukti koneksi hidup.
      _batal();
      _hentikanUlang();
      if (offline.value) offline.value = false;
      return;
    }
    if (offline.value) return; // sudah offline; timer uji ulang yang bekerja
    if (_jam != null) return;
    _jam = Timer(tunda, () {
      _jam = null;
      ujiSekarang();
    });
  }

  /// Dipanggil saat permintaan gagal (jaringan mati, timeout).
  static void gagal() => catat(true);

  /// Uji nyata ke server; mengubah [offline] sesuai hasilnya.
  static Future<bool> ujiSekarang() async {
    if (_sedangUji) return !offline.value;
    _sedangUji = true;
    bool hidup;
    try {
      hidup = await probe();
    } catch (_) {
      hidup = false;
    } finally {
      _sedangUji = false;
    }
    if (offline.value != !hidup) offline.value = !hidup;
    if (hidup) {
      _hentikanUlang();
    } else {
      _jadwalkanUlang();
    }
    return hidup;
  }

  static Future<bool> _probeAsli() async {
    try {
      await FirebaseFirestore.instance
          .collection('products')
          .limit(1)
          .get(const GetOptions(source: Source.server))
          .timeout(batasUji);
      return true;
    } catch (_) {
      return false;
    }
  }

  static void _jadwalkanUlang() {
    if (_ulang != null) return;
    _ulang = Timer.periodic(jedaUji, (_) => ujiSekarang());
  }

  static void _hentikanUlang() {
    _ulang?.cancel();
    _ulang = null;
  }

  static void _batal() {
    _jam?.cancel();
    _jam = null;
  }

  /// Hanya untuk pengujian.
  @visibleForTesting
  static void reset() {
    _batal();
    _hentikanUlang();
    hentikanPantau();
    offline.value = false;
  }
}

extension TapKoneksi<T> on Stream<T> {
  /// Menyisipkan pencatatan status cache tanpa mengubah tipe data.
  Stream<T> tapKoneksi() => map((v) {
        if (v is QuerySnapshot) {
          Koneksi.catat(v.metadata.isFromCache);
        } else if (v is DocumentSnapshot) {
          Koneksi.catat(v.metadata.isFromCache);
        }
        return v;
      });
}

/// Sinyal "segarkan sekarang".
///
/// Menaikkan [versi] memaksa halaman membangun ulang daftarnya dengan kunci
/// baru, sehingga setiap `StreamBuilder` berlangganan ulang ke Firestore.
/// Dipakai tarik-untuk-menyegarkan dan tombol "Coba lagi".
class Segarkan {
  Segarkan._();

  static final ValueNotifier<int> versi = ValueNotifier<int>(0);

  static void mulai() => versi.value++;
}
