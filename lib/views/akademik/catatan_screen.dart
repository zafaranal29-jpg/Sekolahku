import 'package:flutter/material.dart';

import 'package:sekolahku/core/galat.dart';
import 'package:sekolahku/core/theme.dart';
import 'package:sekolahku/core/validasi.dart';
import 'package:sekolahku/models/academic.dart';
import 'package:sekolahku/models/session.dart';
import 'package:sekolahku/services/firebase_service.dart';
import 'package:sekolahku/widgets/skeleton.dart';
import 'package:sekolahku/widgets/widgets.dart';
import 'package:sekolahku/models/role.dart';
import 'package:sekolahku/views/home/wali_child.dart';

/// Bungkus isi layar: mode tab = Column, mode halaman = AppPage lengkap.
Widget _layout(bool embedded, String judul, List<Widget> isi) => embedded
    ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: isi)
    : AppPage(judul, isi);

/// Baris kecil ikon + teks untuk metadata catatan (NIS, waktu).
Widget _meta(IconData icon, String text) =>
    Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 13, color: kMuted),
      const SizedBox(width: 4),
      Text(text, style: const TextStyle(color: kMuted, fontSize: 11)),
    ]);

/// Catatan guru (PRD F11).
///
/// Visibilitas: `internal` (guru + wali kelas) atau `terlihat`
/// (siswa + wali murid).
class CatatanScreen extends StatelessWidget {
  /// true = tampil sebagai isi tab Akademik (tanpa AppPage/Scaffold/FAB).
  final bool embedded;

  const CatatanScreen({super.key, this.embedded = false});

  /// Wali di dalam tab: WaliChildScope tetap dipakai, tapi tunggu anak aktif
  /// dulu — versi memuatnya mengembalikan AppPage yang tak boleh ada di
  /// dalam ListView milik tab Akademik.
  Widget _embeddedWali(String title) => ValueListenableBuilder<ActiveChild>(
        valueListenable: Session.child,
        builder: (c, child, _) {
          if (child.isEmpty) return const SkeletonList();
          return WaliChildScope(
            title: title,
            builder: (c, nis, nama, kelas) => _notesPage(nis),
          );
        },
      );

  @override
  Widget build(BuildContext c) {
    if (Session.isGuru || Session.isAdmin) {
      final isi = <Widget>[
        const Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: Text(
            'Catatan personal untuk siswa. Pilih visibilitas internal atau terlihat oleh siswa & wali murid.',
            style: TextStyle(color: kMuted, fontSize: 12),
          ),
        ),
        // Di tab Akademik tidak ada FAB, jadi tombol tulis ditaruh di isi.
        if (embedded)
          Btn('Tulis catatan baru', () => go(c, const CatatanForm()),
              outlined: true, icon: Icons.edit_rounded),
        StreamBuilder<List<TeacherNote>>(
          stream: FirebaseService.i.allNotes(),
          builder: (c, snap) {
            if (snap.hasError) {
              return GalatMuatan.dari(snap.error);
            }
            if (!snap.hasData) return const TundaGalat(child: LoadingBox());
            var notes = snap.data ?? const <TeacherNote>[];
            if (Session.isWaliKelas) {
              notes = notes.where((n) => n.kelas == Session.waliKelas).toList();
            }
            if (notes.isEmpty) {
              return EmptyState('📝', 'Belum ada catatan',
                  sub: embedded
                      ? 'Tekan tombol tulis catatan di atas untuk memulai.'
                      : 'Tekan tombol + untuk menulis catatan baru.');
            }
            return Column(children: [
              for (final n in notes)
                Card2(
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const IconTile(Icons.sticky_note_2_outlined, size: 42),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(children: [
                                  Expanded(
                                    child: Text('${n.guruName} · ${n.kelas}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12.5)),
                                  ),
                                  const SizedBox(width: 6),
                                  Pill(n.terlihat ? 'Terlihat' : 'Internal',
                                      bg: n.terlihat ? kGreenBg : kAmberBg,
                                      fg: n.terlihat ? kGreen : kAmber),
                                ]),
                                const SizedBox(height: 6),
                                Text(n.text,
                                    style: const TextStyle(
                                        fontSize: 13, height: 1.4)),
                                const SizedBox(height: 6),
                                Wrap(spacing: 12, runSpacing: 4, children: [
                                  _meta(Icons.badge_outlined, 'NIS ${n.nis}'),
                                  _meta(Icons.schedule_rounded,
                                      fmtDateTime(n.createdAt)),
                                ]),
                              ]),
                        ),
                      ]),
                ),
            ]);
          },
        ),
      ];
      if (embedded) {
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch, children: isi);
      }
      return AppPage('Catatan guru', isi,
          fab: fabAdd(() => go(c, const CatatanForm())));
    }

    if (Session.isWali) {
      if (!embedded) {
        return WaliChildScope(
          title: 'Catatan guru',
          builder: (c, nis, nama, kelas) => _notesPage(nis),
        );
      }
      return _embeddedWali('Catatan guru');
    }
    final nis = Session.nis;
    if (nis == null || nis.isEmpty) {
      return _layout(embedded, 'Catatan guru', const [
        EmptyState('🔗', 'Belum ada anak tertaut'),
      ]);
    }
    return _notesPage(nis);
  }

  Widget _notesPage(String nis) => _layout(embedded, 'Catatan guru', [
        StreamBuilder<List<TeacherNote>>(
          stream: FirebaseService.i.notesFor(nis, onlyVisible: true),
          builder: (c, snap) {
            if (snap.hasError) {
              return GalatMuatan.dari(snap.error);
            }
            if (!snap.hasData) return const TundaGalat(child: LoadingBox());
            final notes = snap.data ?? const <TeacherNote>[];
            if (notes.isEmpty) {
              return const EmptyState('📝', 'Belum ada catatan',
                  sub: 'Catatan guru yang dibagikan akan tampil di sini.');
            }
            return Column(children: [
              for (final n in notes)
                Card2(
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const IconTile(Icons.sticky_note_2_outlined, size: 42),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(children: [
                                  Expanded(
                                    child: Text(n.guruName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12.5)),
                                  ),
                                  const SizedBox(width: 6),
                                  const Pill('Terlihat',
                                      bg: kGreenBg, fg: kGreen),
                                ]),
                                const SizedBox(height: 6),
                                Text(n.text,
                                    style: const TextStyle(
                                        fontSize: 13, height: 1.4)),
                                const SizedBox(height: 6),
                                _meta(Icons.schedule_rounded,
                                    fmtDateTime(n.createdAt)),
                              ]),
                        ),
                      ]),
                ),
            ]);
          },
        ),
      ]);
}

