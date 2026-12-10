import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:sekolahku/core/galat.dart';
import 'package:sekolahku/core/theme.dart';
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

/// Nilai (PRD F9). Empat komponen tetap: UTS, UAS, Project, Tugas.
///
/// - Siswa & wali murid: hanya melihat nilai milik sendiri/anak.
/// - Guru: tabel input per kelas + rekap per siswa; admin semua kelas.
class NilaiScreen extends StatefulWidget {
  /// true = tampil sebagai isi tab Akademik (tanpa AppPage/Scaffold/FAB).
  final bool embedded;

  const NilaiScreen({super.key, this.embedded = false});
  @override
  State<NilaiScreen> createState() => _NilaiScreenState();
}

class _NilaiScreenState extends State<NilaiScreen> {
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

    return _layout(widget.embedded, 'Nilai', const [_NilaiGuru()]);
  }
}

// =====================================================================
// KARTU REKAP (dipakai siswa, wali, dan guru)
// =====================================================================

/// Satu kartu rekap nilai: rata-rata + bar + empat komponen ke bawah.
/// Komponen yang belum diisi guru tampil 0.
class _NilaiCard extends StatelessWidget {
  final RekapNilai rekap;
  final String? judul;
  final String? sub;
  final IconData ikon;
  const _NilaiCard(
      {required this.rekap,
      this.judul,
      this.sub,
      this.ikon = Icons.menu_book_rounded});

  @override
  Widget build(BuildContext c) {
    final rata = rekap.rata;
    final (bg, fg) = rata >= 85
        ? (kGreenBg, kGreen)
        : rata >= 70
            ? (kSoft, kPrimary)
            : (kYellowBg, kAmber);
    return Card2(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          IconTile(ikon, size: 36, bg: kSoft, fg: kPrimary),
          const SizedBox(width: 10),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(judul ?? rekap.mapel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 13.5)),
              Text(sub ?? '${rekap.kelas} · mata pelajaran',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: kMuted, fontSize: 10.5)),
            ]),
          ),
          const SizedBox(width: 8),
          Pill(rata.toStringAsFixed(1), bg: bg, fg: fg),
        ]),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(kRPill),
          child: LinearProgressIndicator(
            value: (rata / 100).clamp(0.0, 1.0),
            minHeight: 5,
            backgroundColor: kField,
            valueColor: AlwaysStoppedAnimation(fg),
          ),
        ),
        const SizedBox(height: 10),
        for (final k in komponenNilaiList)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(children: [
              Expanded(
                child: Text(k,
                    style: const TextStyle(color: kMuted, fontSize: 11.5)),
              ),
              Text(angkaNilai(rekap.nilaiKomponen(k)),
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                      color: rekap.terisi.contains(k) ? kInk : kMuted)),
            ]),
          ),
      ]),
    );
  }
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
          final rekap = rekapNilai(grades);
          final rata =
              rekap.map((r) => r.rata).reduce((a, b) => a + b) / rekap.length;
          final mapelNames = [for (final r in rekap) r.mapel.split(' ').first];
          final mapelAvg = [for (final r in rekap) r.rata / 100];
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
                      value: rata.toStringAsFixed(1),
                      label: 'Rata-rata',
                      bg: kSoft),
                  statTile(
                      icon: Icons.menu_book_outlined,
                      value: '${rekap.length}',
                      label: 'Mapel',
                      bg: kGreenBg,
                      fg: kGreen),
                  statTile(
                      icon: Icons.fact_check_outlined,
                      value: '${grades.length}',
                      label: 'Nilai terisi',
                      bg: kYellowBg,
                      fg: kAmber),
                ]),
                const SizedBox(height: 8),
                MiniBars('Rata-rata per mapel', mapelAvg, mapelNames,
                    showValue: true),
                const SizedBox(height: 8),
                for (final r in rekap)
                  _NilaiCard(
                      rekap: r,
                      sub: '${r.kelas} · ${r.terisi.length} dari '
                          '${komponenNilaiList.length} komponen terisi'),
              ]);
        },
      );
}

// =====================================================================
// GURU / ADMIN
// =====================================================================

/// Tabel input nilai: baris = siswa, kolom = UTS, UAS, Project, Tugas.
/// Sel diisi angka bebas 0-100 (boleh koma), tanpa dropdown.
class _NilaiGuru extends StatefulWidget {
  const _NilaiGuru();
  @override
  State<_NilaiGuru> createState() => _NilaiGuruState();
}

class _NilaiGuruState extends State<_NilaiGuru> {
  static const _wNo = 24.0, _wNis = 56.0, _wNama = 98.0, _wSel = 42.0;
  static const _hJudul = 32.0, _hBaris = 46.0;

  String? _kelas;
  String? _mapel;

  /// Nilai yang baru diketik, belum tentu sudah balik dari Firestore.
  final _ubah = <String, double>{};

  List<String> get _opsiMapel =>
      Session.isAdmin ? mapelList : (Session.user?.mapel ?? const <String>[]);

