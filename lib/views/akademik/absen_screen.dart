import 'package:flutter/material.dart';

import 'package:sekolahku/core/theme.dart';
import 'package:sekolahku/models/academic.dart';
import 'package:sekolahku/models/role.dart';
import 'package:sekolahku/models/session.dart';
import 'package:sekolahku/services/firebase_service.dart';
import 'package:sekolahku/widgets/widgets.dart';

/// Absensi (PRD F10).
class AbsenScreen extends StatefulWidget {
  const AbsenScreen({super.key});
  @override
  State<AbsenScreen> createState() => _AbsenScreenState();
}

class _AbsenScreenState extends State<AbsenScreen> {
  bool input = false;

  bool get _isTeacher => Session.isGuru || Session.isAdmin;

  @override
  Widget build(BuildContext c) {
    if (!_isTeacher) {
      final nis = Session.isWali ? Session.activeChildNis : Session.nis;
      if (nis == null || nis.isEmpty) {
        return AppPage('Absensi', [
          const EmptyState('🔗', 'Belum ada anak tertaut'),
        ]);
      }
      return AppPage('Absensi', [_Recap(nis: nis)]);
    }
    return AppPage(
      'Absensi',
      [
        Chips(['Rekap', 'Input absen'], input ? 1 : 0,
            (i) => setState(() => input = i == 1)),
        const SizedBox(height: 4),
        if (input)
          Column(children: [
            const EmptyState('🗓️', 'Input absen per pertemuan',
                sub: 'Pilih kelas & mapel, lalu tandai Hadir/Sakit/Izin/Alpa.'),
            Btn('Mulai input absen', () => go(c, const AbsenForm())),
          ])
        else
          _ClassRecap(),
      ],
      fab: input ? fabAdd(() => go(c, const AbsenForm())) : null,
    );
  }
}

class _Recap extends StatelessWidget {
  final String nis;
  const _Recap({required this.nis});

  @override
  Widget build(BuildContext c) => StreamBuilder<List<Attendance>>(
        stream: FirebaseService.i.attendanceFor(nis),
        builder: (c, snap) {
          if (!snap.hasData) return const LoadingBox();
          final list = snap.data ?? const <Attendance>[];
          if (list.isEmpty) {
            return const EmptyState('🗓️', 'Belum ada data kehadiran');
          }
          final hadir = list.where((a) => a.status == 'Hadir').length;
          final sakit = list.where((a) => a.status == 'Sakit').length;
          final izin = list.where((a) => a.status == 'Izin').length;
          final alpa = list.where((a) => a.status == 'Alpa').length;
          final pct = (hadir * 100 / list.length).round();
          return Column(children: [
            Row(children: [
              statBox('$pct%', 'Kehadiran', kGreenBg),
              statBox('$hadir', 'Hadir', kSoft),
              statBox('$alpa', 'Alpa', kRedBg),
            ]),
            Row(children: [
              statBox('$sakit', 'Sakit', kYellowBg),
              statBox('$izin', 'Izin', kBlueBg),
              statBox('${list.length}', 'Pertemuan', kBg),
            ]),
            const SizedBox(height: 8),
            for (final a in list.take(20))
              Card2(
                child: Row(children: [
                  Emoji(
                      switch (a.status) {
                        'Hadir' => '✅',
                        'Sakit' => '🤒',
                        'Izin' => '📄',
                        _ => '❌',
                      },
                      size: 40),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${a.mapel} · pertemuan ${a.pertemuan}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600)),
                          Text('${fmtDate(a.tanggal)} · ${a.guruName}',
                              style: const TextStyle(
                                  color: kMuted, fontSize: 11)),
                        ]),
                  ),
                  Pill.status(a.status),
                ]),
              ),
          ]);
        },
      );
}

class _ClassRecap extends StatelessWidget {
  @override
  Widget build(BuildContext c) => StreamBuilder<List<Student>>(
        stream: FirebaseService.i.studentsStream(),
        builder: (c, ss) {
          final students = ss.data ?? const <Student>[];
          final kelas = Session.isWaliKelas ? Session.waliKelas : null;
          final filtered = students
              .where((s) => kelas == null || s.kelas == kelas)
              .toList();
          if (filtered.isEmpty) {
            return const EmptyState('🗓️', 'Belum ada siswa',
                sub: 'Tambahkan siswa melalui menu Manajemen pengguna.');
          }
          return StreamBuilder<List<Attendance>>(
            stream: FirebaseService.i.allAttendance(),
            builder: (c, as) {
              final all = as.data ?? const <Attendance>[];
              return Column(children: [
                if (kelas != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Pill('Kelas $kelas', bg: kSoft, fg: kPrimary),
                    ),
                  ),
                for (final s in filtered)
                  _row(s, all.where((a) => a.nis == s.nis).toList()),
              ]);
            },
          );
        },
      );

  Widget _row(Student s, List<Attendance> list) {
    if (list.isEmpty) {
      return Card2(
        child: Row(children: [
          const Emoji('🧑‍🎓', size: 40),
          const SizedBox(width: 10),
          Expanded(child: Text(s.name)),
          const Text('Belum ada data',
              style: TextStyle(color: kMuted, fontSize: 11)),
        ]),
      );
    }
    final hadir = list.where((a) => a.status == 'Hadir').length;
    final pct = (hadir * 100 / list.length).round();
    final alpa = list.where((a) => a.status == 'Alpa').length;
    return Card2(
      child: Row(children: [
        const Emoji('🧑‍🎓', size: 40),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.name,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                Text('${s.kelas} · ${list.length} pertemuan',
                    style: const TextStyle(color: kMuted, fontSize: 11)),
              ]),
        ),
        if (alpa > 0) Pill('$alpa alpa', bg: kRedBg, fg: kRed),
        const SizedBox(width: 6),
        Pill('$pct%', bg: pct >= 80 ? kGreenBg : kYellowBg,
            fg: pct >= 80 ? kGreen : kAmber),
      ]),
    );
  }
}

