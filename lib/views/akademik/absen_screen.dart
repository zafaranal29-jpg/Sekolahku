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

/// Absensi (PRD F10).
class AbsenScreen extends StatefulWidget {
  /// true = tampil sebagai isi tab Akademik (tanpa AppPage/Scaffold/FAB).
  final bool embedded;

  const AbsenScreen({super.key, this.embedded = false});
  @override
  State<AbsenScreen> createState() => _AbsenScreenState();
}

class _AbsenScreenState extends State<AbsenScreen> {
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

    final isi = <Widget>[const _TabelAbsen()];
    if (widget.embedded) {
      return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch, children: isi);
    }
    return AppPage('Absensi', isi);
  }
}

/// Tabel absensi guru: baris = siswa, kolom = pertemuan 1-14, satu sel satu
/// dropdown. Sel kosong berarti pertemuan itu belum diabsen.
class _TabelAbsen extends StatefulWidget {
  const _TabelAbsen();
  @override
  State<_TabelAbsen> createState() => _TabelAbsenState();
}

class _TabelAbsenState extends State<_TabelAbsen> {
  static const _jmlPertemuan = 14;
  static const _wNo = 30.0, _wNis = 74.0, _wNama = 126.0, _wSel = 42.0;
  static const _hBaris = 38.0;

  String? _kelas;
  String? _mapel;

  /// Perubahan yang sudah tampil di layar tapi belum tentu selesai disimpan.
  final Map<String, String> _ubah = {};

  List<String> get _opsiMapel =>
      Session.isAdmin ? mapelList : (Session.user?.mapel ?? const <String>[]);

  @override
  Widget build(BuildContext c) {
    return StreamBuilder<List<Student>>(
      stream: FirebaseService.i.studentsStream(),
      builder: (c, ss) {
        if (ss.hasError) return GalatMuatan.dari(ss.error);
        final students = ss.data ?? const <Student>[];
        final kelasList = students.map((s) => s.kelas).toSet().toList()..sort();
        final kelas = _kelas ??
            (Session.isWaliKelas && kelasList.contains(Session.waliKelas)
                ? Session.waliKelas
                : null);
        final mapel = _mapel ??
            (_opsiMapel.length == 1 ? _opsiMapel.first : null);
        final baris = students.where((s) => s.kelas == kelas).toList()
          ..sort((a, b) => a.nis.compareTo(b.nis));
        return StreamBuilder<List<Attendance>>(
          stream: FirebaseService.i.allAttendance(),
          builder: (c, as) {
            if (as.hasError) return GalatMuatan.dari(as.error);
            const judulTabel = 'Pertemuan 1 sampai 14';
            final peta = mapel == null
                ? const <String, Attendance>{}
                : petaAbsen(as.data ?? const <Attendance>[], mapel);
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
                    const EmptyState('🗓️', 'Pilih kelas & mata pelajaran',
                        sub: 'Tabel absensi muncul setelah keduanya dipilih.')
                  else if (baris.isEmpty)
                    const EmptyState('🧑‍🎓', 'Belum ada siswa di kelas ini')
                  else ...[
                    const SectionHead(judulTabel),
                    _tabel(baris, mapel, peta),
                  ],
                ]);
          },
        );
      },
    );
  }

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
          for (final m in _opsiMapel) DropdownMenuItem(value: m, child: Text(m)),
        ],
        onChanged: (v) => setState(() => _mapel = v),
      );

  Widget _tabel(
      List<Student> baris, String mapel, Map<String, Attendance> peta) {
    Widget kolomIdentitas = Column(children: [
      Container(
        height: _hBaris,
        color: kSoft,
        child: Row(children: [
          _judul(_wNo, 'NO'),
          _judul(_wNis, 'NIS'),
          _judul(_wNama, 'NAMA SISWA', rata: TextAlign.start),
        ]),
      ),
      for (var i = 0; i < baris.length; i++)
        Container(
          height: _hBaris,
          color: i.isEven ? Colors.white : kField,
          child: Row(children: [
            _teks(_wNo, '${i + 1}', tengah: true),
            _teks(_wNis, baris[i].nis, tengah: true),
            _teks(_wNama, baris[i].name),
          ]),
        ),
    ]);
    Widget kolomPertemuan = Column(children: [
      Container(
        height: _hBaris,
        color: kSoft,
        child: Row(children: [
          for (var p = 1; p <= _jmlPertemuan; p++) _judul(_wSel, '$p'),
        ]),
      ),
      for (var i = 0; i < baris.length; i++)
        Container(
          height: _hBaris,
          color: i.isEven ? Colors.white : kField,
          child: Row(children: [
            for (var p = 1; p <= _jmlPertemuan; p++)
              _selAbsen(baris[i], mapel, p, peta['${baris[i].nis}|$p']),
          ]),
        ),
    ]);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(kRCard),
            border: Border.all(color: kLine)),
        clipBehavior: Clip.antiAlias,
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          kolomIdentitas,
          Container(width: 1, height: _hBaris * (baris.length + 1), color: kLine),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: kolomPertemuan,
            ),
          ),
        ]),
      ),
      const SizedBox(height: 6),
      const Row(children: [
        Icon(Icons.swipe_left_rounded, size: 13, color: kMuted),
        SizedBox(width: 5),
        Expanded(
          child: Text('Geser tabel ke kiri untuk pertemuan berikutnya',
              style: TextStyle(color: kMuted, fontSize: 10.5)),
        ),
      ]),
    ]);
  }

  Widget _judul(double lebar, String teks, {TextAlign rata = TextAlign.center}) =>
      SizedBox(
        width: lebar,
        height: _hBaris,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(teks,
              textAlign: rata,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: kPrimary)),
        ),
      );

  Widget _teks(double lebar, String teks, {bool tengah = false}) => SizedBox(
        width: lebar,
        height: _hBaris,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Align(
            alignment: tengah ? Alignment.center : Alignment.centerLeft,
            child: Text(teks,
                textAlign: tengah ? TextAlign.center : TextAlign.start,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: tengah ? FontWeight.w600 : FontWeight.w700,
                    color: kInk)),
          ),
        ),
      );

  /// Satu kotak pertemuan: kosong -> hanya panah; terisi -> huruf awal status.
  Widget _selAbsen(Student s, String mapel, int p, Attendance? ada) {
    final kunci = '${s.nis}|$p';
    final status = _ubah[kunci] ?? ada?.status;
    final fg = status == null ? kMuted : _absenStyle(status).$2;
    return SizedBox(
      width: _wSel,
      height: _hBaris,
      child: PopupMenuButton<String>(
        tooltip: 'Pertemuan $p',
        padding: EdgeInsets.zero,
        onSelected: (v) => _simpan(s, mapel, p, v, ada),
        itemBuilder: (c) => [
          for (final st in statusAbsenList)
            PopupMenuItem(
              value: st,
              height: 40,
              child: Row(children: [
                Icon(_absenStyle(st).$3, size: 15, color: _absenStyle(st).$2),
                const SizedBox(width: 8),
                Text(st,
                    style: const TextStyle(
                        fontSize: 12.5, fontWeight: FontWeight.w600)),
              ]),
            ),
        ],
        child: Container(
          margin: const EdgeInsets.all(1.5),
          decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: kLine),
              borderRadius: BorderRadius.circular(6)),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            if (status != null)
              Padding(
                padding: const EdgeInsets.only(right: 1.5),
                child: Text(hurufAbsen(status),
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: fg)),
              ),
            Icon(Icons.arrow_drop_down, size: 14, color: fg),
          ]),
        ),
      ),
    );
  }

  Future<void> _simpan(
      Student s, String mapel, int p, String status, Attendance? ada) async {
    final kunci = '${s.nis}|$p';
    setState(() => _ubah[kunci] = status);
    try {
      await FirebaseService.i.simpanSatuAbsen(
        nis: s.nis,
        kelas: s.kelas,
        mapel: mapel,
        pertemuan: p,
        status: status,
        tanggal: ada?.tanggal ?? DateTime.now(),
        idLama: ada?.id,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _ubah.remove(kunci));
      toast(context, pesanGalat(e));
    }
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
          // Ring & grafik pakai himpunan yang sama dengan tabel rekap
          // (satu catatan terbaru per pertemuan) supaya angkanya konsisten.
          final unik = absenTerbaru(list);
          final total = unik.length;
          final hadir = unik.where((a) => a.status == 'Hadir').length;
          final sakit = unik.where((a) => a.status == 'Sakit').length;
          final izin = unik.where((a) => a.status == 'Izin').length;
          final alpa = unik.where((a) => a.status == 'Alpa').length;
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
                const SectionHead('Rekap per mata pelajaran'),
                _TabelRekap(rekapPerMapel(list)),
              ]);
        },
      );
}

