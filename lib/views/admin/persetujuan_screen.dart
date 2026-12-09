import 'package:flutter/material.dart';

import 'package:sekolahku/core/theme.dart';
import 'package:sekolahku/models/academic.dart';
import 'package:sekolahku/models/content.dart';
import 'package:sekolahku/models/layanan.dart';
import 'package:sekolahku/models/session.dart';
import 'package:sekolahku/models/user.dart';
import 'package:sekolahku/services/firebase_service.dart';
import 'package:sekolahku/widgets/skeleton.dart';
import 'package:sekolahku/widgets/widgets.dart';
import 'package:sekolahku/models/role.dart';

/// Pusat persetujuan (PRD F1, F6, F12, F13).
///
/// Admin: akun wali murid, tautan anak, mading, booking.
/// Wali kelas: akun & tautan anak kelasnya, plus mading/booking kelasnya.
class PersetujuanScreen extends StatefulWidget {
  const PersetujuanScreen({super.key});
  @override
  State<PersetujuanScreen> createState() => _PersetujuanScreenState();
}

class _PersetujuanScreenState extends State<PersetujuanScreen> {
  int tab = 0;

  List<String> get _tabs => [
        'Akun',
        'Tautan',
        if (Session.isAdmin) 'Mading',
        if (Session.isAdmin) 'Booking',
        if (Session.isAdmin) 'Reset sandi',
      ];

  @override
  Widget build(BuildContext c) => AppPage('Persetujuan', [
        _hero(),
        Chips(_tabs, tab, (i) => setState(() => tab = i)),
        const SizedBox(height: 6),
        if (tab == 0) _akun(c),
        if (tab == 1) _tautan(c),
        if (tab == 2 && Session.isAdmin) _mading(c),
        if (tab == 3 && Session.isAdmin) _booking(c),
        if (tab == 4 && Session.isAdmin) _reset(c),
      ]);

