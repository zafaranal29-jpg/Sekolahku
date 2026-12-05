import 'package:flutter/material.dart';

import 'package:sekolahku/core/galat.dart';
import 'package:sekolahku/core/theme.dart';
import 'package:sekolahku/models/academic.dart';
import 'package:sekolahku/models/role.dart';
import 'package:sekolahku/models/session.dart';
import 'package:sekolahku/services/firebase_service.dart';
import 'package:sekolahku/widgets/skeleton.dart';
import 'package:sekolahku/widgets/widgets.dart';
import 'package:sekolahku/views/home/wali_child.dart';

/// Bungkus isi layar: mode tab = Column, mode halaman = AppPage lengkap.
Widget _layout(bool embedded, String judul, List<Widget> isi) => embedded
    ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: isi)
    : AppPage(judul, isi);

/// Warna status absensi — satu sumber biar konsisten di seluruh layar.
///   Hadir = hijau, Sakit = amber, Izin = biru, Alpa = merah.
(Color, Color, IconData) _absenStyle(String status) => switch (status) {
      'Hadir' => (kGreenBg, kGreen, Icons.check_circle_rounded),
      'Sakit' => (kAmberBg, kAmber, Icons.sick_rounded),
      'Izin' => (kSoft, kAccent, Icons.assignment_turned_in_rounded),
      _ => (kRedBg, kRed, Icons.cancel_rounded), // Alpa
    };

/// Pil status absensi berwarna sesuai statusnya.
class _StatusPill extends StatelessWidget {
  final String status;
  const _StatusPill(this.status);

  @override
  Widget build(BuildContext c) {
    final (bg, fg, icon) = _absenStyle(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(kRPill)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 13, color: fg),
        const SizedBox(width: 5),
        Text(status,
            style: TextStyle(
                color: fg, fontSize: 11, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

/// Chip pilih status pada form input absen (Hadir/Sakit/Izin/Alpa).
class _StatusChip extends StatelessWidget {
  final String status;
  final bool selected;
  final VoidCallback onTap;
  const _StatusChip(this.status, {required this.selected, required this.onTap});

  @override
  Widget build(BuildContext c) {
    final (bg, fg, icon) = _absenStyle(status);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? bg : kField,
          borderRadius: BorderRadius.circular(kRPill),
          border: Border.all(
              color: selected ? fg.withValues(alpha: .55) : kLine, width: 1.2),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 14, color: selected ? fg : kMuted),
          const SizedBox(width: 6),
          Text(status,
              style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: selected ? fg : kMuted)),
        ]),
      ),
    );
  }
}

/// Absensi (PRD F10).
class AbsenScreen extends StatefulWidget {
  /// true = tampil sebagai isi tab Akademik (tanpa AppPage/Scaffold/FAB).
  final bool embedded;

  const AbsenScreen({super.key, this.embedded = false});
  @override
  State<AbsenScreen> createState() => _AbsenScreenState();
}

class _AbsenScreenState extends State<AbsenScreen> {
  bool input = false;

  bool get _isTeacher => Session.isGuru || Session.isAdmin;

  /// Wali di dalam tab: WaliChildScope tetap dipakai, tapi tunggu anak aktif
  /// dulu — versi memuatnya mengembalikan AppPage yang tak boleh ada di
  /// dalam ListView milik tab Akademik.
  Widget _embeddedWali(Widget Function(String nis) isi) =>
      ValueListenableBuilder<ActiveChild>(
        valueListenable: Session.child,
        builder: (c, child, _) {
          if (child.isEmpty) return const SkeletonList();
          return WaliChildScope(
            title: 'Absensi',
            builder: (c, nis, nama, kelas) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [isi(nis)],
            ),
          );
        },
      );

  @override
  Widget build(BuildContext c) {
    if (!_isTeacher) {
      if (Session.isWali) {
        if (!widget.embedded) {
          return WaliChildScope(
            title: 'Absensi',
            builder: (c, nis, nama, kelas) =>
                AppPage('Absensi', [_Recap(nis: nis)]),
          );
        }
        return _embeddedWali((nis) => _Recap(nis: nis));
      }
      final nis = Session.nis;
      if (nis == null || nis.isEmpty) {
        return _layout(widget.embedded, 'Absensi', const [
          EmptyState('🔗', 'Belum ada anak tertaut'),
        ]);
      }
      return _layout(widget.embedded, 'Absensi', [_Recap(nis: nis)]);
    }

    final isi = <Widget>[
      Chips(const ['Rekap', 'Input absen'], input ? 1 : 0,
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
      // Di tab Akademik tidak ada FAB, jadi jalan pintas input ditaruh di isi.
      if (widget.embedded && !input)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Btn('Input absen kelas', () => go(c, const AbsenForm()),
              outlined: true, icon: Icons.add_rounded),
        ),
    ];
    if (widget.embedded) {
      return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch, children: isi);
    }
    return AppPage('Absensi', isi,
        fab: input ? fabAdd(() => go(c, const AbsenForm())) : null);
  }
}

