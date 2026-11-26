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
  'IPA',
  'IPS',
  'PPKn',
  'Pendidikan Agama',
  'Seni Budaya',
  'PJOK',
  'Informatika',
];

const jenisNilaiList = [
  'Tugas',
  'Ulangan Harian',
  'UTS',
  'UAS',
  'Praktik',
  'Sikap',
];

const statusAbsenList = ['Hadir', 'Sakit', 'Izin', 'Alpa'];

const jenisAgendaList = ['Akademik', 'Ujian', 'Event Sekolah'];

const kategoriMadingList = ['Pengumuman', 'Akademik', 'Kegiatan', 'Prestasi', 'Umum'];

/// Jenis jabatan organisasi (PRD F15).
const organisasiList = [
  'OSIS',
  'Basket',
  'Teater',
  'Pramuka',
  'PMR',
  'Paduan Suara',
  'Robotik',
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

String fmtDate(DateTime d) => '${d.day} ${bulan[d.month - 1].substring(0, 3)} ${d.year}';

String fmtDateFull(DateTime d) => '${d.day} ${bulan[d.month - 1]} ${d.year}';

String fmtTime(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

String fmtDateTime(DateTime d) => '${fmtDate(d)} · ${fmtTime(d)}';

String fmtRelative(DateTime d) {
  final diff = DateTime.now().difference(d);
  if (diff.inMinutes < 1) return 'Baru saja';
  if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
  if (diff.inHours < 24) return '${diff.inHours} jam lalu';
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
  } catch (_) {}
  return null;
}