  @override
  Widget build(BuildContext c) => StreamBuilder<List<Student>>(
        stream: FirebaseService.i.studentsStream(),
        builder: (c, ss) {
          if (ss.hasError) return GalatMuatan.dari(ss.error);
          final students = ss.data ?? const <Student>[];
          final kelasList = students.map((s) => s.kelas).toSet().toList()..sort();
          final kelas = _kelas ??
              (Session.isWaliKelas && kelasList.contains(Session.waliKelas)
                  ? Session.waliKelas
                  : (kelasList.isEmpty ? null : kelasList.first));
          final mapel =
              _mapel ?? (_opsiMapel.isEmpty ? null : _opsiMapel.first);
          final baris = students.where((s) => s.kelas == kelas).toList()
            ..sort((a, b) => a.nis.compareTo(b.nis));
          return StreamBuilder<List<Grade>>(
            stream: FirebaseService.i.allGrades(),
            builder: (c, gs) {
              if (gs.hasError) {
                return GalatMuatan.dari(gs.error);
              }
              final semua = gs.data ?? const <Grade>[];
              final peta = (kelas == null || mapel == null)
                  ? const <String, Grade>{}
                  : petaNilai(semua, mapel, kelas);
              return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(children: [
                      Expanded(child: _pilihKelas(kelasList, kelas)),
                      const SizedBox(width: 8),
                      Expanded(child: _pilihMapel(mapel)),
                    ]),
                    const SizedBox(height: 10),
                    if (kelas == null || mapel == null)
                      const EmptyState('📊', 'Pilih kelas & mata pelajaran',
                          sub: 'Tabel input muncul setelah keduanya dipilih.')
                    else if (baris.isEmpty)
                      const EmptyState('🧑‍🎓', 'Belum ada siswa di kelas ini')
                    else ...[
                      const SectionHead(
                          'Input nilai: UTS, UAS, Project, Tugas'),
                      _tabel(baris, mapel, kelas, peta),
                      const SectionHead('Rekap per siswa'),
                      for (final s in baris)
                        _NilaiCard(
                          ikon: Icons.person_rounded,
                          judul: s.name,
                          sub: 'NIS ${s.nis} · $mapel · '
                              '${_rekap(s.nis, mapel, kelas, semua).terisi.length}'
                              ' dari ${komponenNilaiList.length} komponen terisi',
                          rekap: _rekap(s.nis, mapel, kelas, semua),
                        ),
                    ],
                  ]);
            },
          );
        },
      );

  Widget _pilihKelas(List<String> opsi, String? nilai) =>
      DropdownButtonFormField<String>(
        key: ValueKey('kelas-$nilai-${opsi.length}'),
        initialValue: nilai,
        isExpanded: true,
        decoration: const InputDecoration(
            labelText: 'Kelas',
            prefixIcon: Icon(Icons.class_rounded, size: 18)),
        items: [
          for (final k in opsi) DropdownMenuItem(value: k, child: Text(k)),
        ],
        onChanged: (v) => setState(() => _kelas = v),
      );

  Widget _pilihMapel(String? nilai) => DropdownButtonFormField<String>(
        key: ValueKey('mapel-$nilai'),
        initialValue: nilai,
        isExpanded: true,
        decoration: const InputDecoration(
            labelText: 'Mata pelajaran',
            prefixIcon: Icon(Icons.menu_book_outlined, size: 18)),
        items: [
          for (final m in _opsiMapel)
            DropdownMenuItem(value: m, child: Text(m)),
        ],
        onChanged: (v) => setState(() => _mapel = v),
      );

  Widget _tabel(
      List<Student> baris, String mapel, String kelas, Map<String, Grade> peta) {
    Widget judul(double lebar, String teks,
            {TextAlign rata = TextAlign.center}) =>
        SizedBox(
            width: lebar,
            child: Text(teks,
                textAlign: rata,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: kMuted,
                    letterSpacing: .3)));

    Widget teks(double lebar, String isi, {bool tengah = false}) => SizedBox(
          width: lebar,
          child: Text(isi,
              textAlign: tengah ? TextAlign.center : TextAlign.start,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
        );

    return Container(
      decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: kLine),
          borderRadius: BorderRadius.circular(kRField)),
      child: Column(children: [
        Container(
          height: _hJudul,
          color: kSoft,
          child: Row(children: [
            judul(_wNo, 'NO'),
            judul(_wNis, 'NIS'),
            judul(_wNama, 'NAMA SISWA', rata: TextAlign.start),
            for (final k in komponenNilaiList) judul(_wSel, k.toUpperCase()),
          ]),
        ),
        for (var i = 0; i < baris.length; i++)
          Container(
            height: _hBaris,
            color: i.isEven ? Colors.white : kField,
            child: Row(children: [
              teks(_wNo, '${i + 1}', tengah: true),
              teks(_wNis, baris[i].nis, tengah: true),
              teks(_wNama, baris[i].name),
              for (final k in komponenNilaiList)
                SizedBox(
                  width: _wSel,
                  child: _SelNilai(
                    // Kunci per sel: tulisan guru tidak hilang saat stream
                    // Firestore mengirim ulang data lama.
                    key: ValueKey('${baris[i].nis}-$mapel-$k'),
                    nilai: _ubah['${baris[i].nis}|$k'] ??
                        peta['${baris[i].nis}|$k']?.nilai,
                    simpan: (v) => _simpan(baris[i], mapel, kelas, k, v,
                        peta['${baris[i].nis}|$k']),
                  ),
                ),
            ]),
          ),
      ]),
    );
  }

  RekapNilai _rekap(String nis, String mapel, String kelas, List<Grade> semua) {
    for (final r in rekapNilai(semua.where((g) => g.nis == nis).toList())) {
      if (r.mapel == mapel && r.kelas == kelas) {
        return RekapNilai(
          mapel: r.mapel,
          kelas: r.kelas,
          nilai: {
            for (final k in komponenNilaiList)
              k: _ubah['$nis|$k'] ?? r.nilaiKomponen(k),
          },
          terisi: {
            for (final k in komponenNilaiList)
              if (r.terisi.contains(k) || _ubah.containsKey('$nis|$k')) k,
          },
        );
      }
    }
    return RekapNilai(
      mapel: mapel,
      kelas: kelas,
      nilai: {for (final k in komponenNilaiList) k: _ubah['$nis|$k'] ?? 0},
      terisi: {
        for (final k in komponenNilaiList)
          if (_ubah.containsKey('$nis|$k')) k,
      },
    );
  }

  Future<bool> _simpan(Student s, String mapel, String kelas, String komponen,
      double nilai, Grade? ada) async {
    setState(() => _ubah['${s.nis}|$komponen'] = nilai);
    try {
      await FirebaseService.i.simpanSatuNilai(
        nis: s.nis,
        kelas: kelas,
        mapel: mapel,
        jenis: komponen,
        nilai: nilai,
        nilaiLama: ada?.nilai,
        idLama: ada?.id,
      );
      return true;
    } catch (e) {
      if (mounted) {
        setState(() => _ubah.remove('${s.nis}|$komponen'));
        toast(context, pesanGalat(e));
      }
      return false;
    }
  }
}

