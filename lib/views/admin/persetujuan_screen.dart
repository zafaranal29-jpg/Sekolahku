import 'package:flutter/material.dart';

import 'package:sekolahku/core/theme.dart';
import 'package:sekolahku/models/academic.dart';
import 'package:sekolahku/models/content.dart';
import 'package:sekolahku/models/layanan.dart';
import 'package:sekolahku/models/session.dart';
import 'package:sekolahku/models/user.dart';
import 'package:sekolahku/services/firebase_service.dart';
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
      ];

  @override
  Widget build(BuildContext c) => AppPage('Persetujuan', [
        Chips(_tabs, tab, (i) => setState(() => tab = i)),
        const SizedBox(height: 6),
        if (tab == 0) _akun(c),
        if (tab == 1) _tautan(c),
        if (tab == 2 && Session.isAdmin) _mading(c),
        if (tab == 3 && Session.isAdmin) _booking(c),
      ]);

  // ---------------- Akun wali murid ----------------
  Widget _akun(BuildContext c) => StreamBuilder<List<AppUser>>(
        stream: FirebaseService.i.usersStream(),
        builder: (c, snap) {
          if (!snap.hasData) return const LoadingBox();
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
                        const Emoji('👨‍👩‍👧', size: 44),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(u.name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700)),
                                Text(u.email,
                                    style: const TextStyle(
                                        color: kMuted, fontSize: 11)),
                                if (u.phone != null)
                                  Text(u.phone!,
                                      style: const TextStyle(
                                          color: kMuted, fontSize: 11)),
                              ]),
                        ),
                        Pill.status('Menunggu'),
                      ]),
                      const SizedBox(height: 6),
                      Row(children: [
                        TextButton(
                          onPressed: () async {
                            await FirebaseService.i.decideAccount(
                                user: u, approve: true);
                            if (c.mounted) toast(c, 'Akun ${u.name} disetujui');
                          },
                          child: const Text('Setujui'),
                        ),
                        TextButton(
                          onPressed: () => _rejectAccount(c, u),
                          child: const Text('Tolak'),
                        ),
                      ]),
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
              waliKelasUid: (Session.isWaliKelas && !Session.isAdmin)
                  ? Session.uid
                  : null),
        builder: (c, snap) {
          if (!snap.hasData) return const LoadingBox();
          var list = (snap.data ?? [])
              .where((l) => l.status == 'Menunggu')
              .toList();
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
                        const Emoji('🔗', size: 44),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${l.parentName} → ${l.studentName}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700)),
                                Text('Kelas ${l.kelas} · NIS ${l.nis}',
                                    style: const TextStyle(
                                        color: kMuted, fontSize: 11)),
                              ]),
                        ),
                        Pill.status(l.status),
                      ]),
                      const SizedBox(height: 6),
                      Row(children: [
                        TextButton(
                          onPressed: () async {
                            await FirebaseService.i
                                .decideLink(link: l, approve: true);
                            if (c.mounted) toast(c, 'Tautan disetujui');
                          },
                          child: const Text('Setujui'),
                        ),
                        TextButton(
                          onPressed: () async {
                            final reason = await _askReason(c, 'Tolak tautan');
                            if (reason == null) return;
                            await FirebaseService.i.decideLink(
                                link: l, approve: false, reason: reason);
                            if (c.mounted) toast(c, 'Tautan ditolak');
                          },
                          child: const Text('Tolak'),
                        ),
                      ]),
                    ]),
              ),
          ]);
        },
      );

  // ---------------- Mading ----------------
  Widget _mading(BuildContext c) => StreamBuilder<List<Mading>>(
        stream: FirebaseService.i.madingsStream(),
        builder: (c, snap) {
          if (!snap.hasData) return const LoadingBox();
          final list = (snap.data ?? [])
              .where((m) => m.status == 'Menunggu')
              .toList();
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
                        Emoji(m.emoji, size: 42),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(m.title,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700)),
                                Text(
                                    '${m.by} · ${m.targetType} ${m.targetValue}',
                                    style: const TextStyle(
                                        color: kMuted, fontSize: 11)),
                              ]),
                        ),
                      ]),
                      const SizedBox(height: 4),
                      Text(m.body,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12)),
                      Row(children: [
                        TextButton(
                          onPressed: () async {
                            await FirebaseService.i
                                .decideMading(m: m, approve: true);
                            if (c.mounted) toast(c, 'Posting diterbitkan');
                          },
                          child: const Text('Terbitkan'),
                        ),
                        TextButton(
                          onPressed: () async {
                            final reason =
                                await _askReason(c, 'Tolak posting');
                            if (reason == null) return;
                            await FirebaseService.i.decideMading(
                                m: m, approve: false, reason: reason);
                            if (c.mounted) toast(c, 'Posting ditolak');
                          },
                          child: const Text('Tolak'),
                        ),
                      ]),
                    ]),
              ),
          ]);
        },
      );

  // ---------------- Booking ----------------
  Widget _booking(BuildContext c) => StreamBuilder<List<BookingReq>>(
        stream: FirebaseService.i.bookingsStream(),
        builder: (c, snap) {
          if (!snap.hasData) return const LoadingBox();
          final list = (snap.data ?? [])
              .where((b) => b.status == 'Menunggu')
              .toList();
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
                        const Emoji('📆', size: 42),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(b.facilityName,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700)),
                                Text(
                                    '${fmtDate(b.date)} · ${b.start}–${b.end} · ${b.by}',
                                    style: const TextStyle(
                                        color: kMuted, fontSize: 11)),
                              ]),
                        ),
                      ]),
                      if (b.purpose.isNotEmpty)
                        Text(b.purpose,
                            style: const TextStyle(fontSize: 12)),
                      Row(children: [
                        TextButton(
                          onPressed: () async {
                            await FirebaseService.i
                                .decideBooking(b: b, approve: true);
                            if (c.mounted) toast(c, 'Booking disetujui');
                          },
                          child: const Text('Setujui'),
                        ),
                        TextButton(
                          onPressed: () async {
                            final reason =
                                await _askReason(c, 'Tolak booking');
                            if (reason == null) return;
                            await FirebaseService.i.decideBooking(
                                b: b, approve: false, reason: reason);
                            if (c.mounted) toast(c, 'Booking ditolak');
                          },
                          child: const Text('Tolak'),
                        ),
                      ]),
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
}
