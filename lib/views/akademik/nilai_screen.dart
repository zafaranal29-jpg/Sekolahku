import 'package:flutter/material.dart';

import 'package:sekolahku/core/galat.dart';
import 'package:sekolahku/core/theme.dart';
import 'package:sekolahku/core/validasi.dart';
import 'package:sekolahku/models/academic.dart';
import 'package:sekolahku/models/role.dart';
import 'package:sekolahku/models/session.dart';
import 'package:sekolahku/services/firebase_service.dart';
import 'package:sekolahku/widgets/skeleton.dart';
import 'package:sekolahku/widgets/widgets.dart';
import 'package:sekolahku/views/home/wali_child.dart';

/// Bungkus isi layar. Di mode tab (`embedded`) cuma Column — biar bisa
/// ditumpuk di ListView milik Akademik tanpa Scaffold kedua. Di mode halaman
/// biasa tetap AppPage lengkap dengan judul + tombol kembali.
Widget _layout(bool embedded, String judul, List<Widget> isi) => embedded
    ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: isi)
    : AppPage(judul, isi);

/// Nilai (PRD F9).
///
/// - Siswa & wali murid: hanya melihat nilai milik sendiri/anak.
/// - Guru: input nilai per siswa + rekap; wali kelas melihat rekap kelasnya.
/// - Admin: rekap semua.
class NilaiScreen extends StatefulWidget {
  /// true = tampil sebagai isi tab Akademik (tanpa AppPage/Scaffold/FAB).
  final bool embedded;

  const NilaiScreen({super.key, this.embedded = false});
  @override
  State<NilaiScreen> createState() => _NilaiScreenState();
}

class _NilaiScreenState extends State<NilaiScreen> {
  bool inputMode = false;
  String? kelas;

  bool get _isTeacher => Session.isGuru || Session.isAdmin;

  /// Wali di dalam tab: tetap pakai [WaliChildScope], tapi kalau anak aktif
  /// belum siap kita tampilkan skeleton dulu. Alasannya, WaliChildScope
  /// mengembalikan AppPage saat masih memuat — AppPage di dalam ListView
  /// (mode embedded) bakal meledak karena tinggi tak terbatas.
  Widget _embeddedWali(Widget Function(String nis, String nama) isi) =>
      ValueListenableBuilder<ActiveChild>(
        valueListenable: Session.child,
        builder: (c, child, _) {
          if (child.isEmpty) return const SkeletonList();
          return WaliChildScope(
            title: 'Nilai',
            builder: (c, nis, nama, kelas) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [isi(nis, nama)],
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
            title: 'Nilai',
            builder: (c, nis, nama, kelas) =>
                AppPage('Nilai', [_StudentGrades(nis: nis, nama: nama)]),
          );
        }
        return _embeddedWali(
            (nis, nama) => _StudentGrades(nis: nis, nama: nama));
      }
      final nis = Session.nis;
      if (nis == null || nis.isEmpty) {
        return _layout(widget.embedded, 'Nilai', const [
          EmptyState('🔗', 'Belum ada anak tertaut',
              sub: 'Tautkan akun dengan anak Anda terlebih dahulu.'),
        ]);
      }
      return _layout(widget.embedded, 'Nilai',
          [_StudentGrades(nis: nis, nama: Session.name)]);
    }

    final isi = <Widget>[
      Chips(const ['Rekap', 'Input nilai'], inputMode ? 1 : 0,
          (i) => setState(() => inputMode = i == 1)),
      const SizedBox(height: 4),
      if (inputMode)
        _InputHint(onAdd: () => go(c, const NilaiForm()))
      else
        _TeacherRecap(kelas: kelas, onKelas: (v) => setState(() => kelas = v)),
      // Di tab Akademik tidak ada FAB, jadi jalan pintas input ditaruh di isi.
      if (widget.embedded && !inputMode)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Btn('Input nilai siswa', () => go(c, const NilaiForm()),
              outlined: true, icon: Icons.add_rounded),
        ),
    ];
    if (widget.embedded) {
      return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch, children: isi);
    }
    return AppPage('Nilai', isi,
        fab: inputMode ? fabAdd(() => go(c, const NilaiForm())) : null);
  }
}

