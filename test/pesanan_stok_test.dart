import 'package:flutter_test/flutter_test.dart';
import 'package:sekolahku/core/pesanan_stok.dart';

void main() {
  test('konfirmasi pertama memotong stok', () {
    expect(aksiStok(dari: 'Menunggu Verifikasi', ke: 'Dikonfirmasi'),
        AksiStok.potong);
    expect(aksiStok(dari: 'Menunggu Verifikasi', ke: 'Siap Diambil'),
        AksiStok.potong);
  });

  test('konfirmasi kedua TIDAK memotong lagi (dulu bisa dobel)', () {
    expect(aksiStok(dari: 'Dikonfirmasi', ke: 'Dikonfirmasi'), AksiStok.tidakAda);
    expect(aksiStok(dari: 'Dikonfirmasi', ke: 'Siap Diambil'),
        AksiStok.tidakAda);
    expect(aksiStok(dari: 'Siap Diambil', ke: 'Selesai'), AksiStok.tidakAda);
  });

  test('pembatalan setelah konfirmasi mengembalikan stok', () {
    expect(aksiStok(dari: 'Dikonfirmasi', ke: 'Ditolak'), AksiStok.kembalikan);
    expect(aksiStok(dari: 'Siap Diambil', ke: 'Dibatalkan'),
        AksiStok.kembalikan);
  });

  test('penolakan sebelum konfirmasi tidak menyentuh stok', () {
    expect(aksiStok(dari: 'Menunggu Verifikasi', ke: 'Ditolak'),
        AksiStok.tidakAda);
    expect(aksiStok(dari: 'Ditolak', ke: 'Ditolak'), AksiStok.tidakAda);
  });

  test('status kosong (data lama) dianggap belum memotong stok', () {
    expect(aksiStok(dari: '', ke: 'Dikonfirmasi'), AksiStok.potong);
  });
}
