import 'role.dart';
import 'session.dart';

/// Notifikasi in-app (PRD F14).
class AppNotif {
  final String id;
  final String title;
  final String sub;
  final String emoji;
  final String type; // mading | nilai | absen | catatan | pengaduan | ...
  final String? toUid;
  final String? toRole;
  final String? toKelas;
  final Set<String> readBy;
  final DateTime createdAt;

  const AppNotif({
    required this.id,
    required this.title,
    required this.sub,
    this.emoji = '🔔',
    this.type = 'umum',
    this.toUid,
    this.toRole,
    this.toKelas,
    this.readBy = const {},
    required this.createdAt,
  });

  bool get broadcast => toUid == null && toRole == null && toKelas == null;

  bool get mine {
    final u = Session.user;
    if (u == null) return false;
    if (toUid != null) return toUid == u.uid;
    // Wali murid tidak punya field kelas — pakai kelas anak yang sedang aktif,
    // supaya notifikasi per kelas (mis. dari guru) ikut sampai ke orang tua.
    final kelasSaya =
        u.role == Role.wali ? Session.activeChildKelas : u.kelas;
    if (toKelas != null && kelasSaya != toKelas) return false;
    if (toRole != null && u.role.name != toRole) return false;
    return true;
  }

  bool get readForMe => readBy.contains(Session.uid);

  static AppNotif fromDoc(String id, Map<String, dynamic> d) => AppNotif(
        id: id,
        title: (d['title'] as String?) ?? '',
        sub: (d['sub'] as String?) ?? '',
        emoji: (d['emoji'] as String?) ?? '🔔',
        type: (d['type'] as String?) ?? 'umum',
        toUid: d['toUid'] as String?,
        toRole: d['toRole'] as String?,
        toKelas: d['toKelas'] as String?,
        readBy: (d['readBy'] as List?)?.map((e) => '$e').toSet() ?? const {},
        createdAt: parseTs(d['createdAt']) ?? DateTime.now(),
      );

  Map<String, dynamic> toMap() => {
        'title': title,
        'sub': sub,
        'emoji': emoji,
        'type': type,
        if (toUid != null) 'toUid': toUid,
        if (toRole != null) 'toRole': toRole,
        if (toKelas != null) 'toKelas': toKelas,
        'readBy': readBy.toList(),
        'createdAt': createdAt.toIso8601String(),
      };
}