/// Satu sel nilai: angka diketik bebas (0-100, boleh koma). Disimpan otomatis
/// 700 ms setelah ketikan berhenti — event blur di Flutter web tidak andal.
class _SelNilai extends StatefulWidget {
  final double? nilai;
  final Future<bool> Function(double) simpan;
  const _SelNilai({super.key, required this.nilai, required this.simpan});

  @override
  State<_SelNilai> createState() => _SelNilaiState();
}

class _SelNilaiState extends State<_SelNilai> {
  late final TextEditingController _c =
      TextEditingController(text: _teks(widget.nilai));
  final FocusNode _f = FocusNode();
  Timer? _tunda;

  static String _teks(double? v) => v == null ? '' : angkaNilai(v);

  @override
  void initState() {
    super.initState();
    _f.addListener(() {
      if (!_f.hasFocus) _kirim();
    });
  }

  @override
  void didUpdateWidget(covariant _SelNilai lama) {
    super.didUpdateWidget(lama);
    if (widget.nilai != lama.nilai && !_f.hasFocus) _c.text = _teks(widget.nilai);
  }

  @override
  void dispose() {
    _tunda?.cancel();
    _c.dispose();
    _f.dispose();
    super.dispose();
  }

  Future<void> _kirim() async {
    _tunda?.cancel();
    final teks = _c.text.trim();
    if (teks.isEmpty || parseNilai(teks) == widget.nilai) return;
    final v = parseNilai(teks);
    if (v == null) {
      toast(context, 'Nilai harus angka 0–100');
      _c.text = _teks(widget.nilai);
      return;
    }
    final ok = await widget.simpan(v);
    if (!mounted) return;
    if (!ok) _c.text = _teks(widget.nilai);
  }

  @override
  Widget build(BuildContext c) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
        child: TextField(
          controller: _c,
          focusNode: _f,
          textAlign: TextAlign.center,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
            LengthLimitingTextInputFormatter(5),
          ],
          onChanged: (_) {
            _tunda?.cancel();
            _tunda = Timer(const Duration(milliseconds: 700), _kirim);
          },
          onSubmitted: (_) => _kirim(),
          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
          decoration: InputDecoration(
            isDense: true,
            hintText: '0',
            hintStyle: const TextStyle(
                color: kMuted, fontSize: 11, fontWeight: FontWeight.w400),
            filled: true,
            fillColor: Colors.white,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: const BorderSide(color: kLine)),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: const BorderSide(color: kLine)),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: const BorderSide(color: kPrimary, width: 1.2)),
          ),
        ),
      );
}
