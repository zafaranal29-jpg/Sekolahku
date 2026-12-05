/// Aturan perpindahan stok saat status pesanan koperasi berubah.
///
/// Stok baru berkurang ketika pesanan **dikonfirmasi**, dan harus dikembalikan
/// bila pesanan yang sudah dikonfirmasi kemudian ditolak/dibatalkan. Aturan ini
/// dipisah dari Firestore supaya bisa diuji tanpa emulator: dulu keputusannya
/// diambil dari objek pesanan di layar (bisa basi), sehingga dua ketukan cepat
/// atau dua perangkat bisa mengurangi stok dua kali.
enum AksiStok { tidakAda, potong, kembalikan }

/// Status yang berarti stok sudah terlanjur dipotong.
bool stokSudahDipotong(String status) =>
    status.isNotEmpty && status != 'Menunggu Verifikasi' && status != 'Ditolak';

/// Status yang menuntut stok dipotong.
bool stokHarusDipotong(String status) =>
    status == 'Dikonfirmasi' || status == 'Siap Diambil' || status == 'Selesai';

/// Status yang mengembalikan stok (pembatalan setelah konfirmasi).
bool stokHarusDikembalikan(String status) =>
    status == 'Ditolak' || status == 'Dibatalkan';

AksiStok aksiStok({required String dari, required String ke}) {
  if (!stokSudahDipotong(dari) && stokHarusDipotong(ke)) return AksiStok.potong;
  if (stokSudahDipotong(dari) && stokHarusDikembalikan(ke)) {
    return AksiStok.kembalikan;
  }
  return AksiStok.tidakAda;
}
