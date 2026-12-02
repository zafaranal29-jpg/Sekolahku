import 'package:flutter/material.dart';

import 'package:sekolahku/services/firebase_service.dart';

import 'package:sekolahku/models/academic.dart';

import 'package:sekolahku/core/theme.dart';
import 'package:sekolahku/models/session.dart';
import 'package:sekolahku/views/akademik/absen_screen.dart';
import 'package:sekolahku/views/akademik/catatan_screen.dart';
import 'package:sekolahku/views/akademik/nilai_screen.dart';
import 'package:sekolahku/views/home/wali_child.dart';
import 'package:sekolahku/widgets/widgets.dart';

/// Tab Akademik: satu halaman, tiga sub-tab — Nilai, Absensi, Catatan guru.
///
/// Dulu ketiganya tiga layar terpisah. Sekarang Nilai jadi isi utama tab dan
/// yang lain tinggal satu ketuk lewat segmented di atas, jadi tidak perlu
/// pindah-pindah halaman cuma buat lihat absensi.
///
/// Tiga layar itu dipasang dengan `embedded: true` supaya tidak membuat
/// Scaffold sendiri (sudah ada milik [AppPage]) dan tetap satu scroll.
class AkademikScreen extends StatefulWidget {
  const AkademikScreen({super.key});

  @override
  State<AkademikScreen> createState() => _AkademikScreenState();
}

class _AkademikScreenState extends State<AkademikScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext c) {
    if (Session.isWali) {
      // Satu scope di level halaman: dialah yang mengambil daftar anak tertaut.
      // Tiga layar embedded mendengarkan notifier yang sama, jadi ganti anak
      // di Beranda langsung ikut berubah semua.
      return WaliChildScope(
        title: 'Akademik',
        empty: const AppPage('Akademik', [
          EmptyState('🔗', 'Belum ada anak tertaut',
              sub: 'Tautkan akun dengan anak Anda terlebih dahulu.'),
        ]),
        builder: (c, nis, nama, kelas) =>
            _halaman(nama: nama, kelas: kelas, nis: nis),
      );
    }
    return _halaman(
      nama: Session.name,
      kelas: Session.kelas ?? '',
      nis: Session.nis ?? '',
    );
  }

  Widget _halaman(
          {required String nama, required String kelas, required String nis}) =>
      AppPage('Akademik', [
        _HeaderCard(nama: nama, kelas: kelas, nis: nis),
        _TabSwitch(selected: _tab, onSelect: (i) => setState(() => _tab = i)),
        const SizedBox(height: 12),
        // Offstage (bukan IndexedStack): state tiap sub-tab tetap hidup, tapi
        // tinggi halaman hanya mengikuti tab yang sedang tampil — kalau pakai
        // IndexedStack, tab pendek menyisakan ruang kosong setinggi tab
        // terpanjang.
        for (var i = 0; i < 3; i++)
          Offstage(
            offstage: _tab != i,
            child: const [
              NilaiScreen(embedded: true),
              AbsenScreen(embedded: true),
              CatatanScreen(embedded: true),
            ][i],
          ),
      ]);
}

/// Kartu ringkas di atas tab: siapa yang sedang dilihat dan kelasnya.
class _HeaderCard extends StatelessWidget {
  final String nama, kelas, nis;
  const _HeaderCard(
      {required this.nama, required this.kelas, required this.nis});

  /// Baris kedua kartu: untuk siswa/wali isinya kelas + NIS, untuk guru/admin
  /// perannya saja biar tidak menampilkan kelas yang tidak relevan.
  String get _sub {
    if (Session.isAdmin) return 'Admin sekolah · akses semua kelas';
    if (Session.isGuru) {
      final ajar = Session.kelasAjar;
      return ajar.isEmpty
          ? 'Guru · kelas ajar belum diatur'
          : 'Guru · ${ajar.length} kelas ajar';
    }
    return [
      kelas.isEmpty ? 'Kelas belum diatur' : 'Kelas $kelas',
      if (nis.isNotEmpty) 'NIS $nis',
    ].join(' · ');
  }

  @override
  Widget build(BuildContext c) => Card2(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        child: Row(children: [
          const IconTile(Icons.school_rounded, size: 46),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('RINGKASAN AKADEMIK', style: kMicro),
                  const SizedBox(height: 3),
                  Row(children: [
                    Flexible(
                      child: Text(nama,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w800)),
                    ),
                    if (Session.isWali) ...[
                      const SizedBox(width: 6),
                      _GantiAnak(current: nis),
                    ],
                  ]),
                  const SizedBox(height: 2),
                  Text(_sub,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: kMuted, fontSize: 11.5)),
                ]),
          ),
        ]),
      );
}

/// Segmented tiga pilihan: Nilai | Absensi | Catatan.
class _TabSwitch extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onSelect;
  const _TabSwitch({required this.selected, required this.onSelect});

  static const _items = <(IconData, String)>[
    (Icons.insights_rounded, 'Nilai'),
    (Icons.event_note_rounded, 'Absensi'),
    (Icons.sticky_note_2_outlined, 'Catatan'),
  ];

  @override
  Widget build(BuildContext c) => Row(children: [
        for (var i = 0; i < _items.length; i++)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: i == _items.length - 1 ? 0 : 8),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelect(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected == i ? kPrimary : kSoft,
                    borderRadius: BorderRadius.circular(kRField),
                    border: Border.all(
                        color: selected == i ? kPrimary : kLine, width: 1.2),
                  ),
                  child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(_items[i].$1,
                            size: 16,
                            color: selected == i ? Colors.white : kMuted),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(_items[i].$2,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: selected == i ? Colors.white : kMuted)),
                        ),
                      ]),
                ),
              ),
            ),
          ),
      ]);
}

/// Tombol kecil untuk berganti anak langsung dari tab Akademik (khusus wali).
/// Dulu wali harus balik ke Beranda dulu — melelahkan kalau punya 3 anak.
class _GantiAnak extends StatelessWidget {
  final String current;
  const _GantiAnak({required this.current});

  @override
  Widget build(BuildContext c) => StreamBuilder<List<ParentLink>>(
        stream: FirebaseService.i.linksForParent(Session.uid ?? ''),
        builder: (c, snap) {
          final anak = (snap.data ?? []).where((l) => l.approved).toList();
          if (anak.length < 2) return const SizedBox.shrink();
          return PopupMenuButton<String>(
            tooltip: 'Ganti anak',
            padding: EdgeInsets.zero,
            iconSize: 18,
            icon: const Icon(Icons.swap_horiz_rounded, color: kAccent),
            onSelected: (nis) {
              final l = anak.firstWhere((e) => e.nis == nis);
              Session.setActiveChild(
                  nis: l.nis, name: l.studentName, kelas: l.kelas);
              FirebaseService.i.setLastChild(l.nis);
            },
            itemBuilder: (c) => [
              for (final l in anak)
                PopupMenuItem(
                  value: l.nis,
                  child: Row(children: [
                    Icon(
                        l.nis == current
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        size: 16,
                        color: l.nis == current ? kPrimary : kMuted),
                    const SizedBox(width: 8),
                    Flexible(
                        child: Text('${l.studentName} · ${l.kelas}',
                            maxLines: 1, overflow: TextOverflow.ellipsis)),
                  ]),
                ),
            ],
          );
        },
      );
}