class _InputHint extends StatelessWidget {
  final VoidCallback onAdd;
  const _InputHint({required this.onAdd});
  @override
  Widget build(BuildContext c) => Column(children: [
        const EmptyState('📊', 'Input nilai siswa',
            sub:
                'Pilih siswa, mapel, jenis penilaian, lalu isi angka 0–100. Tidak ada unggahan file.'),
        Btn('Input nilai sekarang', onAdd),
      ]);
}

// =====================================================================
// SISWA / WALI
// =====================================================================

class _StudentGrades extends StatelessWidget {
  final String nis;
  final String nama;
  const _StudentGrades({required this.nis, required this.nama});

  @override
  Widget build(BuildContext c) => StreamBuilder<List<Grade>>(
        stream: FirebaseService.i.gradesFor(nis),
        builder: (c, snap) {
          if (snap.hasError) {
            return GalatMuatan.dari(snap.error);
          }
          if (!snap.hasData) return const TundaGalat(child: LoadingBox());
          final grades = snap.data ?? const <Grade>[];
          if (grades.isEmpty) {
            return const EmptyState('📊', 'Belum ada nilai',
                sub: 'Nilai akan muncul setelah guru menginputnya.');
          }
          final avg = grades.map((g) => g.nilai).reduce((a, b) => a + b) /
              grades.length;
          final byMapel = <String, List<Grade>>{};
          for (final g in grades) {
            byMapel.putIfAbsent(g.mapel, () => []).add(g);
          }
          final mapelNames = byMapel.keys.toList();
          final mapelAvg = [
            for (final m in mapelNames)
              byMapel[m]!.map((g) => g.nilai).reduce((a, b) => a + b) /
                  byMapel[m]!.length /
                  100
          ];
          return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (nama.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text('Nilai $nama',
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 13)),
                  ),
                Row(children: [
                  statTile(
                      icon: Icons.insights_rounded,
                      value: avg.toStringAsFixed(1),
                      label: 'Rata-rata',
                      bg: kSoft),
                  statTile(
                      icon: Icons.fact_check_outlined,
                      value: '${grades.length}',
                      label: 'Jumlah nilai',
                      bg: kGreenBg,
                      fg: kGreen),
                  statTile(
                      icon: Icons.menu_book_outlined,
                      value: '${byMapel.length}',
                      label: 'Mapel',
                      bg: kYellowBg,
                      fg: kAmber),
                ]),
                const SizedBox(height: 8),
                MiniBars('Rata-rata per mapel', mapelAvg,
                    [for (final m in mapelNames) m.split(' ').first],
                    showValue: true),
                const SizedBox(height: 8),
                for (final m in mapelNames) _mapelCard(m, byMapel[m]!),
              ]);
        },
      );

  Widget _mapelCard(String mapel, List<Grade> list) {
    final avg = list.map((g) => g.nilai).reduce((a, b) => a + b) / list.length;
    final (bg, fg) = avg >= 85
        ? (kGreenBg, kGreen)
        : avg >= 70
            ? (kSoft, kPrimary)
            : (kYellowBg, kAmber);
    return Card2(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const IconTile(Icons.menu_book_rounded,
              size: 36, bg: kSoft, fg: kPrimary),
          const SizedBox(width: 10),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(mapel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 13.5)),
              Text('${list.length} penilaian',
                  style: const TextStyle(color: kMuted, fontSize: 10.5)),
            ]),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
                color: bg, borderRadius: BorderRadius.circular(kRPill)),
            child: Text(avg.toStringAsFixed(1),
                style: TextStyle(
                    color: fg, fontSize: 12.5, fontWeight: FontWeight.w800)),
          ),
        ]),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(kRPill),
          child: LinearProgressIndicator(
            value: (avg / 100).clamp(0.0, 1.0),
            minHeight: 5,
            backgroundColor: kField,
            valueColor: AlwaysStoppedAnimation(fg),
          ),
        ),
        const SizedBox(height: 10),
        for (final g in list.take(4))
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(children: [
              Expanded(
                child: Text('${g.jenis} · ${fmtDate(g.tanggal)}',
                    style: const TextStyle(color: kMuted, fontSize: 11.5)),
              ),
              Text(g.nilai.toStringAsFixed(0),
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 12.5)),
            ]),
          ),
      ]),
    );
  }
}