class AbsenForm extends StatefulWidget {
  const AbsenForm({super.key});
  @override
  State<AbsenForm> createState() => _AbsenFormState();
}

class _AbsenFormState extends State<AbsenForm> {
  String? kelas;
  String mapel = '';
  DateTime tanggal = DateTime.now();
  int pertemuan = 1;
  final Map<String, String> status = {};
  bool busy = false;

  @override
  Widget build(BuildContext c) => AppPage('Input absen', [
        StreamBuilder<List<Student>>(
          stream: FirebaseService.i.studentsStream(),
          builder: (c, snap) {
            final students = snap.data ?? const <Student>[];
            final kelasList = students.map((s) => s.kelas).toSet().toList()
              ..sort();
            final inKelas =
                students.where((s) => s.kelas == (kelas ?? '')).toList();
            for (final s in inKelas) {
              status.putIfAbsent(s.nis, () => 'Hadir');
            }
            return Column(children: [
              DropdownButtonFormField<String>(
                initialValue: kelas,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Kelas'),
                items: [
                  for (final k in kelasList)
                    DropdownMenuItem(value: k, child: Text(k)),
                ],
                onChanged: (v) => setState(() => kelas = v),
              ),
              const SizedBox(height: 10),
              _mapelField(),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: Card2(
                    onTap: _pickDate,
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Tanggal',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 12)),
                          Text(fmtDateFull(tanggal),
                              style: const TextStyle(
                                  color: kMuted, fontSize: 11)),
                        ]),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Card2(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Pertemuan',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 12)),
                          Row(children: [
                            IconButton(
                              icon: const Icon(Icons.remove, size: 16),
                              onPressed: pertemuan > 1
                                  ? () => setState(() => pertemuan--)
                                  : null,
                            ),
                            Text('$pertemuan'),
                            IconButton(
                              icon: const Icon(Icons.add, size: 16),
                              onPressed: () => setState(() => pertemuan++),
                            ),
                          ]),
                        ]),
                  ),
                ),
              ]),
              const SizedBox(height: 8),
              if (inKelas.isEmpty)
                const EmptyState('🧑‍🎓', 'Pilih kelas',
                    sub: 'Daftar siswa akan muncul di sini.')
              else
                for (final s in inKelas)
                  Card2(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.name,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600)),
                          const SizedBox(height: 6),
                          Wrap(spacing: 6, runSpacing: 6, children: [
                            for (final st in statusAbsenList)
                              ChoiceChip(
                                label: Text(st),
                                selected: status[s.nis] == st,
                                showCheckmark: false,
                                selectedColor: st == 'Hadir'
                                    ? kGreen
                                    : (st == 'Alpa' ? kRed : kPrimary),
                                labelStyle: TextStyle(
                                    fontSize: 11,
                                    color: status[s.nis] == st
                                        ? Colors.white
                                        : kInk),
                                onSelected: (_) =>
                                    setState(() => status[s.nis] = st),
                              ),
                          ]),
                        ]),
                  ),
            ]);
          },
        ),
        const SizedBox(height: 8),
        Btn(busy ? 'Menyimpan...' : 'Simpan absensi', busy ? null : _save),
      ]);

  /// Mapel yang boleh dipilih: admin semua, guru hanya mapel yang diampu.
  List<String> _opsiMapel() {
    if (Session.isAdmin) return mapelList;
    return Session.user?.mapel ?? const <String>[];
  }

  Widget _mapelField() {
    final options = _opsiMapel();
    return DropdownButtonFormField<String>(
      initialValue: options.contains(mapel) ? mapel : null,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Mata pelajaran'),
      items: [
        for (final m in options) DropdownMenuItem(value: m, child: Text(m)),
      ],
      onChanged: (v) => setState(() => mapel = v ?? mapel),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: tanggal,
      firstDate: DateTime.now().subtract(const Duration(days: 120)),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => tanggal = picked);
  }

  Future<void> _save() async {
    final mapelDipilih = _opsiMapel().contains(mapel) ? mapel : null;
    if (_opsiMapel().isEmpty) {
      toast(context, 'Mapel akun ini belum diatur admin');
      return;
    }
    if (kelas == null || mapelDipilih == null || status.isEmpty) {
      toast(context, 'Pilih kelas dan mapel terlebih dahulu');
      return;
    }
    setState(() => busy = true);
    try {
      await FirebaseService.i.saveAttendance(
        kelas: kelas!,
        mapel: mapelDipilih,
        tanggal: tanggal,
        pertemuan: pertemuan,
        statusByNis: Map.of(status),
        nameByNis: const {},
      );
      if (!mounted) return;
      Navigator.pop(context);
      toast(context, 'Absensi tersimpan');
    } catch (e) {
      if (mounted) toast(context, 'Gagal: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}
