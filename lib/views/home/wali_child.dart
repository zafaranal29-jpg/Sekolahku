import 'package:flutter/material.dart';

import 'package:sekolahku/core/galat.dart';
import 'package:sekolahku/models/academic.dart';
import 'package:sekolahku/models/session.dart';
import 'package:sekolahku/services/firebase_service.dart';
import 'package:sekolahku/widgets/skeleton.dart';
import 'package:sekolahku/widgets/widgets.dart';

/// Pembungkus layar yang butuh "anak aktif" milik wali murid.
///
/// Kenapa ada: dulu layar Akademik/Kalender membaca `Session.activeChildNis`
/// yang hanya diisi oleh Beranda. Karena keenam tab dibangun sekaligus
/// (`IndexedStack`), layar yang dibangun lebih dulu tampil "Belum ada anak
/// tertaut" dan tidak pernah ikut berubah. Sekarang:
///
/// 1. pilihan dari Beranda dipancarkan lewat [Session.child] (ValueNotifier),
/// 2. kalau belum ada pilihan, anak pertama yang **disetujui** dipakai otomatis
///    (utamakan `users.lastChildNis` — anak terakhir yang dibuka),
/// 3. semua layar yang memakai scope ini ikut rebuild saat wali ganti anak.
class WaliChildScope extends StatelessWidget {
  final String title;
  final Widget Function(BuildContext c, String nis, String nama, String kelas)
      builder;
  final Widget? empty;

  const WaliChildScope({
    super.key,
    required this.title,
    required this.builder,
    this.empty,
  });

  Widget _gate(BuildContext c, ParentLink picked) {
    // Simpan ke static (pembaca lama seperti Kalender) tanpa memicu rebuild
    // saat build; notifier-nya diperbarui setelah frame.
    Session.activeChildNis = picked.nis;
    Session.activeChildName = picked.studentName;
    Session.activeChildKelas = picked.kelas;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (Session.child.value.isEmpty) {
        Session.setActiveChild(
            nis: picked.nis, name: picked.studentName, kelas: picked.kelas);
      }
    });
    return builder(c, picked.nis, picked.studentName, picked.kelas);
  }

  @override
  Widget build(BuildContext c) => ValueListenableBuilder<ActiveChild>(
        valueListenable: Session.child,
        builder: (c, child, _) {
          if (child.isNotEmpty) {
            return builder(c, child.nis!, child.name ?? '', child.kelas ?? '');
          }
          return StreamBuilder<List<ParentLink>>(
            stream: FirebaseService.i.linksForParent(Session.uid ?? ''),
            builder: (c, snap) {
              if (snap.hasError) {
                return GalatMuatan(pesan: pesanGalat(snap.error));
              }
              final approved = (snap.data ?? const <ParentLink>[])
                  .where((l) => l.approved)
                  .toList();
              if (approved.isEmpty) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return AppPage(
                      title, const [Shimmer(child: SkeletonProfile())]);
                }
                return empty ??
                    AppPage(title, const [
                      EmptyState('🔗', 'Belum ada anak tertaut',
                          sub:
                              'Tautkan akun dengan anak Anda terlebih dahulu.'),
                    ]);
              }
              final last = Session.user?.lastChildNis;
              final picked = approved.firstWhere((l) => l.nis == last,
                  orElse: () => approved.first);
              return _gate(c, picked);
            },
          );
        },
      );
}
