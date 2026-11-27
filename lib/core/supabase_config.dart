/// Konfigurasi Supabase — **khusus penyimpanan gambar**.
///
/// Data (users, nilai, absen, mading, dll.) tetap di Firebase Firestore;
/// Supabase dipakai hanya karena Storage-nya gratis tanpa kartu kredit.
///
/// Isi [url] dan [anonKey] dari Supabase Dashboard → Settings → API.
/// Anon key memang public (dipakai di client), jadi aman berada di repo —
/// sama seperti `apiKey` Firebase di `firebase_options.dart`.
///
/// Bisa juga diisi tanpa menyentuh file ini:
///   flutter run --dart-define=SUPABASE_URL=https://xxx.supabase.co \
///               --dart-define=SUPABASE_ANON_KEY=eyJhbGciOi...
class SupabaseConfig {
  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://qffuuchmgpyzufpwyugp.supabase.co',
  );
  static const String anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_eK8sMDXOLB24nZ_sWkkHmA_xnZqSeNQ',
  );

  /// Bucket publik tempat semua foto disimpan (public read, upload via anon key).
  static const String bucket = 'foto';

  static bool get configured => url.isNotEmpty && anonKey.isNotEmpty;
}
