import 'package:flutter/foundation.dart';

import 'role.dart';
import 'user.dart';

/// Anak yang sedang dilihat wali murid.
///
/// Dibungkus kelas + [ValueNotifier] supaya layar lain (Nilai, Absen, Catatan,
/// Kalender) ikut berubah begitu wali ganti anak di Beranda — dulu nilainya
/// static biasa, jadi tab yang sudah terbangun (IndexedStack) tetap kosong.
@immutable
class ActiveChild {
  final String? nis;
  final String? name;
  final String? kelas;

  const ActiveChild({this.nis, this.name, this.kelas});

  bool get isEmpty => nis == null || nis!.isEmpty;
  bool get isNotEmpty => !isEmpty;

  @override
  bool operator ==(Object other) =>
      other is ActiveChild &&
      other.nis == nis &&
      other.name == name &&
      other.kelas == kelas;

  @override
  int get hashCode => Object.hash(nis, name, kelas);
}

/// State login saat ini (in-memory). Diisi oleh [AuthService] saat login.
class Session {
  static AppUser? _user;

  /// Dokumen user yang sedang login.
  static AppUser? get user => _user;

  /// Setter selalu memperbarui [me], supaya layar yang sudah hidup (mis. Beranda
  /// di dalam IndexedStack) ikut berubah saat profil diperbarui — dulu foto
  /// profil baru muncul setelah aplikasi dibuka ulang.
  static set user(AppUser? v) {
    _user = v;
    me.value = v;
  }

  /// Notifier untuk widget yang perlu ikut berubah saat profil berubah.
  static final ValueNotifier<AppUser?> me = ValueNotifier<AppUser?>(null);

  /// Anak yang sedang dilihat oleh wali murid (NIS). Satu wali bisa punya
  /// lebih dari satu anak (PRD F13) — beranda menyediakan pemilih anak.
  static String? activeChildNis;
  static String? activeChildName;
  static String? activeChildKelas;

  /// Sumber kebenaran anak aktif untuk UI (lihat [setActiveChild]).
  static final ValueNotifier<ActiveChild> child =
      ValueNotifier(const ActiveChild());

  /// Set anak aktif sekaligus memberi tahu semua layar yang mendengarkan.
  static void setActiveChild({String? nis, String? name, String? kelas}) {
    activeChildNis = nis;
    activeChildName = name;
    activeChildKelas = kelas;
    child.value = ActiveChild(nis: nis, name: name, kelas: kelas);
  }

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
    setActiveChild();
  }
}
