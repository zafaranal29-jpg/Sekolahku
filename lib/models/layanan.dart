import 'role.dart';

/// Pengaduan fasilitas (PRD F3). Status: Diterima → Diproses → Selesai /
/// Ditolak (dengan alasan). Setiap perubahan status memicu notifikasi.
class Complaint {
  final String id;
  final String loc;
  final String desc;
  final String? imageUrl;
  final String by;
  final String ownerUid;
  final String kelas;
  final String status;
  final String? note; // catatan tindak lanjut admin
  final String? rejectReason;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const Complaint({
    required this.id,
    required this.loc,
    required this.desc,
    this.imageUrl,
    required this.by,
    required this.ownerUid,
    this.kelas = '',
    this.status = 'Diterima',
    this.note,
    this.rejectReason,
    required this.createdAt,
    this.updatedAt,
  });

  static Complaint fromDoc(String id, Map<String, dynamic> d) => Complaint(
        id: id,
        loc: (d['loc'] as String?) ?? '',
        desc: (d['desc'] as String?) ?? '',
        imageUrl: d['imageUrl'] as String?,
        by: (d['by'] as String?) ?? '',
        ownerUid: (d['ownerUid'] as String?) ?? '',
        kelas: (d['kelas'] as String?) ?? '',
        status: (d['status'] as String?) ?? 'Diterima',
        note: d['note'] as String?,
        rejectReason: d['rejectReason'] as String?,
        createdAt: parseTs(d['createdAt']) ?? DateTime.now(),
        updatedAt: parseTs(d['updatedAt']),
      );

  Map<String, dynamic> toMap() => {
        'loc': loc,
        'desc': desc,
        if (imageUrl != null) 'imageUrl': imageUrl,
        'by': by,
        'ownerUid': ownerUid,
        'kelas': kelas,
        'status': status,
        if (note != null) 'note': note,
        if (rejectReason != null) 'rejectReason': rejectReason,
        'createdAt': createdAt.toIso8601String(),
        if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
      };
}

/// Lapor & aspirasi (PRD F4). Opsi anonim: identitas tidak ditampilkan ke
/// penanggap, tapi tetap tersimpan untuk audit.
class Aspiration {
  final String id;
  final String body;
  final bool anon;
  final String by;
  final String ownerUid;
  final String kelas;
  final String waliKelasUid; // wali kelas penanggap (untuk query rules)
  final String status; // 'Terkirim' | 'Ditanggapi' | 'Selesai'
  final String? reply;
  final String? repliedBy;
  final DateTime createdAt;

  const Aspiration({
    required this.id,
    required this.body,
    this.anon = false,
    required this.by,
    required this.ownerUid,
    this.kelas = '',
    this.waliKelasUid = '',
    this.status = 'Terkirim',
    this.reply,
    this.repliedBy,
    required this.createdAt,
  });

  String get displayBy => anon ? 'Anonim' : by;

  static Aspiration fromDoc(String id, Map<String, dynamic> d) => Aspiration(
        id: id,
        body: (d['body'] as String?) ?? '',
        anon: d['anon'] == true,
        by: (d['by'] as String?) ?? '',
        ownerUid: (d['ownerUid'] as String?) ?? '',
        kelas: (d['kelas'] as String?) ?? '',
        waliKelasUid: (d['waliKelasUid'] as String?) ?? '',
        status: (d['status'] as String?) ?? 'Terkirim',
        reply: d['reply'] as String?,
        repliedBy: d['repliedBy'] as String?,
        createdAt: parseTs(d['createdAt']) ?? DateTime.now(),
      );

  Map<String, dynamic> toMap() => {
        'body': body,
        'anon': anon,
        'by': by,
        'ownerUid': ownerUid,
        'kelas': kelas,
        'waliKelasUid': waliKelasUid,
        'status': status,
        if (reply != null) 'reply': reply,
        if (repliedBy != null) 'repliedBy': repliedBy,
        'createdAt': createdAt.toIso8601String(),
      };
}

/// Barang hilang/ditemukan (PRD F5).
class LfItem {
  final String id;
  final String name;
  final String desc;
  final String kind; // 'Hilang' | 'Ditemukan'
  final String where;
  final DateTime when;
  final String? imageUrl;
  final String by;
  final String ownerUid;
  final String status; // 'Aktif' | 'Diklaim' | 'Selesai'
  final DateTime createdAt;

  const LfItem({
    required this.id,
    required this.name,
    this.desc = '',
    required this.kind,
    this.where = '',
    required this.when,
    this.imageUrl,
    required this.by,
    required this.ownerUid,
    this.status = 'Aktif',
    required this.createdAt,
  });

