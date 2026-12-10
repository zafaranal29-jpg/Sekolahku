import 'role.dart';

/// Data ringkas siswa (koleksi `students/{nis}`).
class Student {
  final String nis;
  final String name;
  final String kelas;
  final String? uid; // akun Auth siswa (kalau sudah dibuat)
  final String tahunAjaran;

  const Student({
    required this.nis,
    required this.name,
    required this.kelas,
    this.uid,
    this.tahunAjaran = '2025/2026',
  });

  static Student fromDoc(String nis, Map<String, dynamic> d) => Student(
        nis: nis,
        name: (d['name'] as String?) ?? 'Siswa',
        kelas: (d['kelas'] as String?) ?? '-',
        uid: d['uid'] as String?,
        tahunAjaran: (d['tahunAjaran'] as String?) ?? '2025/2026',
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'kelas': kelas,
        if (uid != null) 'uid': uid,
        'tahunAjaran': tahunAjaran,
      };
}

/// Nilai (PRD F9): angka + jenis penilaian, tanpa lampiran file.
class Grade {
  final String id;
  final String nis;
  final String kelas;
  final String mapel;
  final String jenis; // Tugas | Ulangan Harian | UTS | UAS | Praktik | Sikap
  final double nilai;
  final DateTime tanggal;
  final String guruUid;
  final String guruName;
  final String tahunAjaran;

  const Grade({
    required this.id,
    required this.nis,
    required this.kelas,
    required this.mapel,
    required this.jenis,
    required this.nilai,
    required this.tanggal,
    required this.guruUid,
    required this.guruName,
    this.tahunAjaran = '2025/2026',
  });

  static Grade fromDoc(String id, Map<String, dynamic> d) => Grade(
        id: id,
        nis: (d['nis'] as String?) ?? '',
        kelas: (d['kelas'] as String?) ?? '',
        mapel: (d['mapel'] as String?) ?? '',
        jenis: (d['jenis'] as String?) ?? 'Tugas',
        nilai: (d['nilai'] as num?)?.toDouble() ?? 0,
        tanggal: parseTs(d['tanggal']) ?? DateTime.now(),
        guruUid: (d['guruUid'] as String?) ?? '',
        guruName: (d['guruName'] as String?) ?? '',
        tahunAjaran: (d['tahunAjaran'] as String?) ?? '2025/2026',
      );

  Map<String, dynamic> toMap() => {
        'nis': nis,
        'kelas': kelas,
        'mapel': mapel,
        'jenis': jenis,
        'nilai': nilai,
        'tanggal': tanggal.toIso8601String(),
        'guruUid': guruUid,
        'guruName': guruName,
        'tahunAjaran': tahunAjaran,
      };
}

/// Absen per pertemuan (PRD F10).
class Attendance {
  final String id;
  final String nis;
  final String kelas;
  final String mapel;
  final DateTime tanggal;
  final String status; // Hadir | Sakit | Izin | Alpa
  final int pertemuan;
  final String guruUid;
  final String guruName;

  const Attendance({
    required this.id,
    required this.nis,
    required this.kelas,
    required this.mapel,
    required this.tanggal,
    required this.status,
    required this.pertemuan,
    required this.guruUid,
    required this.guruName,
  });

  static Attendance fromDoc(String id, Map<String, dynamic> d) => Attendance(
        id: id,
        nis: (d['nis'] as String?) ?? '',
        kelas: (d['kelas'] as String?) ?? '',
        mapel: (d['mapel'] as String?) ?? '',
        tanggal: parseTs(d['tanggal']) ?? DateTime.now(),
        status: (d['status'] as String?) ?? 'Hadir',
        pertemuan: (d['pertemuan'] as num?)?.toInt() ?? 1,
        guruUid: (d['guruUid'] as String?) ?? '',
        guruName: (d['guruName'] as String?) ?? '',
      );

  Map<String, dynamic> toMap() => {
        'nis': nis,
        'kelas': kelas,
        'mapel': mapel,
        'tanggal': tanggal.toIso8601String(),
        'status': status,
        'pertemuan': pertemuan,
        'guruUid': guruUid,
        'guruName': guruName,
      };
}

