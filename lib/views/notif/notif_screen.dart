import 'package:flutter/material.dart';

import 'package:sekolahku/core/theme.dart';
import 'package:sekolahku/models/academic.dart';
import 'package:sekolahku/models/notif.dart';
import 'package:sekolahku/models/session.dart';
import 'package:sekolahku/services/firebase_service.dart';
import 'package:sekolahku/widgets/widgets.dart';
import 'package:sekolahku/models/role.dart';

/// Lonceng notifikasi dengan badge jumlah belum dibaca.
class NotifBell extends StatelessWidget {
  const NotifBell({super.key});

  @override
  Widget build(BuildContext c) => StreamBuilder<List<AppNotif>>(
        stream: FirebaseService.i.notifsStream(),
        builder: (c, snap) {
          final mine = (snap.data ?? []).where((n) => n.mine).toList();
          final unread = mine.where((n) => !n.readForMe).length;
          return Stack(alignment: Alignment.center, children: [
            IconButton(
              icon: const Icon(Icons.notifications_none_rounded),
              onPressed: () => go(c, const NotifScreen()),
            ),
            if (unread > 0)
              Positioned(
                right: 6,
                top: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                      color: kRed, borderRadius: BorderRadius.circular(10)),
                  child: Text('$unread',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w700)),
                ),
              ),
          ]);
        },
      );
}

class NotifScreen extends StatelessWidget {
  const NotifScreen({super.key});

  @override
  Widget build(BuildContext c) => AppPage(
        'Notifikasi',
        [
          StreamBuilder<List<AppNotif>>(
          stream: FirebaseService.i.notifsStream(),
          builder: (c, snap) {
            if (!snap.hasData) return const LoadingBox();
            final mine = (snap.data ?? []).where((n) => n.mine).toList();
            if (mine.isEmpty) {
              return const EmptyState('🔔', 'Belum ada notifikasi',
                  sub: 'Pengumuman, nilai baru, dan perubahan status akan muncul di sini.');
            }
            return Column(children: [
              for (final n in mine)
                Card2(
                  color: n.readForMe ? Colors.white : kSoft,
                  onTap: () async {
                    await FirebaseService.i.markNotifRead(n);
                  },
                  child: Row(children: [
                    Emoji(n.emoji, bg: Colors.white, size: 44),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(n.title,
                                style: const TextStyle(fontWeight: FontWeight.w700)),
                            Text(n.sub,
                                style: const TextStyle(color: kMuted, fontSize: 12)),
                            const SizedBox(height: 2),
                            Text(fmtRelative(n.createdAt),
                                style: const TextStyle(color: kMuted, fontSize: 10)),
                          ]),
                    ),
                    if (!n.readForMe)
                      Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                              color: kPrimary, shape: BoxShape.circle)),
                  ]),
                ),
            ]);
          },
        ),
        ],
        fab: (Session.isGuru || Session.isAdmin)
            ? fabAdd(() => _kirimPelajaran(c))
            : null,
      );

  /// Guru mengirim notifikasi pelajaran ke satu kelas (PRD F14 + §7).
  Future<void> _kirimPelajaran(BuildContext c) async {
    final judul = TextEditingController();
    final isi = TextEditingController();
    String? kelas;
    var busy = false;
    await showModalBottomSheet(
      context: c,
      isScrollControlled: true,
      builder: (sheet) => StatefulBuilder(
        builder: (sheet, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
              20, 20, 20, MediaQuery.viewInsetsOf(sheet).bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Notifikasi pelajaran',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                const Text(
                    'Terkirim ke siswa kelas terpilih dan wali muridnya.',
                    style: TextStyle(color: kMuted, fontSize: 12)),
                const SizedBox(height: 10),
                StreamBuilder<List<SchoolClass>>(
                  stream: FirebaseService.i.classesStream(),
                  builder: (c, snap) {
                    final items =
                        (snap.data ?? []).map((e) => e.nama).toList();
                    return DropdownButtonFormField<String>(
                      initialValue: kelas,
                      decoration: const InputDecoration(labelText: 'Kelas'),
                      items: [
                        for (final k in items)
                          DropdownMenuItem(value: k, child: Text(k)),
                      ],
                      onChanged: (v) => setSheet(() => kelas = v),
                    );
                  },
                ),
                const SizedBox(height: 10),
                Field('Judul', controller: judul),
                Field('Pesan', controller: isi, maxLines: 4),
                Btn(busy ? 'Mengirim...' : 'Kirim notifikasi',
                    busy ? null : () async {
                  if (kelas == null ||
                      judul.text.trim().isEmpty ||
                      isi.text.trim().isEmpty) {
                    toast(sheet, 'Lengkapi kelas, judul, dan pesan');
                    return;
                  }
                  setSheet(() => busy = true);
                  try {
                    await FirebaseService.i.notify(
                      title: judul.text.trim(),
                      sub: isi.text.trim(),
                      emoji: '📚',
                      type: 'pelajaran',
                      toKelas: kelas,
                    );
                    if (sheet.mounted) Navigator.pop(sheet);
                    if (c.mounted) {
                      toast(c, 'Notifikasi terkirim ke $kelas');
                    }
                  } catch (e) {
                    if (sheet.mounted) {
                      setSheet(() => busy = false);
                      toast(sheet, 'Gagal: $e');
                    }
                  }
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