/// Tabel rekap siswa: satu baris per mata pelajaran (mata pelajaran, kelas,
/// persentase presensi, nomor pertemuan yang tidak dihadiri).
class _TabelRekap extends StatelessWidget {
  final List<RekapMapel> rekap;
  const _TabelRekap(this.rekap);

  // Bobot lebar kolom: mapel, kelas, presensi, pertemuan tidak hadir.
  static const _bobot = [30, 10, 15, 26];

  @override
  Widget build(BuildContext c) {
    Expanded sel(int i, Widget isi) =>
        Expanded(flex: _bobot[i], child: isi);

    Widget kepala(String t, {bool tengah = false}) => Text(t,
        textAlign: tengah ? TextAlign.center : TextAlign.start,
        style: const TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w800,
            color: kMuted,
            letterSpacing: .4));

    return Container(
      margin: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: kLine),
          borderRadius: BorderRadius.circular(kRField)),
      child: Column(children: [
        Container(
          color: kSoft,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          child: Row(children: [
            sel(0, kepala('MATA PELAJARAN')),
            sel(1, kepala('KELAS', tengah: true)),
            sel(2, kepala('PRESENSI', tengah: true)),
            sel(3, kepala('TIDAK HADIR PERTEMUAN KE')),
          ]),
        ),
        for (var i = 0; i < rekap.length; i++)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
                color: i.isEven ? Colors.white : kField,
                border: i == 0
                    ? null
                    : const Border(top: BorderSide(color: kLine))),
            child: Row(children: [
              sel(
                  0,
                  Text(rekap[i].mapel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w700))),
              sel(
                  1,
                  Text(rekap[i].kelas,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 11.5, color: kMuted))),
              sel(
                  2,
                  Text('${rekap[i].persen}%',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: rekap[i].persen < 75 ? kRed : kInk))),
              sel(
                  3,
                  Text(
                      rekap[i].tidakHadir.isEmpty
                          ? '—'
                          : rekap[i].tidakHadir.join(', '),
                      style:
                          const TextStyle(fontSize: 11.5, color: kMuted))),
            ]),
          ),
      ]),
    );
  }
}