/// Catatan guru (PRD F11). Visibilitas: internal (guru + wali kelas) atau
/// terlihat (siswa + wali murid).
class TeacherNote {
  final String id;
  final String nis;
  final String kelas;
  final String text;
  final String visibility; // 'internal' | 'terlihat'
  final String guruUid;
  final String guruName;
  final DateTime createdAt;

  const TeacherNote({
    required this.id,
    required this.nis,
    required this.kelas,
    required this.text,
    required this.visibility,
    required this.guruUid,
    required this.guruName,
    required this.createdAt,
  });

  bool get terlihat => visibility == 'terlihat';

  static TeacherNote fromDoc(String id, Map<String, dynamic> d) => TeacherNote(
        id: id,
        nis: (d['nis'] as String?) ?? '',
        kelas: (d['kelas'] as String?) ?? '',
        text: (d['text'] as String?) ?? '',
        visibility: (d['visibility'] as String?) ?? 'internal',
        guruUid: (d['guruUid'] as String?) ?? '',
        guruName: (d['guruName'] as String?) ?? '',
        createdAt: parseTs(d['createdAt']) ?? DateTime.now(),
      );

  Map<String, dynamic> toMap() => {
        'nis': nis,
        'kelas': kelas,
        'text': text,
        'visibility': visibility,
        'guruUid': guruUid,
        'guruName': guruName,
        'createdAt': createdAt.toIso8601String(),
      };
}

/// Kelas + wali kelas per tahun ajaran (koleksi `classes/{namaKelas}`).
class SchoolClass {
  final String nama;
  final String waliKelasUid;
  final String waliKelasName;
  final String tahunAjaran;

  const SchoolClass({
    required this.nama,
    required this.waliKelasUid,
    required this.waliKelasName,
    this.tahunAjaran = '2025/2026',
  });

  static SchoolClass fromDoc(String nama, Map<String, dynamic> d) =>
      SchoolClass(
        nama: nama,
        waliKelasUid: (d['waliKelasUid'] as String?) ?? '',
        waliKelasName: (d['waliKelasName'] as String?) ?? '',
        tahunAjaran: (d['tahunAjaran'] as String?) ?? '2025/2026',
      );

  Map<String, dynamic> toMap() => {
        'nama': nama,
        'waliKelasUid': waliKelasUid,
        'waliKelasName': waliKelasName,
        'tahunAjaran': tahunAjaran,
      };
}

/// Tautan wali murid ↔ siswa (koleksi `parent_links/{nis}`).
class ParentLink {
  /// ID dokumen `parent_links`. Format baru: `<nis>__<parentUid>` supaya satu
  /// siswa bisa tertaut ke lebih dari satu akun wali (ayah & ibu). Dokumen
  /// lama memakai `<nis>` saja — masih dibaca lewat fallback di [fromDoc].
  final String docId;
  final String nis;
  final String studentName;
  final String kelas;
  final String parentUid;
  final String parentName;
  final String
      waliKelasUid; // guru wali kelas saat pengajuan (untuk query rules)
  final String status; // Menunggu | Disetujui | Ditolak
  final String? reason;
  final DateTime? createdAt;

  const ParentLink({
    this.docId = '',
    required this.nis,
    required this.studentName,
    required this.kelas,
    required this.parentUid,
    required this.parentName,
    this.waliKelasUid = '',
    required this.status,
    this.reason,
    this.createdAt,
  });

  bool get approved => status == 'Disetujui';

  static ParentLink fromDoc(String docId, Map<String, dynamic> d) => ParentLink(
        docId: docId,
        nis: (d['studentId'] as String?) ??
            (docId.contains('__') ? docId.split('__').first : docId),
        studentName: (d['studentName'] as String?) ?? '',
        kelas: (d['kelas'] as String?) ?? '',
        parentUid: (d['parentUid'] as String?) ?? '',
        parentName: (d['parentName'] as String?) ?? '',
        waliKelasUid: (d['waliKelasUid'] as String?) ?? '',
        status: (d['status'] as String?) ?? 'Menunggu',
        reason: d['reason'] as String?,
        createdAt: parseTs(d['createdAt']),
      );

  Map<String, dynamic> toMap() => {
        'studentId': nis,
        'studentName': studentName,
        'kelas': kelas,
        'parentUid': parentUid,
        'parentName': parentName,
        'waliKelasUid': waliKelasUid,
        'status': status,
        if (reason != null) 'reason': reason,
        if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
      };
}

