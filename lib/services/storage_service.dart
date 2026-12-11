import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:sekolahku/core/supabase_config.dart';

/// Unggah gambar ke Supabase Storage (bucket `foto`, public read).
///
/// Yang disimpan di Firestore tetap **URL**-nya saja (`imageUrl`, `proofUrl`),
/// jadi semua layar yang sudah ada tidak perlu diubah.
class StorageService {
  /// Alasan kegagalan terakhir (ringkas, aman ditampilkan) — dipakai pemanggil
  /// untuk memberi tahu pengguna *kenapa* unggahan gagal, bukan cuma "gagal".
  static String? galatTerakhir;

  static Future<String?> uploadImage({
    required String folder,
    required String filename,
    required Uint8List bytes,
  }) async {
    galatTerakhir = null;
    if (!SupabaseConfig.configured) {
      debugPrint('Supabase belum dikonfigurasi — unggah gambar dilewati');
      return null;
    }
    final safeName = _slug(filename);
    final tipe = _contentType(safeName);
    String? alasan;
    try {
      final path = '$folder/${DateTime.now().millisecondsSinceEpoch}_$safeName';
      final storage = Supabase.instance.client.storage;
      final bucket = storage.from(SupabaseConfig.bucket);
      final opsi = FileOptions(
        // upsert: percobaan kedua (setelah timeout) menulis path yang sama,
        // jadi tidak boleh ditolak sebagai duplikat.
        upsert: true,
        cacheControl: '31536000',
        contentType: tipe,
      );
      // Jaringan seluler sering memutus unggahan besar di tengah jalan: coba
      // dua kali dengan batas waktu, biar tidak menggantung tanpa akhir.
      for (var coba = 1; coba <= 2; coba++) {
        try {
          await bucket
              .uploadBinary(path, bytes, fileOptions: opsi)
              .timeout(const Duration(seconds: 45));
          galatTerakhir = null;
          return bucket.getPublicUrl(path);
        } catch (e) {
          alasan = _ringkas(e);
          _log('unggah langsung ke Supabase gagal (coba $coba): $alasan');
        }
      }
    } catch (e) {
      alasan = _ringkas(e);
      _log('unggah langsung ke Supabase gagal: $alasan');
    }

    // Cadangan: lewat server sendiri (satu domain dengan aplikasi). Berguna
    // kalau jaringan pengguna memblokir *.supabase.co — hanya tersedia di web.
    final lewatServer = await _viaServer(bytes, folder, safeName, tipe);
    if (lewatServer != null) {
      galatTerakhir = null;
      return lewatServer;
    }

    galatTerakhir = alasan;
    return null;
  }

  /// Titip unggah ke `/api/unggah` (Vercel) — browser hanya bicara ke domain
  /// aplikasi, server yang meneruskan ke Supabase Storage.
  static Future<String?> _viaServer(
    Uint8List bytes,
    String folder,
    String safeName,
    String tipe,
  ) async {
    if (!kIsWeb) return null;
    try {
      final token = await FirebaseAuth.instance.currentUser?.getIdToken();
      if (token == null) {
        _log('titip unggah dilewati: belum ada sesi Firebase');
        return null;
      }
      final uri = Uri.parse(
        '/api/unggah?folder=${Uri.encodeQueryComponent(folder)}'
        '&name=${Uri.encodeQueryComponent(safeName)}',
      );
      final r = await http
          .post(uri, headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': tipe,
          }, body: bytes)
          .timeout(const Duration(seconds: 60));
      if (r.statusCode != 200) {
        _log('titip unggah ditolak server ${r.statusCode}: ${_ringkas(r.body)}');
        return null;
      }
      final isi = jsonDecode(r.body);
      final url = (isi is Map) ? isi['url'] as String? : null;
      return (url == null || url.isEmpty) ? null : url;
    } catch (e) {
      _log('titip unggah gagal: ${_ringkas(e)}');
      return null;
    }
  }

  /// Catatan: `print` dipakai (bukan debugPrint) karena di build rilis
  /// debugPrint ikut dibungkam, sementara alasan gagal unggah justru perlu
  /// terlihat di konsol browser saat pengguna melaporkan masalah.
  // ignore: avoid_print
  static void _log(String m) => print('[unggah] $m');

  /// Ubah galat jadi satu baris pendek yang layak ditampilkan.
  static String _ringkas(Object e) {
    var s = '$e'.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (e is StorageException) {
      final kode = e.statusCode == null ? '' : '${e.statusCode} ';
      final pesan = e.message.toString();
      s = '$kode$pesan'.trim();
    }
    return s.length > 120 ? '${s.substring(0, 120)}…' : s;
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