  static LfItem fromDoc(String id, Map<String, dynamic> d) => LfItem(
        id: id,
        name: (d['name'] as String?) ?? '',
        desc: (d['desc'] as String?) ?? '',
        kind: (d['kind'] as String?) ?? 'Hilang',
        where: (d['where'] as String?) ?? '',
        when: parseTs(d['when']) ?? DateTime.now(),
        imageUrl: d['imageUrl'] as String?,
        by: (d['by'] as String?) ?? '',
        ownerUid: (d['ownerUid'] as String?) ?? '',
        status: (d['status'] as String?) ?? 'Aktif',
        createdAt: parseTs(d['createdAt']) ?? DateTime.now(),
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'desc': desc,
        'kind': kind,
        'where': where,
        'when': when.toIso8601String(),
        if (imageUrl != null) 'imageUrl': imageUrl,
        'by': by,
        'ownerUid': ownerUid,
        'status': status,
        'createdAt': createdAt.toIso8601String(),
      };
}

/// Klaim barang (PRD F5). Dikonfirmasi admin atau pemosting.
class LfClaim {
  final String id;
  final String itemId;
  final String itemName;
  final String by;
  final String ownerUid;
  final String desc;
  final String status; // 'Menunggu' | 'Disetujui' | 'Ditolak'
  final DateTime createdAt;

  const LfClaim({
    required this.id,
    required this.itemId,
    required this.itemName,
    required this.by,
    required this.ownerUid,
    this.desc = '',
    this.status = 'Menunggu',
    required this.createdAt,
  });

  static LfClaim fromDoc(String id, Map<String, dynamic> d) => LfClaim(
        id: id,
        itemId: (d['itemId'] as String?) ?? '',
        itemName: (d['itemName'] as String?) ?? '',
        by: (d['by'] as String?) ?? '',
        ownerUid: (d['ownerUid'] as String?) ?? '',
        desc: (d['desc'] as String?) ?? '',
        status: (d['status'] as String?) ?? 'Menunggu',
        createdAt: parseTs(d['createdAt']) ?? DateTime.now(),
      );

  Map<String, dynamic> toMap() => {
        'itemId': itemId,
        'itemName': itemName,
        'by': by,
        'ownerUid': ownerUid,
        'desc': desc,
        'status': status,
        'createdAt': createdAt.toIso8601String(),
      };
}

/// Fasilitas yang bisa dibooking (PRD F6).
class Facility {
  final String id;
  final String name;
  final String emoji;
  final String location;
  final bool active;

  const Facility({
    required this.id,
    required this.name,
    this.emoji = '🏟️',
    this.location = '',
    this.active = true,
  });

  static Facility fromDoc(String id, Map<String, dynamic> d) => Facility(
        id: id,
        name: (d['name'] as String?) ?? '',
        emoji: (d['emoji'] as String?) ?? '🏟️',
        location: (d['location'] as String?) ?? '',
        active: d['active'] != false,
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'emoji': emoji,
        'location': location,
        'active': active,
      };
}

/// Booking fasilitas (PRD F6). Sistem cek bentrok sebelum disetujui admin.
class BookingReq {
  final String id;
  final String facilityId;
  final String facilityName;
  final DateTime date;
  final String start; // '08:00'
  final String end; // '10:00'
  final String purpose;
  final String by;
  final String ownerUid;
  final String status; // 'Menunggu' | 'Disetujui' | 'Ditolak' | 'Dibatalkan'
  final String? reason;
  final DateTime createdAt;
  final String? agendaId;

  const BookingReq({
    required this.id,
    required this.facilityId,
    required this.facilityName,
    required this.date,
    required this.start,
    required this.end,
    required this.purpose,
    required this.by,
    required this.ownerUid,
    this.status = 'Menunggu',
    this.reason,
    required this.createdAt,
    this.agendaId,
  });

  bool get disetujui => status == 'Disetujui';

  /// Overlap jam pada tanggal yang sama.
  bool bentrokDengan(BookingReq o) {
    if (id == o.id) return false;
    if (facilityId != o.facilityId) return false;
    if (date.year != o.date.year ||
        date.month != o.date.month ||
        date.day != o.date.day) {
      return false;
    }
    return start.compareTo(o.end) < 0 && o.start.compareTo(end) < 0;
  }

  static BookingReq fromDoc(String id, Map<String, dynamic> d) => BookingReq(
        id: id,
        facilityId: (d['facilityId'] as String?) ?? '',
        facilityName: (d['facilityName'] as String?) ?? '',
        date: parseTs(d['date']) ?? DateTime.now(),
        start: (d['start'] as String?) ?? '08:00',
        end: (d['end'] as String?) ?? '09:00',
        purpose: (d['purpose'] as String?) ?? '',
        by: (d['by'] as String?) ?? '',
        ownerUid: (d['ownerUid'] as String?) ?? '',
        status: (d['status'] as String?) ?? 'Menunggu',
        reason: d['reason'] as String?,
        createdAt: parseTs(d['createdAt']) ?? DateTime.now(),
        agendaId: d['agendaId'] as String?,
      );

  Map<String, dynamic> toMap() => {
        'facilityId': facilityId,
        'facilityName': facilityName,
        'date': date.toIso8601String(),
        'start': start,
        'end': end,
        'purpose': purpose,
        'by': by,
        'ownerUid': ownerUid,
        'status': status,
        if (reason != null) 'reason': reason,
        'createdAt': createdAt.toIso8601String(),
        if (agendaId != null) 'agendaId': agendaId,
      };
}