/// Log persetujuan (PRD §10 audit).
class ApprovalLog {
  final String id;
  final String type; // akun | tautan | ketua | mading | booking
  final String targetId;
  final String targetName;
  final String actorUid;
  final String actorName;
  final String decision; // Disetujui | Ditolak
  final String? reason;
  final DateTime at;

  const ApprovalLog({
    required this.id,
    required this.type,
    required this.targetId,
    required this.targetName,
    required this.actorUid,
    required this.actorName,
    required this.decision,
    this.reason,
    required this.at,
  });

  static ApprovalLog fromDoc(String id, Map<String, dynamic> d) => ApprovalLog(
        id: id,
        type: (d['type'] as String?) ?? '',
        targetId: (d['targetId'] as String?) ?? '',
        targetName: (d['targetName'] as String?) ?? '',
        actorUid: (d['actorUid'] as String?) ?? '',
        actorName: (d['actorName'] as String?) ?? '',
        decision: (d['decision'] as String?) ?? '',
        reason: d['reason'] as String?,
        at: parseTs(d['at']) ?? DateTime.now(),
      );

  Map<String, dynamic> toMap() => {
        'type': type,
        'targetId': targetId,
        'targetName': targetName,
        'actorUid': actorUid,
        'actorName': actorName,
        'decision': decision,
        if (reason != null) 'reason': reason,
        'at': at.toIso8601String(),
      };
}

/// Huruf awal status absensi untuk kotak tabel guru (Hadir -> H).
String hurufAbsen(String status) {
  final t = status.trim();
  return t.isEmpty ? '' : t.substring(0, 1).toUpperCase();
}

/// Status absensi terakhir per sel (NIS + pertemuan) untuk satu mata pelajaran.
/// Kalau satu pertemuan punya lebih dari satu catatan (tanggal berbeda),
/// yang paling baru dipakai supaya tabel guru menampilkan satu nilai saja.
Map<String, Attendance> petaAbsen(List<Attendance> list, String mapel) {
  final hasil = <String, Attendance>{};
  for (final a in list) {
    if (a.mapel != mapel) continue;
    final kunci = '${a.nis}|${a.pertemuan}';
    final lama = hasil[kunci];
    if (lama == null || a.tanggal.isAfter(lama.tanggal)) hasil[kunci] = a;
  }
  return hasil;
}

/// Satu catatan terbaru per (mata pelajaran, pertemuan). Catatan ganda untuk
/// pertemuan yang sama dibuang supaya persentase tidak lebih dari 100%.
List<Attendance> absenTerbaru(List<Attendance> list) {
  final peta = <String, Attendance>{};
  for (final a in list) {
    final kunci = '${a.mapel}|${a.pertemuan}';
    final lama = peta[kunci];
    if (lama == null || a.tanggal.isAfter(lama.tanggal)) peta[kunci] = a;
  }
  return peta.values.toList();
}

/// Rekap satu mata pelajaran untuk tabel rekap siswa.
class RekapMapel {
  final String mapel;
  final String kelas;
  final int total;
  final int hadir;

  /// Jumlah tiap status ('Hadir', 'Sakit', 'Izin', 'Alpa').
  final Map<String, int> hitung;

  const RekapMapel({
    required this.mapel,
    required this.kelas,
    required this.total,
    required this.hadir,
    required this.hitung,
  });

  int get persen => total == 0 ? 0 : (hadir * 100 / total).round();
}

/// Kelompokkan absensi per (mata pelajaran, kelas): persentase kehadiran +
/// jumlah tiap status. Satu pertemuan hanya dihitung sekali (catatan terbaru
/// menang), biar persennya tidak bisa lebih dari 100%.
/// Satu mata pelajaran bisa muncul lebih dari sekali kalau kelasnya beda.
List<RekapMapel> rekapPerMapel(List<Attendance> list) {
  final peta = <String, List<Attendance>>{};
  for (final a in absenTerbaru(list)) {
    peta.putIfAbsent('${a.mapel}|${a.kelas}', () => <Attendance>[]).add(a);
  }
  final hasil = <RekapMapel>[];
  peta.forEach((_, isi) {
    final hitung = <String, int>{};
    for (final a in isi) {
      hitung[a.status] = (hitung[a.status] ?? 0) + 1;
    }
    hasil.add(RekapMapel(
      mapel: isi.first.mapel,
      kelas: isi.first.kelas,
      total: isi.length,
      hadir: isi.where((a) => a.status == 'Hadir').length,
      hitung: hitung,
    ));
  });
  hasil.sort((a, b) {
    final m = a.mapel.compareTo(b.mapel);
    return m != 0 ? m : a.kelas.compareTo(b.kelas);
  });
  return hasil;
}

