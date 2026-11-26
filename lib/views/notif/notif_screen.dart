import 'package:flutter/material.dart';

import 'package:sekolahku/core/theme.dart';
import 'package:sekolahku/models/notif.dart';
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
  Widget build(BuildContext c) => AppPage('Notifikasi', [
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
      ]);
}