class _Recap extends StatelessWidget {
  final String nis;
  const _Recap({required this.nis});

  @override
  Widget build(BuildContext c) => StreamBuilder<List<Attendance>>(
        stream: FirebaseService.i.attendanceFor(nis),
        builder: (c, snap) {
          if (snap.hasError) {
            return GalatMuatan.dari(snap.error);
          }
          if (!snap.hasData) return const TundaGalat(child: LoadingBox());
          final list = snap.data ?? const <Attendance>[];
          if (list.isEmpty) {
            return const EmptyState('🗓️', 'Belum ada data kehadiran');
          }
          final total = list.length;
          final hadir = list.where((a) => a.status == 'Hadir').length;
          final sakit = list.where((a) => a.status == 'Sakit').length;
          final izin = list.where((a) => a.status == 'Izin').length;
          final alpa = list.where((a) => a.status == 'Alpa').length;
          final pct = (hadir * 100 / total).round();
          return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GCard(
                  child: Row(children: [
                    ProgressRing(
                      value: hadir / total,
                      label: '$pct%',
                      sub: 'hadir',
                      size: 78,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Rekap kehadiran',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800)),
                            const SizedBox(height: 4),
                            Text('$hadir dari $total pertemuan dihadiri',
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 12)),
                            const SizedBox(height: 8),
                            Row(children: [
                              const Icon(Icons.emoji_events_rounded,
                                  size: 14, color: Colors.white70),
                              const SizedBox(width: 6),
                              Text(
                                  pct >= 80
                                      ? 'Kehadiran baik'
                                      : 'Perlu ditingkatkan',
                                  style: const TextStyle(
                                      color: Colors.white70, fontSize: 11.5)),
                            ]),
                          ]),
                    ),
                  ]),
                ),
                MiniBars(
                    'Sebaran status',
                    [hadir / total, sakit / total, izin / total, alpa / total],
                    const ['Hadir', 'Sakit', 'Izin', 'Alpa']),
                const SizedBox(height: 4),
                Row(children: [
                  statTile(
                      icon: Icons.check_circle_rounded,
                      value: '$hadir',
                      label: 'Hadir',
                      bg: kGreenBg,
                      fg: kGreen),
                  statTile(
                      icon: Icons.sick_rounded,
                      value: '$sakit',
                      label: 'Sakit',
                      bg: kAmberBg,
                      fg: kAmber),
                  statTile(
                      icon: Icons.assignment_turned_in_rounded,
                      value: '$izin',
                      label: 'Izin',
                      bg: kSoft,
                      fg: kAccent),
                  statTile(
                      icon: Icons.cancel_rounded,
                      value: '$alpa',
                      label: 'Alpa',
                      bg: kRedBg,
                      fg: kRed),
                ]),
                const SectionHead('Riwayat kehadiran'),
                for (final a in list.take(20))
                  Card2(
                    child: Row(children: [
                      DateBadge(a.tanggal),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${a.mapel} · pertemuan ${a.pertemuan}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13)),
                              const SizedBox(height: 2),
                              Text(a.guruName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      color: kMuted, fontSize: 11.5)),
                            ]),
                      ),
                      const SizedBox(width: 8),
                      _StatusPill(a.status),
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
          if (ss.hasError) {
            return GalatMuatan.dari(ss.error);
          }
          final students = ss.data ?? const <Student>[];
          final kelas = Session.isWaliKelas ? Session.waliKelas : null;
          final filtered =
              students.where((s) => kelas == null || s.kelas == kelas).toList();
          if (filtered.isEmpty) {
            return const EmptyState('🗓️', 'Belum ada siswa',
                sub: 'Tambahkan siswa melalui menu Manajemen pengguna.');
          }
          return StreamBuilder<List<Attendance>>(
            stream: FirebaseService.i.allAttendance(),
            builder: (c, as) {
              if (as.hasError) {
                return GalatMuatan.dari(as.error);
              }
              final all = as.data ?? const <Attendance>[];
              return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (kelas != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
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
          const IconTile(Icons.person_rounded, size: 42),
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 13.5)),
              const SizedBox(height: 2),
              Text('${s.kelas} · belum ada data',
                  style: const TextStyle(color: kMuted, fontSize: 11.5)),
            ]),
          ),
        ]),
      );
    }
    final total = list.length;
    final hadir = list.where((a) => a.status == 'Hadir').length;
    final pct = (hadir * 100 / total).round();
    final alpa = list.where((a) => a.status == 'Alpa').length;
    final ringColor = pct >= 80 ? kGreen : kAmber;
    return Card2(
      child: Row(children: [
        ProgressRing(
          value: hadir / total,
          label: '$pct%',
          sub: '',
          size: 54,
          color: ringColor,
          track: kLine,
          textColor: kInk,
        ),
        const SizedBox(width: 12),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontWeight: FontWeight.w700, fontSize: 13.5)),
            const SizedBox(height: 2),
            Text('${s.kelas} · $total pertemuan',
                style: const TextStyle(color: kMuted, fontSize: 11.5)),
          ]),
        ),
        if (alpa > 0) Pill('$alpa alpa', bg: kRedBg, fg: kRed),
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
            if (snap.hasError) {
              return GalatMuatan.dari(snap.error);
            }
            final students = snap.data ?? const <Student>[];
            final kelasList = students.map((s) => s.kelas).toSet().toList()
              ..sort();
            final inKelas =
                students.where((s) => s.kelas == (kelas ?? '')).toList();
            for (final s in inKelas) {
              status.putIfAbsent(s.nis, () => 'Hadir');
            }
            return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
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
                    onChanged: (v) => setState(() => kelas = v),
                  ),
                  const SizedBox(height: 10),
                  _mapelField(),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(
                      child: Card2(
                        onTap: _pickDate,
                        child: Row(children: [
                          const IconTile(Icons.event_rounded, size: 40),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Tanggal',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12)),
                                  Text(fmtDateFull(tanggal),
                                      style: const TextStyle(
                                          color: kMuted, fontSize: 11)),
                                ]),
                          ),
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
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12)),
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
                    const EmptyState('🧑‍🎓', 'Pilih kelas & mapel',
                        sub: 'Daftar siswa muncul setelah kelas dan mata '
                            'pelajaran dipilih.')
                  else ...[
                    const SectionHead('Tandai kehadiran'),
                    for (final s in inKelas)
                      Card2(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                const IconTile(Icons.person_rounded, size: 34),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(s.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13.5)),
                                ),
                              ]),
                              const SizedBox(height: 8),
                              Wrap(spacing: 6, runSpacing: 6, children: [
                                for (final st in statusAbsenList)
                                  _StatusChip(
                                    st,
                                    selected: status[s.nis] == st,
                                    onTap: () =>
                                        setState(() => status[s.nis] = st),
                                  ),
                              ]),
                            ]),
                      ),
                  ],
                ]);
          },
        ),
        const SizedBox(height: 8),
        // Tombol redup sampai datanya siap: sebelumnya tampil aktif penuh
        // padahal belum ada kelas/mapel/siswa dan hanya memunculkan toast.
        Btn(
            busy ? 'Menyimpan...' : 'Simpan absensi',
            (busy || kelas == null || mapel.isEmpty || status.isEmpty)
                ? null
                : _save),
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
      decoration: const InputDecoration(
          labelText: 'Mata pelajaran',
          prefixIcon: Icon(Icons.menu_book_outlined, size: 18)),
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
      if (mounted) toast(context, pesanGalat(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}