/// Nilai terakhir per sel (NIS + komponen) untuk satu kelas & mata pelajaran,
/// dipakai tabel input guru.
Map<String, Grade> petaNilai(List<Grade> list, String mapel, String kelas) {
  final hasil = <String, Grade>{};
  for (final g in list) {
    if (g.mapel != mapel || g.kelas != kelas) continue;
    final kunci = '${g.nis}|${g.jenis}';
    final lama = hasil[kunci];
    if (lama == null || g.tanggal.isAfter(lama.tanggal)) hasil[kunci] = g;
  }
  return hasil;
}

/// Satu nilai terbaru per (mata pelajaran, kelas, komponen). Nilai ganda untuk
/// komponen yang sama dibuang supaya tidak dihitung dua kali.
List<Grade> nilaiTerbaru(List<Grade> list) {
  final peta = <String, Grade>{};
  for (final g in list) {
    final kunci = '${g.mapel}|${g.kelas}|${g.jenis}';
    final lama = peta[kunci];
    if (lama == null || g.tanggal.isAfter(lama.tanggal)) peta[kunci] = g;
  }
  return peta.values.toList();
}

/// Rekap nilai satu (mata pelajaran, kelas) untuk satu siswa.
/// Komponen yang belum diisi guru dihitung 0, dan rata-rata selalu dibagi
/// jumlah komponen (bukan jumlah yang terisi).
class RekapNilai {
  final String mapel;
  final String kelas;

  /// Nilai tiap komponen; yang belum diisi bernilai 0.
  final Map<String, double> nilai;

  /// Komponen yang sudah diisi guru (walau nilainya 0).
  final Set<String> terisi;

  const RekapNilai({
    required this.mapel,
    required this.kelas,
    required this.nilai,
    required this.terisi,
  });

  double get rata =>
      nilai.values.fold(0.0, (a, b) => a + b) / komponenNilaiList.length;

  double nilaiKomponen(String komponen) => nilai[komponen] ?? 0;
}

/// Rekap nilai per (mata pelajaran, kelas) dari daftar nilai satu siswa.
List<RekapNilai> rekapNilai(List<Grade> list) {
  final peta = <String, Map<String, Grade>>{};
  for (final g in nilaiTerbaru(list)) {
    peta.putIfAbsent('${g.mapel}|${g.kelas}', () => <String, Grade>{})[g.jenis] = g;
  }
  final hasil = <RekapNilai>[];
  peta.forEach((_, isi) {
    final contoh = isi.values.first;
    hasil.add(RekapNilai(
      mapel: contoh.mapel,
      kelas: contoh.kelas,
      nilai: {
        for (final k in komponenNilaiList) k: isi[k]?.nilai ?? 0,
      },
      terisi: {for (final k in komponenNilaiList) if (isi[k] != null) k},
    ));
  });
  hasil.sort((a, b) {
    final m = a.mapel.compareTo(b.mapel);
    return m != 0 ? m : a.kelas.compareTo(b.kelas);
  });
  return hasil;
}

/// Baca nilai yang diketik guru: boleh koma atau titik, 0 sampai 100, tanpa
/// minus. null berarti tidak sah.
double? parseNilai(String teks) {
  final t = teks.trim().replaceAll(',', '.');
  if (t.isEmpty) return null;
  final v = double.tryParse(t);
  if (v == null || v.isNaN || v < 0 || v > 100) return null;
  return v;
}

/// Tampilkan nilai: 90.0 -> '90', 87.5 -> '87.5'.
String angkaNilai(double v) {
  final t = v.toStringAsFixed(1);
  return t.endsWith('.0') ? t.substring(0, t.length - 2) : t;
}
