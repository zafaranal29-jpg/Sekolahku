import 'dart:async';

/// Aliran yang boleh didengarkan berkali-kali dan memutar ulang nilai terakhir.
///
/// Kenapa perlu:
/// 1. `StreamBuilder` bisa dibuang lalu dibangun lagi (mis. elemen daftar yang
///    jauh dari layar, atau `build()` induk yang membuat elemen baru). Saat itu
///    ia berlangganan ke objek stream yang sama, sedangkan `snapshots()`
///    Firestore dan `async*` hanya boleh didengarkan SEKALI — hasilnya
///    "Stream has already been listened to" dan isi halaman jadi kotak galat
///    abu-abu (bug kalender setelah digulir jauh lalu balik).
/// 2. Pengendali siaran biasa tidak memutar ulang kejadian lama ke pendengar
///    yang baru masuk. Elemen yang baru terpasang jadi menunggu tanpa isi
///    sampai ada kejadian berikutnya — inilah sebab kartu anak di beranda wali
///    macet di skeleton / "Tautan anak gagal dimuat" padahal pembacaan
///    Firestore-nya sudah selesai (status tetap `ConnectionState.waiting`).
///
/// Cara kerja: satu sumber (Firestore) dibuka saat pendengar PERTAMA datang dan
/// ditutup saat pendengar TERAKHIR pergi, sedangkan setiap pendengar mendapat
/// salurannya sendiri yang langsung diisi nilai terakhir. Objek stream-nya
/// sendiri stabil, jadi aman disimpan dan dipakai ulang antar `build()`.
Stream<T> aliranUlang<T>(Stream<T> Function() buat) => _SiaranUlang<T>(buat);

class _SiaranUlang<T> extends Stream<T> {
  _SiaranUlang(this.buat);

  /// Pembuat sumber; dipanggil ulang tiap kali pendengar pertama datang.
  final Stream<T> Function() buat;

  /// Saluran bersama: satu-satunya sambungan ke sumber.
  late final StreamController<T> _pusat = StreamController<T>.broadcast();

  StreamSubscription<T>? _sumber;
  int _pendengar = 0;

  /// Nilai terakhir yang pernah lewat, untuk diputar ulang ke pendengar baru.
  T? _terakhir;
  bool _adaTerakhir = false;

  @override
  StreamSubscription<T> listen(
    void Function(T event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    late final StreamController<T> kendali;
    StreamSubscription<T>? kePusat;
    kendali = StreamController<T>(
      onListen: () {
        _pendengar++;
        kePusat = _pusat.stream.listen(
          kendali.add,
          onError: kendali.addError,
          onDone: kendali.close,
        );
        if (_pendengar == 1) _buka();
        // Pendengar baru tidak boleh menunggu kejadian berikutnya: kirim isi
        // terakhir lebih dulu (duplikat sesaat tidak masalah bagi UI).
        if (_adaTerakhir) {
          final v = _terakhir as T;
          scheduleMicrotask(() {
            if (!kendali.isClosed) kendali.add(v);
          });
        }
      },
      onCancel: () {
        kePusat?.cancel();
        kePusat = null;
        _pendengar--;
        if (_pendengar <= 0) {
          _pendengar = 0;
          _tutup();
        }
      },
    );
    return kendali.stream.listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  void _buka() {
    if (_sumber != null) return;
    _sumber = buat().listen(
      (v) {
        _terakhir = v;
        _adaTerakhir = true;
        _pusat.add(v);
      },
      onError: _pusat.addError,
      onDone: () {
        // Sumber habis: jangan tutup saluran bersama — elemen yang dibangun
        // lagi tetap harus bisa berlangganan dan menerima nilai terakhir.
        _sumber = null;
      },
    );
  }

  void _tutup() {
    final s = _sumber;
    _sumber = null;
    s?.cancel();
  }
}