  /// Header navy gradien — pola kartu hero yang sama dengan layar Layanan.
  Widget _hero() => GCard(
        padding: const EdgeInsets.all(18),
        child: Row(children: [
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .14),
                borderRadius: BorderRadius.circular(14)),
            child: const Icon(Icons.fact_check_rounded,
                color: Colors.white, size: 24),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('PUSAT PERSETUJUAN',
                  style: TextStyle(
                      color: Colors.white70,
                      fontSize: 10.5,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w700)),
              SizedBox(height: 4),
              Text('Tinjau pengajuan masuk',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      height: 1.25,
                      fontWeight: FontWeight.w800)),
              SizedBox(height: 4),
              Text(
                  'Setujui atau tolak akun wali murid, tautan anak, mading, dan booking.',
                  style: TextStyle(
                      color: Colors.white70, fontSize: 11.5, height: 1.4)),
            ]),
          ),
        ]),
      );

  /// Sepasang tombol Setujui / Tolak — memakai tombol standar aplikasi.
  Widget _aksiRow({
    required String approveLabel,
    required IconData approveIcon,
    required VoidCallback onApprove,
    required VoidCallback onReject,
  }) =>
      Row(children: [
        Expanded(child: Btn(approveLabel, onApprove, icon: approveIcon)),
        const SizedBox(width: 10),
        Expanded(
            child: Btn('Tolak', onReject,
                outlined: true, icon: Icons.close_rounded)),
      ]);

  // ---------------- Akun wali murid ----------------
  Widget _akun(BuildContext c) => StreamBuilder<List<AppUser>>(
        stream: FirebaseService.i.usersStream(),
        builder: (c, snap) {
          if (snap.hasError) {
            return GalatMuatan.dari(snap.error);
          }
          if (!snap.hasData) {
            return const TundaGalat(
                child: Shimmer(child: SkeletonList(count: 4)));
          }
          final list = (snap.data ?? [])
              .where((u) => u.role.name == 'wali' && !u.active)
              .toList();
          if (list.isEmpty) {
            return const EmptyState('✅', 'Tidak ada akun menunggu',
                sub: 'Pendaftaran wali murid baru akan tampil di sini.');
          }
          return Column(children: [
            for (final u in list)
              Card2(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        const IconTile(Icons.family_restroom_rounded,
                            size: 46, bg: kBlueBg, fg: Color(0xFF2563EB)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(u.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14)),
                                const SizedBox(height: 2),
                                Text(u.email,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        color: kMuted, fontSize: 11.5)),
                                if (u.phone != null)
                                  Text(u.phone!,
                                      style: const TextStyle(
                                          color: kMuted, fontSize: 11)),
                              ]),
                        ),
                        const SizedBox(width: 8),
                        Pill.status('Menunggu'),
                      ]),
                      const SizedBox(height: 12),
                      _aksiRow(
                        approveLabel: 'Setujui',
                        approveIcon: Icons.check_rounded,
                        onApprove: () async {
                          await FirebaseService.i
                              .decideAccount(user: u, approve: true);
                          if (c.mounted) toast(c, 'Akun ${u.name} disetujui');
                        },
                        onReject: () => _rejectAccount(c, u),
                      ),
                    ]),
              ),
          ]);
        },
      );

  Future<void> _rejectAccount(BuildContext c, AppUser u) async {
    final reason = await _askReason(c, 'Tolak akun');
    if (reason == null) return;
    await FirebaseService.i
        .decideAccount(user: u, approve: false, reason: reason);
    if (c.mounted) toast(c, 'Akun ditolak');
  }

  // ---------------- Tautan anak ----------------
  Widget _tautan(BuildContext c) => StreamBuilder<List<ParentLink>>(
        stream: FirebaseService.i.linksStream(
            waliKelasUid:
                (Session.isWaliKelas && !Session.isAdmin) ? Session.uid : null),
        builder: (c, snap) {
          if (snap.hasError) {
            return GalatMuatan.dari(snap.error);
          }
          if (!snap.hasData) {
            return const TundaGalat(
                child: Shimmer(child: SkeletonList(count: 4)));
          }
          var list =
              (snap.data ?? []).where((l) => l.status == 'Menunggu').toList();
          if (Session.isWaliKelas) {
            list = list.where((l) => l.kelas == Session.waliKelas).toList();
          }
          if (list.isEmpty) {
            return const EmptyState('🔗', 'Tidak ada pengajuan tautan');
          }
          return Column(children: [
            for (final l in list)
              Card2(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        const IconTile(Icons.link_rounded,
                            size: 46, bg: kSoft, fg: kPrimary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${l.parentName} → ${l.studentName}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14)),
                                const SizedBox(height: 2),
                                Text('Kelas ${l.kelas} · NIS ${l.nis}',
                                    style: const TextStyle(
                                        color: kMuted, fontSize: 11.5)),
                              ]),
                        ),
                        const SizedBox(width: 8),
                        Pill.status(l.status),
                      ]),
                      const SizedBox(height: 12),
                      _aksiRow(
                        approveLabel: 'Setujui',
                        approveIcon: Icons.check_rounded,
                        onApprove: () async {
                          await FirebaseService.i
                              .decideLink(link: l, approve: true);
                          if (c.mounted) toast(c, 'Tautan disetujui');
                        },
                        onReject: () async {
                          final reason = await _askReason(c, 'Tolak tautan');
                          if (reason == null) return;
                          await FirebaseService.i.decideLink(
                              link: l, approve: false, reason: reason);
                          if (c.mounted) toast(c, 'Tautan ditolak');
                        },
                      ),
                    ]),
              ),
          ]);
        },
      );

  // ---------------- Mading ----------------
  Widget _mading(BuildContext c) => StreamBuilder<List<Mading>>(
        stream: FirebaseService.i.madingsStream(),
        builder: (c, snap) {
          if (snap.hasError) {
            return GalatMuatan.dari(snap.error);
          }
          if (!snap.hasData) {
            return const TundaGalat(
                child: Shimmer(child: SkeletonList(count: 4)));
          }
          final list =
              (snap.data ?? []).where((m) => m.status == 'Menunggu').toList();
          if (list.isEmpty) {
            return const EmptyState('📣', 'Tidak ada posting menunggu');
          }
          return Column(children: [
            for (final m in list)
              Card2(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        IconTile(
                            iconForEmoji(m.emoji) ?? Icons.campaign_rounded,
                            size: 46,
                            bg: kSoft,
                            fg: kPrimary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(m.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14)),
                                const SizedBox(height: 2),
                                Text(
                                    '${m.by} · ${m.targetType} ${m.targetValue}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        color: kMuted, fontSize: 11.5)),
                              ]),
                        ),
                        const SizedBox(width: 8),
                        Pill.status(m.status),
                      ]),
                      const SizedBox(height: 8),
                      Text(m.body,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12.5, height: 1.45, color: kInk)),
                      const SizedBox(height: 12),
                      _aksiRow(
                        approveLabel: 'Terbitkan',
                        approveIcon: Icons.publish_rounded,
                        onApprove: () async {
                          await FirebaseService.i
                              .decideMading(m: m, approve: true);
                          if (c.mounted) toast(c, 'Posting diterbitkan');
                        },
                        onReject: () async {
                          final reason = await _askReason(c, 'Tolak posting');
                          if (reason == null) return;
                          await FirebaseService.i.decideMading(
                              m: m, approve: false, reason: reason);
                          if (c.mounted) toast(c, 'Posting ditolak');
                        },
                      ),
                    ]),
              ),
          ]);
        },
      );

  // ---------------- Booking ----------------
  Widget _booking(BuildContext c) => StreamBuilder<List<BookingReq>>(
        stream: FirebaseService.i.bookingsStream(),
        builder: (c, snap) {
          if (snap.hasError) {
            return GalatMuatan.dari(snap.error);
          }
          if (!snap.hasData) {
            return const TundaGalat(
                child: Shimmer(child: SkeletonList(count: 4)));
          }
          final list =
              (snap.data ?? []).where((b) => b.status == 'Menunggu').toList();
          if (list.isEmpty) {
            return const EmptyState('📆', 'Tidak ada booking menunggu');
          }
          return Column(children: [
            for (final b in list)
              Card2(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        const IconTile(Icons.event_available_rounded,
                            size: 46, bg: kYellowBg, fg: kAmber),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(b.facilityName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14)),
                                const SizedBox(height: 2),
                                Text(
                                    '${fmtDate(b.date)} · ${b.start}–${b.end} · ${b.by}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        color: kMuted, fontSize: 11.5)),
                              ]),
                        ),
                        const SizedBox(width: 8),
                        Pill.status(b.status),
                      ]),
                      if (b.purpose.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(b.purpose,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 12.5, height: 1.45, color: kInk)),
                      ],
                      const SizedBox(height: 12),
                      _aksiRow(
                        approveLabel: 'Setujui',
                        approveIcon: Icons.check_rounded,
                        onApprove: () async {
                          await FirebaseService.i
                              .decideBooking(b: b, approve: true);
                          if (c.mounted) toast(c, 'Booking disetujui');
                        },
                        onReject: () async {
                          final reason = await _askReason(c, 'Tolak booking');
                          if (reason == null) return;
                          await FirebaseService.i.decideBooking(
                              b: b, approve: false, reason: reason);
                          if (c.mounted) toast(c, 'Booking ditolak');
                        },
                      ),
                    ]),
              ),
          ]);
        },
      );

  Future<String?> _askReason(BuildContext c, String title) async {
    final ctrl = TextEditingController();
    return showDialog<String>(
      context: c,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: TextField(
            controller: ctrl,
            maxLines: 3,
            decoration: const InputDecoration(hintText: 'Alasan (wajib)')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c), child: const Text('Batal')),
          FilledButton(
              onPressed: () {
                if (ctrl.text.trim().isEmpty) return;
                Navigator.pop(c, ctrl.text.trim());
              },
              child: const Text('Kirim')),
        ],
      ),
    );
  }

  // ---------------- Reset kata sandi ----------------
  Widget _reset(BuildContext c) => StreamBuilder<
          List<({String id, String email, DateTime at, String status})>>(
        stream: FirebaseService.i.resetRequestsStream(),
        builder: (c, snap) {
          if (snap.hasError) {
            return GalatMuatan.dari(snap.error);
          }
          if (!snap.hasData) {
            return const TundaGalat(
                child: Shimmer(child: SkeletonList(count: 3)));
          }
          final list = snap.data ?? const [];
          if (list.isEmpty) {
            return const EmptyState(
                '\u{1F511}', 'Belum ada permintaan reset kata sandi');
          }
          return Column(children: [
            for (final r in list)
              Card2(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        const IconTile(Icons.lock_reset_rounded,
                            size: 46, bg: kSoft, fg: kPrimary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(r.email,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13.5)),
                                const SizedBox(height: 2),
                                Text('${_waktu(r.at)} \u00b7 ${r.status}',
                                    style: const TextStyle(
                                        color: kMuted, fontSize: 11.5)),
                              ]),
                        ),
                      ]),
                      if (r.status == 'Menunggu') ...[
                        const SizedBox(height: 12),
                        Row(children: [
                          Expanded(
                            child: Btn('Ganti sandi',
                                () => _gantiSandi(c, r.id, r.email),
                                icon: Icons.password_rounded),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Btn('Tandai selesai', () async {
                              await FirebaseService.i.selesaikanReset(r.id);
                              if (c.mounted) toast(c, 'Ditandai selesai');
                            }, outlined: true, icon: Icons.check_rounded),
                          ),
                        ]),
                      ],
                    ]),
              ),
          ]);
        },
      );

  /// Admin mengganti kata sandi user lewat endpoint server (Admin SDK).
  Future<void> _gantiSandi(BuildContext c, String id, String email) async {
    final a = TextEditingController();
    final b = TextEditingController();
    final sandi = await showDialog<String>(
      context: c,
      builder: (d) => AlertDialog(
        backgroundColor: kSurface,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRCard)),
        title: const Text('Ganti kata sandi',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Akun: $email',
                  style: const TextStyle(color: kMuted, fontSize: 12.5)),
              const SizedBox(height: 12),
              TextField(
                  controller: a,
                  obscureText: true,
                  decoration: const InputDecoration(
                      hintText: 'Kata sandi baru (minimal 6)')),
              const SizedBox(height: 10),
              TextField(
                  controller: b,
                  obscureText: true,
                  decoration:
                      const InputDecoration(hintText: 'Ulangi kata sandi')),
            ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(d),
              child: const Text('Batal', style: TextStyle(color: kMuted))),
          FilledButton(
              onPressed: () {
                if (a.text.trim().length < 6) {
                  toast(d, 'Kata sandi minimal 6 karakter');
                  return;
                }
                if (a.text != b.text) {
                  toast(d, 'Kata sandi dan ulangannya tidak sama');
                  return;
                }
                Navigator.pop(d, a.text.trim());
              },
              child: const Text('Simpan')),
        ],
      ),
    );
    if (sandi == null || !c.mounted) return;
    try {
      await FirebaseService.i.adminGantiSandi(email: email, password: sandi);
      await FirebaseService.i.selesaikanReset(id);
      if (c.mounted) toast(c, 'Kata sandi $email sudah diganti');
    } catch (e) {
      if (c.mounted) {
        toast(c, e.toString().replaceFirst('Exception: ', ''));
      }
    }
  }

  String _waktu(DateTime t) =>
      '${t.day.toString().padLeft(2, '0')}/'
      '${t.month.toString().padLeft(2, '0')} '
      '${t.hour.toString().padLeft(2, '0')}:'
      '${t.minute.toString().padLeft(2, '0')}';
}
