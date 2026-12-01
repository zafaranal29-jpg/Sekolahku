import 'role.dart';
import 'user.dart';

/// State login saat ini (in-memory). Diisi oleh [AuthService] saat login.
class Session {
  static AppUser? user;

  /// Anak yang sedang dilihat oleh wali murid (NIS). Satu wali bisa punya
  /// lebih dari satu anak (PRD F13) — beranda menyediakan pemilih anak.
  static String? activeChildNis;
  static String? activeChildName;
  static String? activeChildKelas;

  static Role get role => user?.role ?? Role.siswa;
  static String get name => user?.name ?? 'Pengguna';
  static String? get uid => user?.uid;

  // ---- Status tambahan ----
  static bool get isWaliKelas => user?.isWaliKelas ?? false;
  static bool get isKetua => user?.isKetua ?? false;
  static String? get waliKelas => user?.waliKelas;
  static String? get kelas => user?.kelas;
  static String? get nis => user?.nis;

  /// Kelas yang diajar guru ini (diatur admin).
  static List<String> get kelasAjar => user?.kelasAjar ?? const [];

  // ---- Hak akses turunan (PRD §7) ----
  static bool get isAdmin => role == Role.admin;
  static bool get isGuru => role == Role.guru;
  static bool get isSiswa => role == Role.siswa;
  static bool get isWali => role == Role.wali;
  static bool get isKoperasi => role == Role.koperasi;

  /// Boleh membuat posting mading (admin, guru, wali kelas, ketua organisasi).
  static bool get canPost => isAdmin || isGuru || isKetua;

  /// Posting dari selain admin wajib lewat persetujuan.
  static bool get needsApproval => !isAdmin;

  /// Boleh mengajukan booking fasilitas.
  static bool get canBook => isGuru || isKetua;

  /// Boleh menanggapi aspirasi (admin / wali kelas).
  static bool get canReplyAspiration => isAdmin || isWaliKelas;

  /// Boleh menyetujui akun & tautan wali murid.
  static bool get canApproveWali => isAdmin || isWaliKelas;

  static void clear() {
    user = null;
    activeChildNis = null;
    activeChildName = null;
    activeChildKelas = null;
  }
}
