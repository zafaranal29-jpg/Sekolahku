import 'dart:async';

/// Aliran yang boleh didengarkan berkali-kali (aman dibangun ulang).
///
/// Kenapa perlu: `StreamBuilder` di dalam daftar bisa dibuang lalu dibangun
/// lagi (mis. anak `ListView` yang jauh dari layar). Saat dibangun lagi ia
/// berlangganan ke objek stream yang sama, sedangkan `snapshots()` Firestore
/// dan `async*` hanya boleh didengarkan SEKALI — hasilnya
/// "Stream has already been listened to" dan seluruh isi halaman berubah jadi
/// kotak galat abu-abu (bug kalender setelah digulir jauh lalu balik).
///
/// Cara kerja: satu pengendali siaran dibagikan ke semua pendengar, sedangkan
/// sambungan ke sumber (Firestore) hanya hidup selama ADA pendengar. Begitu
/// semua pendengar pergi, sambungan sumber ditutup supaya tidak menggantung;
/// pendengar berikutnya membuka sambungan baru lewat [buat] — jadi sumber
/// sekali-pakai pun aman dipakai berulang.
Stream<T> aliranUlang<T>(Stream<T> Function() buat) => _Ulang<T>(buat).aliran;

class _Ulang<T> {
  _Ulang(this.buat) {
    _kendali = StreamController<T>.broadcast(
      onListen: _buka,
      onCancel: _tutup,
    );
  }

  /// Pembuat sumber; dipanggil ulang tiap kali ada pendengar baru.
  final Stream<T> Function() buat;

  late final StreamController<T> _kendali;
  StreamSubscription<T>? _sumber;

  Stream<T> get aliran => _kendali.stream;

  /// Dipanggil saat pendengar PERTAMA datang.
  void _buka() {
    if (_sumber != null) return;
    _sumber = buat().listen(
      _kendali.add,
      onError: _kendali.addError,
      onDone: () {
        // Sumber habis (mis. snapshot Firestore selesai): jangan tutup
        // pengendali siaran — kalau ditutup, elemen yang dibangun lagi
        // tidak akan pernah bisa berlangganan lagi.
        _sumber = null;
      },
    );
  }

  /// Dipanggil saat pendengar TERAKHIR pergi.
  void _tutup() {
    final s = _sumber;
    _sumber = null;
    s?.cancel();
  }
}
