/// Role inti aplikasi (PRD §5).
///
/// - [guru] bisa punya status tambahan **wali kelas** (field `waliKelas`).
/// - [siswa] bisa punya status tambahan **ketua organisasi** (field `jabatan`).
enum Role { siswa, guru, admin, koperasi, wali }

String roleLabel(Role r) => switch (r) {
      Role.siswa => 'Siswa',
      Role.guru => 'Guru',
      Role.admin => 'Admin',
      Role.koperasi => 'Koperasi',
      Role.wali => 'Wali Murid',
    };

String roleEmoji(Role r) => switch (r) {
      Role.siswa => '🧑‍🎓',
      Role.guru => '👩‍🏫',
      Role.admin => '🏫',
      Role.koperasi => '🍱',
      Role.wali => '👨‍👩‍👧',
    };

/// Nama role di Firestore. `ortu` adalah nama lama (sebelum PRD v1) yang
/// tetap dipetakan ke [Role.wali] supaya data lama tidak hilang.
Role? roleFromName(String? s) => switch (s) {
      'siswa' => Role.siswa,
      'guru' => Role.guru,
      'admin' => Role.admin,
      'koperasi' => Role.koperasi,
      'wali' || 'ortu' => Role.wali,
      _ => null,
    };

/// Status tambahan akun guru (PRD F2/F9-F11).
bool isWaliKelasOf(AppUserLike u, String? kelas) =>
    u.role == Role.guru &&
    kelas != null &&
    kelas.isNotEmpty &&
    u.waliKelas == kelas;

/// Kontrak minimal supaya helper di file ini tidak mengimpor model user
/// (menghindari import melingkar).
abstract class AppUserLike {
  Role get role;
  String? get waliKelas;
  String? get nis;
  String? get kelas;
}

// ===================== Konstanta domain =====================

const mapelList = [
  'Matematika',
  'Bahasa Indonesia',
  'Bahasa Inggris',
  'PKN',
  'Biologi',
  'Fisika',
  'Sejarah',
  'Akuntansi',
];

/// Empat komponen nilai yang dipakai rapor: satu nilai per komponen.
/// Data lama berjenis 'Ulangan Harian' sudah dipetakan ke 'Tugas'.
const komponenNilaiList = ['UTS', 'UAS', 'Project', 'Tugas'];

const statusAbsenList = ['Hadir', 'Sakit', 'Izin', 'Alpa'];

const jenisAgendaList = ['Akademik', 'Ujian', 'Event Sekolah'];

const kategoriMadingList = [
  'Pengumuman',
  'Akademik',
  'Kegiatan',
  'Prestasi',
  'Umum'
];

/// Jenis jabatan organisasi (PRD F15).
const organisasiList = [
  'OSIS',
  'Basket',
  'Futsal',
  'Badminton',
  'Tari',
];

const bulan = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

const hariSingkat = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

// ===================== Format tanggal =====================

String fmtDate(DateTime d) =>
    '${d.day} ${bulan[d.month - 1].substring(0, 3)} ${d.year}';

String fmtDateFull(DateTime d) => '${d.day} ${bulan[d.month - 1]} ${d.year}';

String fmtTime(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

String fmtDateTime(DateTime d) => '${fmtDate(d)} · ${fmtTime(d)}';

/// Waktu relatif untuk umpan aktivitas: "Baru saja", "12 menit lalu",
/// "3 jam lalu", "Kemarin · 14:20", "4 hari lalu", lalu tanggal absolut.
///
/// "Kemarin" selalu menyertakan jam — tanpa itu, pengguna tidak bisa
/// membedakan pengumuman pagi dan sore di hari yang sama.
String fmtRelative(DateTime d) {
  final now = DateTime.now();
  final diff = now.difference(d);
  if (diff.inMinutes < 1) return 'Baru saja';
  if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
  if (diff.inHours < 24) return '${diff.inHours} jam lalu';
  final hari = DateTime(now.year, now.month, now.day)
      .difference(DateTime(d.year, d.month, d.day))
      .inDays;
  if (hari == 1) return 'Kemarin · ${fmtTime(d)}';
  if (diff.inDays < 7) return '${diff.inDays} hari lalu';
  return fmtDate(d);
}

DateTime? parseTs(dynamic v) {
  if (v == null) return null;
  if (v is DateTime) return v;
  if (v is String) return DateTime.tryParse(v);
  if (v is int) return DateTime.fromMillisecondsSinceEpoch(v);
  // Firestore Timestamp tanpa import cloud_firestore di lapisan model.
  try {
    final dynamic dyn = v;
    final dynamic t = dyn.toDate();
    if (t is DateTime) return t;
  } catch (_) {
    // Objek tanpa toDate() memang bukan timestamp. Lapisan model sengaja
    // bebas import Flutter, jadi tidak ada logging di sini.
  }
  return null;
}


/// Inisial untuk avatar bulat.
///
/// Nama wali murid di data berawalan gelar sapaan ("Ibu Mega Ramadhani"),
/// sehingga inisial naif menghasilkan "I" — bukan huruf nama orangnya.
const _sapaan = [
  'ibu', 'bapak', 'pak', 'bu', 'bpk', 'sdr', 'sdri', 'hj', 'h', 'drs', 'dr',
  'prof', 'ust', 'ustadz', 'ustadzah',
];

String inisialNama(String nama) {
  final bersih = nama.trim();
  if (bersih.isEmpty) return '?';
  final kata = bersih.split(RegExp(r'\s+'));
  var inti = kata.first;
  if (kata.length > 1 &&
      _sapaan.contains(inti.toLowerCase().replaceAll('.', ''))) {
    inti = kata[1];
  }
  if (inti.isEmpty) return '?';
  return inti.substring(0, 1).toUpperCase();
}
