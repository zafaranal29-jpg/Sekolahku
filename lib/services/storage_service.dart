import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:sekolahku/core/supabase_config.dart';

/// Unggah gambar ke Supabase Storage (bucket `foto`, public read).
///
/// Yang disimpan di Firestore tetap **URL**-nya saja (`imageUrl`, `proofUrl`),
/// jadi semua layar yang sudah ada tidak perlu diubah.
class StorageService {
  static Future<String?> uploadImage({
    required String folder,
    required String filename,
    required Uint8List bytes,
  }) async {
    if (!SupabaseConfig.configured) {
      debugPrint('Supabase belum dikonfigurasi — unggah gambar dilewati');
      return null;
    }
    try {
      final safeName = _slug(filename);
      final path = '$folder/${DateTime.now().millisecondsSinceEpoch}_$safeName';
      final storage = Supabase.instance.client.storage;
      final bucket = storage.from(SupabaseConfig.bucket);
      final opsi = FileOptions(
        // upsert: percobaan kedua (setelah timeout) menulis path yang sama,
        // jadi tidak boleh ditolak sebagai duplikat.
        upsert: true,
        cacheControl: '31536000',
        contentType: _contentType(safeName),
      );
      // Jaringan seluler sering memutus unggahan besar di tengah jalan: coba
      // dua kali dengan batas waktu, biar tidak menggantung tanpa akhir.
      for (var coba = 1; coba <= 2; coba++) {
        try {
          await bucket
              .uploadBinary(path, bytes, fileOptions: opsi)
              .timeout(const Duration(seconds: 45));
          return bucket.getPublicUrl(path);
        } catch (e) {
          debugPrint('unggah ke Supabase gagal (coba $coba): $e');
        }
      }
      return null;
    } catch (e) {
      debugPrint('unggah ke Supabase gagal: $e');
      return null;
    }
  }

  static String _contentType(String name) {
    final n = name.toLowerCase();
    if (n.endsWith('.png')) return 'image/png';
    if (n.endsWith('.webp')) return 'image/webp';
    if (n.endsWith('.gif')) return 'image/gif';
    if (n.endsWith('.pdf')) return 'application/pdf';
    if (n.endsWith('.doc')) return 'application/msword';
    if (n.endsWith('.docx')) {
      return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
    }
    if (n.endsWith('.xls')) return 'application/vnd.ms-excel';
    if (n.endsWith('.xlsx')) {
      return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
    }
    if (n.endsWith('.ppt')) return 'application/vnd.ms-powerpoint';
    if (n.endsWith('.pptx')) {
      return 'application/vnd.openxmlformats-officedocument.presentationml.presentation';
    }
    if (n.endsWith('.zip')) return 'application/zip';
    if (n.endsWith('.csv')) return 'text/csv';
    if (n.endsWith('.txt')) return 'text/plain';
    return 'image/jpeg';
  }

  /// Nama file aman: buang path, spasi & karakter aneh (emoji, dll).
  static String _slug(String name) {
    final base = name.split(RegExp(r'[/\\]')).last;
    final cleaned = base.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    if (cleaned.isEmpty) return 'foto.jpg';
    return cleaned.length > 80
        ? cleaned.substring(cleaned.length - 80)
        : cleaned;
  }
}
