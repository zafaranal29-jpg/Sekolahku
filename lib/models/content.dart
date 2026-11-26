import 'role.dart';
import 'user.dart';

/// Posting mading / pengumuman (PRD F1).
class Mading {
  final String id;
  final String title;
  final String body;
  final String cat;
  final String emoji;
  final String targetType; // 'Semua' | 'Kelas' | 'Role'
  final String targetValue; // '' | nama kelas | nama role
  final String? imageUrl;
  final String? attachmentUrl;
  final String? attachmentName;
  final String status; // 'Draf' | 'Menunggu' | 'Terbit' | 'Ditolak'
  final String? rejectReason;
  final String by;
  final String ownerUid;
  final bool pinned;
  final DateTime createdAt;
  final DateTime? publishedAt;

  const Mading({
    required this.id,
    required this.title,
    required this.body,
    this.cat = 'Pengumuman',
    this.emoji = '📌',
    this.targetType = 'Semua',
    this.targetValue = '',
    this.imageUrl,
    this.attachmentUrl,
    this.attachmentName,
    this.status = 'Menunggu',
    this.rejectReason,
    this.by = '',
    this.ownerUid = '',
    this.pinned = false,
    required this.createdAt,
    this.publishedAt,
  });

  bool get terbit => status == 'Terbit';

  /// Apakah posting ini terlihat oleh pengguna [u] (PRD F1 target).
  bool visibleTo(AppUser u) {
    if (status != 'Terbit') return false;
    return switch (targetType) {
      'Kelas' => u.kelas == targetValue,
      'Role' => roleFromName(targetValue) == u.role,
      _ => true,
    };
  }

  static Mading fromDoc(String id, Map<String, dynamic> d) => Mading(
        id: id,
        title: (d['title'] as String?) ?? '',
        body: (d['body'] as String?) ?? '',
        cat: (d['cat'] as String?) ?? 'Pengumuman',
        emoji: (d['emoji'] as String?) ?? '📌',
        targetType: (d['targetType'] as String?) ?? 'Semua',
        targetValue: (d['targetValue'] as String?) ?? '',
        imageUrl: d['imageUrl'] as String?,
        attachmentUrl: d['attachmentUrl'] as String?,
        attachmentName: d['attachmentName'] as String?,
        status: (d['status'] as String?) ?? 'Menunggu',
        rejectReason: d['rejectReason'] as String?,
        by: (d['by'] as String?) ?? '',
        ownerUid: (d['ownerUid'] as String?) ?? '',
        pinned: d['pinned'] == true,
        createdAt: parseTs(d['createdAt']) ?? DateTime.now(),
        publishedAt: parseTs(d['publishedAt']),
      );

  Map<String, dynamic> toMap() => {
        'title': title,
        'body': body,
        'cat': cat,
        'emoji': emoji,
        'targetType': targetType,
        'targetValue': targetValue,
        if (imageUrl != null) 'imageUrl': imageUrl,
        if (attachmentUrl != null) 'attachmentUrl': attachmentUrl,
        if (attachmentName != null) 'attachmentName': attachmentName,
        'status': status,
        if (rejectReason != null) 'rejectReason': rejectReason,
        'by': by,
        'ownerUid': ownerUid,
        'pinned': pinned,
        'createdAt': createdAt.toIso8601String(),
        if (publishedAt != null) 'publishedAt': publishedAt!.toIso8601String(),
      };
}

/// Agenda kalender (PRD F2). Sumber: admin (event sekolah), wali kelas
/// (agenda akademik kelasnya), atau booking yang disetujui.
class AgendaEvent {
  final String id;
  final String title;
  final String desc;
  final String emoji;
  final DateTime date;
  final String jenis; // 'Akademik' | 'Ujian' | 'Event Sekolah'
  final String? kelas; // null = semua kelas
  final String ownerUid;
  final String ownerName;
  final String source; // 'admin' | 'waliKelas' | 'booking'
  final String? bookingId;

  const AgendaEvent({
    required this.id,
    required this.title,
    required this.desc,
    this.emoji = '📅',
    required this.date,
    this.jenis = 'Akademik',
    this.kelas,
    this.ownerUid = '',
    this.ownerName = '',
    this.source = 'admin',
    this.bookingId,
  });

  static AgendaEvent fromDoc(String id, Map<String, dynamic> d) => AgendaEvent(
        id: id,
        title: (d['title'] as String?) ?? '',
        desc: (d['desc'] as String?) ?? '',
        emoji: (d['emoji'] as String?) ?? '📅',
        date: parseTs(d['date']) ?? DateTime.now(),
        jenis: (d['jenis'] as String?) ?? 'Akademik',
        kelas: d['kelas'] as String?,
        ownerUid: (d['ownerUid'] as String?) ?? '',
        ownerName: (d['ownerName'] as String?) ?? '',
        source: (d['source'] as String?) ?? 'admin',
        bookingId: d['bookingId'] as String?,
      );

  Map<String, dynamic> toMap() => {
        'title': title,
        'desc': desc,
        'emoji': emoji,
        'date': date.toIso8601String(),
        'jenis': jenis,
        if (kelas != null) 'kelas': kelas,
        'ownerUid': ownerUid,
        'ownerName': ownerName,
        'source': source,
        if (bookingId != null) 'bookingId': bookingId,
      };
}
