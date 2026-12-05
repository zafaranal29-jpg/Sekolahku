import 'package:flutter/material.dart';

import 'package:sekolahku/core/galat.dart';
import 'package:sekolahku/core/theme.dart';
import 'package:sekolahku/core/validasi.dart';
import 'package:sekolahku/models/academic.dart';
import 'package:sekolahku/models/notif.dart';
import 'package:sekolahku/models/session.dart';
import 'package:sekolahku/services/firebase_service.dart';
import 'package:sekolahku/widgets/skeleton.dart';
import 'package:sekolahku/widgets/widgets.dart';
import 'package:sekolahku/models/role.dart';

/// Lonceng notifikasi dengan badge jumlah belum dibaca.
class NotifBell extends StatelessWidget {
  const NotifBell({super.key});

  @override
  Widget build(BuildContext c) => StreamBuilder<List<AppNotif>>(
        stream: FirebaseService.i.notifsStream(),
        builder: (c, snap) {
          // Slot ikon app bar: kalau stream gagal, sembunyikan lonceng saja
          // (blok galat besar di sini akan merusak tinggi app bar).
          if (snap.hasError) return const SizedBox.shrink();
          final mine = (snap.data ?? []).where((n) => n.mine).toList();
          final unread = mine.where((n) => !n.readForMe).length;
          return Stack(alignment: Alignment.center, children: [
            IconButton(
              tooltip: 'Notifikasi',
              icon: const Icon(Icons.notifications_none_rounded),
              onPressed: () => go(c, const NotifScreen()),
            ),
            if (unread > 0)
              Positioned(
                right: 6,
                top: 6,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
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
              if (snap.hasError) {
                return GalatMuatan.dari(snap.error);
              }
              if (!snap.hasData) {
                return const TundaGalat(
                    child: Shimmer(child: SkeletonList(count: 4)));
              }
              final mine = (snap.data ?? []).where((n) => n.mine).toList();
              if (mine.isEmpty) {
                return const _Empty(
                    Icons.notifications_none_rounded, 'Belum ada notifikasi',
                    sub:
                        'Pengumuman, nilai baru, dan perubahan status akan muncul di sini.');
              }
              return Column(children: [
                for (final n in mine) _card(n),
              ]);
            },
          ),
        ],
        fab: (Session.isGuru || Session.isAdmin)
            ? fabAdd(() => _kirimPelajaran(c))
            : null,
      );

  Widget _card(AppNotif n) {
    final (icon, bg, fg) = _visual(n.type);
    final unread = !n.readForMe;
    return Card2(
      onTap: () async {
        await FirebaseService.i.markNotifRead(n);
      },
      child: Row(children: [
        IconTile(icon, bg: bg, fg: fg),
        const SizedBox(width: 12),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(n.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontWeight: unread ? FontWeight.w800 : FontWeight.w700,
                    fontSize: 13.5)),
            const SizedBox(height: 2),
            Text(n.sub,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: kMuted, fontSize: 11.5, height: 1.35)),
            const SizedBox(height: 3),
            Text(fmtRelative(n.createdAt),
                style: const TextStyle(color: kMuted, fontSize: 10.5)),
          ]),
        ),
        if (unread) ...[
          const SizedBox(width: 8),
          Container(
              width: 8,
              height: 8,
              decoration:
                  const BoxDecoration(color: kPrimary, shape: BoxShape.circle)),
        ],
      ]),
    );
  }

  /// Guru mengirim notifikasi pelajaran ke satu kelas (PRD F14 + §7).
  Future<void> _kirimPelajaran(BuildContext c) async {
    final judul = TextEditingController();
    final isi = TextEditingController();
    String? kelas;
    // Tanda merah + getar hanya untuk kolom yang benar-benar kosong.
    final cKelas = Kolom('Kelas');
    final cJudul = Kolom('Judul');
    final cPesan = Kolom('Pesan');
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
                const Row(children: [
                  IconTile(Icons.auto_stories_rounded, bg: kSoft, fg: kPrimary),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Notifikasi pelajaran',
                              style: TextStyle(
                                  fontSize: 15.5, fontWeight: FontWeight.w800)),
                          SizedBox(height: 2),
                          Text(
                              'Terkirim ke siswa kelas terpilih & wali muridnya.',
                              style: TextStyle(color: kMuted, fontSize: 11.5)),
                        ]),
                  ),
                ]),
                const SizedBox(height: 12),
                StreamBuilder<List<SchoolClass>>(
                  stream: FirebaseService.i.classesStream(),
                  builder: (c, snap) {
                    if (snap.hasError) {
                      return GalatMuatan.dari(snap.error);
                    }
                    final items = (snap.data ?? []).map((e) => e.nama).toList();
                    return TandaKolom(
                      kolom: cKelas,
                      child: DropdownButtonFormField<String>(
                        initialValue: kelas,
                        decoration: InputDecoration(
                          labelText: 'Kelas',
                          errorText: cKelas.salah ? cKelas.pesan : null,
                          errorStyle: const TextStyle(
                              color: kRed,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600),
                          errorBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(kRField),
                              borderSide:
                                  const BorderSide(color: kRed, width: 1.4)),
                          focusedErrorBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(kRField),
                              borderSide:
                                  const BorderSide(color: kRed, width: 1.6)),
                        ),
                        items: [
                          for (final k in items)
                            DropdownMenuItem(value: k, child: Text(k)),
                        ],
                        onChanged: (v) {
                          cKelas.bersih();
                          setSheet(() => kelas = v);
                        },
                      ),
                    );
                  },
                ),
                const SizedBox(height: 10),
                Field('Judul',
                    controller: judul,
                    icon: Icons.title_rounded,
                    kolom: cJudul),
                Field('Pesan',
                    controller: isi,
                    maxLines: 4,
                    icon: Icons.notes_rounded,
                    kolom: cPesan),
                Btn(
                    busy ? 'Mengirim...' : 'Kirim notifikasi',
                    busy
                        ? null
                        : () async {
                            final salah = periksa({
                              cKelas: kelas == null ? 'Pilih kelas dulu' : null,
                              cJudul: salahWajib(judul.text, 'Judul', min: 3),
                              cPesan: salahWajib(isi.text, 'Pesan', min: 5),
                            });
                            if (!salah.cocok) {
                              toast(sheet, salah.pesan);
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
                                toast(sheet, pesanGalat(e));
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

// =====================================================================
// POTONGAN KECIL
// =====================================================================

/// Ikon & warna per jenis notifikasi (pengganti emoji data lama).
(IconData, Color, Color) _visual(String type) => switch (type) {
      'nilai' => (Icons.insights_rounded, kSoft, kPrimary),
      'absen' => (Icons.event_available_outlined, kGreenBg, kGreen),
      'catatan' => (Icons.sticky_note_2_outlined, kYellowBg, kAmber),
      'mading' => (Icons.campaign_outlined, kYellowBg, kAmber),
      'pengaduan' => (Icons.handyman_outlined, kBlueBg, kAccent),
      'aspirasi' => (Icons.forum_outlined, kGreenBg, kGreen),
      'lf' => (Icons.backpack_outlined, kYellowBg, kAmber),
      'booking' => (Icons.meeting_room_outlined, kSoft, kPrimary),
      'order' => (Icons.receipt_long_outlined, kGreenBg, kGreen),
      'pelajaran' => (Icons.auto_stories_rounded, kSoft, kPrimary),
      'tautan' => (Icons.link_rounded, kBlueBg, kAccent),
      'akun' => (Icons.verified_user_outlined, kGreenBg, kGreen),
      'ketua' => (Icons.military_tech_outlined, kYellowBg, kAmber),
      _ => (Icons.notifications_none_rounded, kSoft, kPrimary),
    };

/// Keadaan kosong berikon Material (tanpa emoji).
class _Empty extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? sub;
  const _Empty(this.icon, this.title, {this.sub});
  @override
  Widget build(BuildContext c) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
        child: Column(children: [
          Container(
              width: 66,
              height: 66,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: kSoft, borderRadius: BorderRadius.circular(22)),
              child: Icon(icon, size: 30, color: kPrimary)),
          const SizedBox(height: 12),
          Text(title,
              textAlign: TextAlign.center,
              style:
                  const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          if (sub != null) ...[
            const SizedBox(height: 4),
            Text(sub!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: kMuted, fontSize: 12)),
          ],
        ]),
      );
}
