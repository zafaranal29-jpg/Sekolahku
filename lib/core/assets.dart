/// Aset statis yang di-host di Supabase Storage (bucket `foto`).
///
/// Dipakai untuk gambar yang bukan diunggah pengguna, mis. poster QRIS statis
/// koperasi. Ganti nilai di sini kalau poster QRIS sekolah berubah.
class AppAssets {
  const AppAssets._();

  /// Poster QRIS statis koperasi sekolah (diunggah admin/koperasi).
  static const String qrisKoperasi =
      'https://qffuuchmgpyzufpwyugp.supabase.co/storage/v1/object/public/foto/qris/qris-koperasi-sekolah.jpg';
}
