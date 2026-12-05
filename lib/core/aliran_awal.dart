import 'dart:async';

/// Aliran "baca dulu, lalu ikuti perubahan".
///
/// Dipakai layar yang butuh isi cepat: satu pembacaan biasa dulu (server
/// menjawab langsung), baru berlangganan pembaruan (`snapshots()`).
///
/// Alasan penjaga [batasDiam]: `snapshots()` Firestore bisa **diam tanpa
/// memberi galat** kalau izin ditolak atau sambungan diblokir (listener
/// menunggu selamanya, cache lokal kosong). Dulu galat pembacaan awal ditelan
/// (`catch` + `debugPrint`) lalu stream diganti listener yang tak pernah
/// mengirim apa pun — akibatnya skeleton berputar selamanya tanpa pesan
/// (keluhan "ngelap terus terusan" di beranda wali murid). Sekarang, kalau
/// pembacaan awal gagal dan listener juga belum mengirim apa pun sampai
/// [batasDiam], galatnya diteruskan ke UI supaya pengguna melihat pesan dan
/// tombol "Coba lagi", bukan halaman yang menggantung.
Stream<T> aliranAwal<T>({
  required Future<T> Function() baca,
  required Stream<T> live,
  Duration batasDiam = const Duration(seconds: 8),
  void Function(Object galat)? ketikaBacaGagal,
}) {
  final kendali = StreamController<T>();
  StreamSubscription<T>? langganan;
  Timer? jam;
  var adaNilai = false;
  Object? galatAwal;
  StackTrace? jejak;

  void batalJam() {
    jam?.cancel();
    jam = null;
  }

  kendali.onListen = () async {
    try {
      final v = await baca();
      adaNilai = true;
      if (!kendali.isClosed) kendali.add(v);
    } catch (e, st) {
      galatAwal = e;
      jejak = st;
      ketikaBacaGagal?.call(e);
    }
    if (kendali.isClosed) return;
    langganan = live.listen(
      (v) {
        adaNilai = true;
        batalJam();
        if (!kendali.isClosed) kendali.add(v);
      },
      onError: (Object e, StackTrace st) {
        batalJam();
        if (!kendali.isClosed) kendali.addError(e, st);
      },
      onDone: () {
        batalJam();
        if (!kendali.isClosed) kendali.close();
      },
    );
    if (galatAwal != null && !adaNilai) {
      jam = Timer(batasDiam, () {
        if (adaNilai || kendali.isClosed) return;
        kendali.addError(galatAwal!, jejak);
      });
    }
  };

  kendali.onCancel = () {
    batalJam();
    langganan?.cancel();
    langganan = null;
  };

  return kendali.stream;
}