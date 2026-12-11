import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:sekolahku/core/theme.dart';
import 'package:sekolahku/services/firebase_service.dart' as firebase_service;
import 'package:sekolahku/services/storage_service.dart';
import 'package:sekolahku/widgets/widgets.dart';

/// Pilih & unggah satu foto ke Firebase Storage, tampilkan preview.
/// `onChanged` dipanggil dengan URL download (atau null jika dihapus).
class PhotoPicker extends StatefulWidget {
  final String folder; // subfolder penyimpanan (mis. 'mading')
  final String? initialUrl;
  final ValueChanged<String?> onChanged;
  const PhotoPicker({
    super.key,
    required this.folder,
    this.initialUrl,
    required this.onChanged,
  });

  @override
  State<PhotoPicker> createState() => _PhotoPickerState();
}

class _PhotoPickerState extends State<PhotoPicker> {
  String? _url;
  bool _uploading = false;
  // Pesan gagal ditampilkan di dalam widget (bukan snackbar): pemilih foto ini
  // dipakai di dalam bottom sheet, dan snackbar selalu muncul DI BELAKANG sheet.
  String? _galat;
  // Rincian teknis kecil di bawah pesan merah: ukuran berkas + alasan dari
  // penyimpanan. Membantu memastikan apakah masalahnya di berkas, jaringan,
  // atau server tanpa harus membuka konsol browser.
  String? _rincian;

  @override
  void initState() {
    super.initState();
    _url = widget.initialUrl;
  }

  Future<void> _pick() async {
    setState(() {
      _galat = null;
      _rincian = null;
    });
    final XFile? file;
    // pickImage bisa melempar galat (berkas rusak / format tak dikenal). Dulu
    // panggilan ini di luar try, jadi kegagalannya tidak terlihat sama sekali.
    try {
      file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        // Bukti bayar cukup 1280px: berkas ~3x lebih kecil, unggahan seluler
        // tidak mudah putus, dan struk masih terbaca.
        maxWidth: 1280,
        imageQuality: 75,
      );
    } catch (e) {
      debugPrint('PhotoPicker pick error: $e');
      if (mounted) {
        setState(() => _galat =
            'Tidak bisa membaca foto itu. Coba pilih foto lain (JPG/PNG).');
      }
      return;
    }
    if (file == null) return;
    setState(() => _uploading = true);
    var kb = 0;
    try {
      final bytes = await file.readAsBytes();
      kb = (bytes.length / 1024).round();
      final url = await firebase_service.FirebaseService.i.uploadImage(
        folder: widget.folder,
        filename: file.name,
        bytes: bytes,
      );
      if (!mounted) return;
      if (url == null) {
        setState(() {
          _galat = 'Gagal mengunggah foto. Periksa koneksi lalu coba lagi.';
          _rincian = _buatRincian(kb, StorageService.galatTerakhir);
        });
      } else {
        setState(() => _url = url);
        widget.onChanged(url);
      }
    } catch (e) {
      debugPrint('PhotoPicker error: $e');
      if (mounted) {
        setState(() {
          _galat = 'Gagal mengunggah foto. Periksa koneksi lalu coba lagi.';
          _rincian = _buatRincian(kb, '$e');
        });
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  String _buatRincian(int kb, String? alasan) {
    final bagian = <String>['$kb KB'];
    final a = (alasan ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();
    if (a.isNotEmpty) bagian.add(a.length > 90 ? '${a.substring(0, 90)}…' : a);
    return bagian.join(' · ');
  }

  void _clear() {
    setState(() => _url = null);
    widget.onChanged(null);
  }

  @override
  Widget build(BuildContext context) {
    final isi = _isi();
    if (_galat == null) return isi;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        isi,
        const SizedBox(height: 6),
        Text(_galat!, style: const TextStyle(color: kRed, fontSize: 11.5)),
        if (_rincian != null) ...[
          const SizedBox(height: 2),
          Text(
            _rincian!,
            style: const TextStyle(color: kMuted, fontSize: 10),
          ),
        ],
      ],
    );
  }

  Widget _isi() {
    if (_uploading) {
      return const Card2(
        padding: EdgeInsets.all(12),
        child: Row(children: [
          SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2)),
          SizedBox(width: 12),
          Text('Mengunggah foto…'),
        ]),
      );
    }

    if (_url != null) {
      return Column(children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.network(
            _url!,
            height: 180,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (c, e, s) => Container(
              height: 90,
              width: double.infinity,
              color: kSoft,
              alignment: Alignment.center,
              child: const Text('⚠️ Gambar gagal dimuat'),
            ),
          ),
        ),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          TextButton.icon(
              onPressed: _pick,
              icon: const Icon(Icons.refresh),
              label: const Text('Ganti')),
          TextButton.icon(
              onPressed: _clear,
              icon: const Icon(Icons.delete_outline),
              label: const Text('Hapus')),
        ]),
      ]);
    }

    return OutlinedButton.icon(
      onPressed: _pick,
      icon: const Icon(Icons.add_a_photo_outlined),
      label: const Text('Tambah foto / lampiran'),
    );
  }
}
