import 'package:flutter/material.dart';

import 'package:sekolahku/core/theme.dart';
import 'package:sekolahku/models/academic.dart';
import 'package:sekolahku/models/session.dart';
import 'package:sekolahku/services/firebase_service.dart';
import 'package:sekolahku/widgets/widgets.dart';
import 'package:sekolahku/models/role.dart';

/// Catatan guru (PRD F11).
///
/// Visibilitas: `internal` (guru + wali kelas) atau `terlihat`
/// (siswa + wali murid).
class CatatanScreen extends StatelessWidget {
  const CatatanScreen({super.key});

  @override
  Widget build(BuildContext c) {
    if (Session.isGuru || Session.isAdmin) {
      return AppPage('Catatan guru', [
        const Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: Text(
            'Catatan personal untuk siswa. Pilih visibilitas internal atau terlihat oleh siswa & wali murid.',
            style: TextStyle(color: kMuted, fontSize: 12),
          ),
        ),
        StreamBuilder<List<TeacherNote>>(
          stream: FirebaseService.i.allNotes(),
          builder: (c, snap) {
            if (!snap.hasData) return const LoadingBox();
            var notes = snap.data ?? const <TeacherNote>[];
            if (Session.isWaliKelas) {
              notes = notes.where((n) => n.kelas == Session.waliKelas).toList();
            }
            if (notes.isEmpty) {
              return const EmptyState('📝', 'Belum ada catatan',
                  sub: 'Tekan tombol + untuk menulis catatan baru.');
            }
            return Column(children: [
              for (final n in notes)
                Card2(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Expanded(
                            child: Text('${n.guruName} · ${n.kelas}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12)),
                          ),
                          Pill(n.terlihat ? 'Terlihat' : 'Internal',
                              bg: n.terlihat ? kGreenBg : kYellowBg,
                              fg: n.terlihat ? kGreen : kAmber),
                        ]),
                        const SizedBox(height: 4),
                        Text(n.text),
                        const SizedBox(height: 4),
                        Text(
                            'NIS ${n.nis} · ${fmtDateTime(n.createdAt)}',
                            style: const TextStyle(
                                color: kMuted, fontSize: 11)),
                      ]),
                ),
            ]);
          },
        ),
      ], fab: fabAdd(() => go(c, const CatatanForm())));
    }

    final nis = Session.isWali ? Session.activeChildNis : Session.nis;
    if (nis == null || nis.isEmpty) {
      return AppPage('Catatan guru', [
        const EmptyState('🔗', 'Belum ada anak tertaut'),
      ]);
    }
    return AppPage('Catatan guru', [
      StreamBuilder<List<TeacherNote>>(
        stream: FirebaseService.i.notesFor(nis, onlyVisible: true),
        builder: (c, snap) {
          if (!snap.hasData) return const LoadingBox();
          final notes = snap.data ?? const <TeacherNote>[];
          if (notes.isEmpty) {
            return const EmptyState('📝', 'Belum ada catatan',
                sub: 'Catatan guru yang dibagikan akan tampil di sini.');
          }
          return Column(children: [
            for (final n in notes)
              Card2(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(n.guruName,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 12)),
                      const SizedBox(height: 4),
                      Text(n.text),
                      const SizedBox(height: 4),
                      Text(fmtDateTime(n.createdAt),
                          style: const TextStyle(
                              color: kMuted, fontSize: 11)),
                    ]),
              ),
          ]);
        },
      ),
    ]);
  }
}

class CatatanForm extends StatefulWidget {
  const CatatanForm({super.key});
  @override
  State<CatatanForm> createState() => _CatatanFormState();
}

class _CatatanFormState extends State<CatatanForm> {
  final text = TextEditingController();
  String? kelas;
  String? nis;
  String visibility = 'internal';
  bool busy = false;

  @override
  Widget build(BuildContext c) => AppPage('Catatan baru', [
        StreamBuilder<List<Student>>(
          stream: FirebaseService.i.studentsStream(),
          builder: (c, snap) {
            final students = snap.data ?? const <Student>[];
            final kelasList = students.map((s) => s.kelas).toSet().toList()
              ..sort();
            final inKelas =
                students.where((s) => s.kelas == (kelas ?? '')).toList();
            return Column(children: [
              DropdownButtonFormField<String>(
                initialValue: kelas,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Kelas'),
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
                decoration: const InputDecoration(labelText: 'Siswa'),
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
        Field('Catatan', controller: text, maxLines: 4),
        const Text('Visibilitas',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
        const SizedBox(height: 6),
        Chips(['Internal', 'Terlihat'], visibility == 'internal' ? 0 : 1,
            (i) => setState(() => visibility = i == 0 ? 'internal' : 'terlihat')),
        const SizedBox(height: 4),
        Card2(
          color: kYellowBg,
          child: Text(
            visibility == 'internal'
                ? 'Hanya guru dan wali kelas yang bisa membaca catatan ini.'
                : 'Siswa dan wali murid dapat membaca catatan ini.',
            style: const TextStyle(color: kAmber, fontSize: 12),
          ),
        ),
        Btn(busy ? 'Menyimpan...' : 'Simpan catatan', busy ? null : _save),
      ]);

  Future<void> _save() async {
    if (nis == null || kelas == null || text.text.trim().isEmpty) {
      toast(context, 'Lengkapi siswa dan isi catatan');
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
      if (mounted) toast(context, 'Gagal: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}
