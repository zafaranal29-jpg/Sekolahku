// Dialog konfirmasi bersama untuk tindakan yang tidak bisa dibatalkan
// (hapus agenda, hapus posting mading, hapus siswa, dst.).
import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Tanya dulu sebelum menghapus. Balikannya `true` kalau pengguna menekan
/// tombol hapus.
Future<bool> konfirmasiHapus(
  BuildContext c, {
  required String judul,
  required String pesan,
  String aksi = 'Hapus',
}) async {
  final hasil = await showDialog<bool>(
    context: c,
    builder: (d) => AlertDialog(
      backgroundColor: kSurface,
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRCard)),
      titlePadding: const EdgeInsets.fromLTRB(22, 20, 22, 0),
      contentPadding: const EdgeInsets.fromLTRB(22, 10, 22, 0),
      actionsPadding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
      title: Row(children: [
        Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
              color: kRedBg, borderRadius: BorderRadius.circular(12)),
          child:
              const Icon(Icons.delete_outline_rounded, size: 20, color: kRed),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(judul,
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        ),
      ]),
      content: Text(pesan,
          style: const TextStyle(color: kMuted, fontSize: 12.5, height: 1.5)),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: const Text('Batal',
                style: TextStyle(color: kMuted, fontWeight: FontWeight.w700))),
        TextButton(
            onPressed: () => Navigator.pop(d, true),
            child: Text(aksi,
                style:
                    const TextStyle(color: kRed, fontWeight: FontWeight.w800))),
      ],
    ),
  );
  return hasil ?? false;
}