// =====================================================================
// GURU / ADMIN
// =====================================================================

class _TeacherRecap extends StatefulWidget {
  final String? kelas;
  final ValueChanged<String?> onKelas;
  const _TeacherRecap({required this.kelas, required this.onKelas});
  @override
  State<_TeacherRecap> createState() => _TeacherRecapState();
}

class _TeacherRecapState extends State<_TeacherRecap> {
  @override
  Widget build(BuildContext c) => StreamBuilder<List<Student>>(
        stream: FirebaseService.i.studentsStream(),
        builder: (c, ss) {
          if (ss.hasError) {
            return GalatMuatan.dari(ss.error);
          }
          final students = ss.data ?? const <Student>[];
          final kelasList = students.map((s) => s.kelas).toSet().toList()
            ..sort();
          final names = {for (final s in students) s.nis: s.name};
          final activeKelas =
              widget.kelas ?? (Session.isWaliKelas ? Session.waliKelas : null);
          return Column(children: [
            if (kelasList.isNotEmpty)
              DropdownButtonFormField<String>(
                initialValue:
                    kelasList.contains(activeKelas) ? activeKelas : null,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Filter kelas'),
                items: [
                  for (final k in kelasList)
                    DropdownMenuItem(value: k, child: Text(k)),
                ],
                onChanged: widget.onKelas,
              ),
            const SizedBox(height: 8),
            StreamBuilder<List<Grade>>(
              stream: FirebaseService.i.allGrades(),
              builder: (c, gs) {
                if (gs.hasError) {
                  return GalatMuatan.dari(gs.error);
                }
                if (!gs.hasData) return const LoadingBox();
                final grades = (gs.data ?? [])
                    .where((g) => activeKelas == null || g.kelas == activeKelas)
                    .toList();
                if (grades.isEmpty) {
                  return const EmptyState('📊', 'Belum ada nilai diinput',
                      sub: 'Gunakan tombol + untuk menginput nilai siswa.');
                }
                final byStudent = <String, List<Grade>>{};
                for (final g in grades) {
                  byStudent.putIfAbsent(g.nis, () => []).add(g);
                }
                return Column(children: [
                  for (final e in byStudent.entries)
                    _studentRow(e.key, names[e.key] ?? e.key, e.value),
                ]);
              },
            ),
          ]);
        },
      );

  Widget _studentRow(String nis, String name, List<Grade> list) {
    final avg = list.map((g) => g.nilai).reduce((a, b) => a + b) / list.length;
    return Card2(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const IconTile(Icons.person_rounded, size: 42),
          const SizedBox(width: 10),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
              Text('NIS $nis · ${list.length} nilai',
                  style: const TextStyle(color: kMuted, fontSize: 11)),
            ]),
          ),
          Pill(avg.toStringAsFixed(1),
              bg: avg >= 75 ? kGreenBg : kYellowBg,
              fg: avg >= 75 ? kGreen : kAmber),
        ]),
        const SizedBox(height: 6),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final g in list.take(6))
            Pill('${g.mapel.split(' ').first} ${g.nilai.toStringAsFixed(0)}',
                bg: kBg, fg: kMuted),
          // Sebelumnya 9 nilai hanya tampil 6 tanpa penjelasan.
          if (list.length > 6)
            Pill('+${list.length - 6} lagi', bg: kSoft, fg: kPrimary),
        ]),
      ]),
    );
  }
}