class CatatanForm extends StatefulWidget {
  const CatatanForm({super.key});
  @override
  State<CatatanForm> createState() => _CatatanFormState();
}

class _CatatanFormState extends State<CatatanForm> {
  final text = TextEditingController();
  final _cSiswa = Kolom('Siswa');
  final _cKelas = Kolom('Kelas');
  final _cCatatan = Kolom('Catatan');
  String? kelas;
  String? nis;
  String visibility = 'internal';
  bool busy = false;

  @override
  Widget build(BuildContext c) => AppPage('Catatan baru', [
        StreamBuilder<List<Student>>(
          stream: FirebaseService.i.studentsStream(),
          builder: (c, snap) {
            if (snap.hasError) {
              return GalatMuatan.dari(snap.error);
            }
            final students = snap.data ?? const <Student>[];
            final kelasList = students.map((s) => s.kelas).toSet().toList()
              ..sort();
            final inKelas =
                students.where((s) => s.kelas == (kelas ?? '')).toList();
            return Column(children: [
              DropdownButtonFormField<String>(
                initialValue: kelas,
                isExpanded: true,
                decoration: const InputDecoration(
                    labelText: 'Kelas',
                    prefixIcon: Icon(Icons.class_rounded, size: 18)),
                items: [
                  for (final k in kelasList)
                    DropdownMenuItem(value: k, child: Text(k)),
                ],
                onChanged: (v) => setState(() {
                  kelas = v;
                  nis = null;
                }),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: nis,
                isExpanded: true,
                decoration: const InputDecoration(
                    labelText: 'Siswa',
                    prefixIcon: Icon(Icons.person_outline_rounded, size: 18)),
                items: [
                  for (final s in inKelas)
                    DropdownMenuItem(
                        value: s.nis, child: Text('${s.name} · ${s.nis}')),
                ],
                onChanged: (v) => setState(() => nis = v),
              ),
              const SizedBox(height: 10),
            ]);
          },
        ),
        Field('Catatan', controller: text, maxLines: 4, kolom: _cCatatan),
        const Text('Visibilitas',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
        const SizedBox(height: 6),
        Chips(
            const ['Internal', 'Terlihat'],
            visibility == 'internal' ? 0 : 1,
            (i) =>
                setState(() => visibility = i == 0 ? 'internal' : 'terlihat')),
        const SizedBox(height: 4),
        Card2(
          color: visibility == 'internal' ? kAmberBg : kGreenBg,
          child: Row(children: [
            Icon(
                visibility == 'internal'
                    ? Icons.lock_outline_rounded
                    : Icons.visibility_outlined,
                size: 16,
                color: visibility == 'internal' ? kAmber : kGreen),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                visibility == 'internal'
                    ? 'Hanya guru dan wali kelas yang bisa membaca catatan ini.'
                    : 'Siswa dan wali murid dapat membaca catatan ini.',
                style: TextStyle(
                    color: visibility == 'internal' ? kAmber : kGreen,
                    fontSize: 12),
              ),
            ),
          ]),
        ),
        Btn(busy ? 'Menyimpan...' : 'Simpan catatan', busy ? null : _save),
      ]);

  Future<void> _save() async {
    final salah = periksa({
      _cSiswa: nis == null ? 'Pilih siswa dulu' : null,
      _cKelas: kelas == null ? 'Pilih kelas' : null,
      _cCatatan: salahWajib(text.text, 'Catatan', min: 5),
    });
    if (!salah.cocok) {
      toast(context, salah.pesan);
      return;
    }
    setState(() => busy = true);
    try {
      await FirebaseService.i.addNote(TeacherNote(
        id: '',
        nis: nis!,
        kelas: kelas!,
        text: text.text.trim(),
        visibility: visibility,
        guruUid: Session.uid ?? '',
        guruName: Session.name,
        createdAt: DateTime.now(),
      ));
      if (!mounted) return;
      Navigator.pop(context);
      toast(context, 'Catatan tersimpan');
    } catch (e) {
      if (mounted) toast(context, pesanGalat(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}