class NilaiForm extends StatefulWidget {
  const NilaiForm({super.key});
  @override
  State<NilaiForm> createState() => _NilaiFormState();
}

class _NilaiFormState extends State<NilaiForm> {
  final nilai = TextEditingController();
  final _cSiswa = Kolom('Siswa');
  final _cMapel = Kolom('Mata pelajaran');
  final _cKelas = Kolom('Kelas');
  final _cNilai = Kolom('Nilai');
  String? kelas;
  String? nis;
  String mapel = '';
  String jenis = jenisNilaiList.first;
  DateTime tanggal = DateTime.now();
  bool busy = false;

  @override
  Widget build(BuildContext c) => AppPage('Input nilai', [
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
              if (kelasList.isEmpty)
                Card2(
                  color: kYellowBg,
                  child: Text(
                    Session.isGuru
                        ? 'Admin belum menetapkan kelas ajar untuk akun ini, jadi belum ada kelas yang bisa diinput.'
                        : 'Belum ada kelas dengan siswa.',
                    style: const TextStyle(color: kAmber, fontSize: 12),
                  ),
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
        _mapelField(),
        const SizedBox(height: 10),
        const Text('Jenis penilaian',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
        const SizedBox(height: 6),
        Chips(jenisNilaiList, jenisNilaiList.indexOf(jenis),
            (i) => setState(() => jenis = jenisNilaiList[i])),
        Field('Nilai (0–100)', controller: nilai, kolom: _cNilai),
        Card2(
          onTap: _pickDate,
          child: Row(children: [
            const IconTile(Icons.event_rounded, size: 42),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Tanggal penilaian',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    Text(fmtDateFull(tanggal),
                        style: const TextStyle(color: kMuted, fontSize: 12)),
                  ]),
            ),
          ]),
        ),
        const SizedBox(height: 10),
        Btn(busy ? 'Menyimpan...' : 'Simpan nilai', busy ? null : _save),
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
      validator: (v) => v == null ? 'Pilih mapel' : null,
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: tanggal,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null) setState(() => tanggal = picked);
  }

  Future<void> _save() async {
    final options = _opsiMapel();
    final mapelDipilih = options.contains(mapel) ? mapel : null;
    if (options.isEmpty) {
      toast(context, 'Mapel akun ini belum diatur admin');
      return;
    }
    final v = double.tryParse(nilai.text.trim().replaceAll(',', '.'));
    // Hanya kolom yang benar-benar kosong/salah yang ditandai.
    final salah = periksa({
      _cSiswa: nis == null ? 'Pilih siswa dulu' : null,
      _cMapel: mapelDipilih == null ? 'Pilih mata pelajaran' : null,
      _cKelas: kelas == null ? 'Pilih kelas' : null,
      _cNilai: nilai.text.trim().isEmpty
          ? 'Nilai wajib diisi'
          : (v == null
              ? 'Nilai harus berupa angka'
              : (v < 0 || v > 100 ? 'Nilai harus antara 0–100' : null)),
    });
    if (!salah.cocok) {
      toast(context, salah.pesan);
      return;
    }
    setState(() => busy = true);
    try {
      await FirebaseService.i.addGrade(Grade(
        id: '',
        nis: nis!,
        kelas: kelas!,
        mapel: mapelDipilih!,
        jenis: jenis,
        nilai: v!,
        tanggal: tanggal,
        guruUid: Session.uid ?? '',
        guruName: Session.name,
      ));
      if (!mounted) return;
      Navigator.pop(context);
      toast(context, 'Nilai tersimpan');
    } catch (e) {
      if (mounted) toast(context, pesanGalat(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}
