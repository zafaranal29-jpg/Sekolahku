import 'package:flutter/material.dart';

import 'package:sekolahku/core/galat.dart';
import 'package:sekolahku/core/theme.dart';
import 'package:sekolahku/core/validasi.dart';
import 'package:sekolahku/models/layanan.dart';
import 'package:sekolahku/models/session.dart';
import 'package:sekolahku/services/firebase_service.dart';
import 'package:sekolahku/widgets/skeleton.dart';
import 'package:sekolahku/widgets/widgets.dart';
import 'package:sekolahku/models/role.dart';

/// Tombol kecil bergaya outline untuk aksi kartu (Setujui / Tolak / Batalkan).
Widget _miniBtn(String label, IconData icon, Color color,
        {required VoidCallback onTap}) =>
    SizedBox(
      height: 42,
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 16),
        label: Text(label, overflow: TextOverflow.ellipsis),
        style: OutlinedButton.styleFrom(
          foregroundColor: color,
          backgroundColor: color.withValues(alpha: .08),
          side: BorderSide(color: color.withValues(alpha: .4), width: 1.2),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(kRField)),
          textStyle:
              const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
          padding: const EdgeInsets.symmetric(horizontal: 8),
        ),
      ),
    );

/// Item fasilitas untuk dropdown: ikon (dari emoji data lama) + nama.
Widget _fasilitasItem(Facility f) => Row(children: [
      Icon(iconForEmoji(f.emoji) ?? Icons.meeting_room_outlined,
          size: 16, color: kMuted),
      const SizedBox(width: 8),
      Expanded(
          child: Text(f.name, maxLines: 1, overflow: TextOverflow.ellipsis)),
    ]);

/// Booking fasilitas (PRD F6).
///
/// Pemohon: guru, wali kelas, ketua organisasi. Sistem cek bentrok, admin
/// menyetujui/menolak, booking disetujui masuk kalender sekolah.
class BookingScreen extends StatelessWidget {
  const BookingScreen({super.key});

  @override
  Widget build(BuildContext c) {
    final mine = !Session.isAdmin;
    return AppPage(
      'Booking fasilitas',
      [
        if (mine)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text(
              'Ajukan pemakaian fasilitas. Sistem menolak jadwal yang bentrok.',
              style: TextStyle(color: kMuted, fontSize: 12),
            ),
          ),
        StreamBuilder<List<BookingReq>>(
          stream: FirebaseService.i
              .bookingsStream(mineUid: mine ? Session.uid : null),
          builder: (c, snap) {
            if (snap.hasError) {
              return GalatMuatan.dari(snap.error);
            }
            if (!snap.hasData) {
              return const TundaGalat(
                  child: Shimmer(child: SkeletonList(count: 4)));
            }
            final list = snap.data ?? const <BookingReq>[];
            if (list.isEmpty) {
              return const EmptyState('📆', 'Belum ada booking',
                  sub: 'Pengajuan booking akan tampil di sini.');
            }
            return Column(children: [
              for (final b in list) _card(c, b),
            ]);
          },
        ),
      ],
      fab: Session.canBook ? fabAdd(() => go(c, const BookingForm())) : null,
    );
  }

  Widget _card(BuildContext c, BookingReq b) => Card2(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            DateBadge(b.date, bg: kSoft, fg: kPrimary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(b.facilityName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 13.5)),
                    const SizedBox(height: 3),
                    Row(children: [
                      const Icon(Icons.schedule_rounded,
                          size: 13, color: kMuted),
                      const SizedBox(width: 4),
                      Text('${b.start}–${b.end}',
                          style:
                              const TextStyle(color: kMuted, fontSize: 11.5)),
                    ]),
                  ]),
            ),
            const SizedBox(width: 8),
            Pill.status(b.status),
          ]),
          const SizedBox(height: 8),
          Text(b.purpose, style: const TextStyle(fontSize: 12.5, height: 1.4)),
          const SizedBox(height: 4),
          Row(children: [
            const Icon(Icons.person_outline_rounded, size: 13, color: kMuted),
            const SizedBox(width: 4),
            Expanded(
              child: Text('Pemohon: ${b.by}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: kMuted, fontSize: 11)),
            ),
          ]),
          if (b.reason != null) ...[
            const SizedBox(height: 4),
            Row(children: [
              const Icon(Icons.info_outline_rounded, size: 13, color: kRed),
              const SizedBox(width: 4),
              Expanded(
                child: Text('Alasan: ${b.reason}',
                    style: const TextStyle(color: kRed, fontSize: 11)),
              ),
            ]),
          ],
          if (Session.isAdmin && b.status == 'Menunggu') ...[
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: _miniBtn('Setujui', Icons.check_rounded, kGreen,
                    onTap: () async {
                  await FirebaseService.i.decideBooking(b: b, approve: true);
                  if (c.mounted) toast(c, 'Booking disetujui');
                }),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _miniBtn('Tolak', Icons.close_rounded, kRed,
                    onTap: () async {
                  await FirebaseService.i.decideBooking(
                      b: b, approve: false, reason: 'Jadwal tidak tersedia');
                  if (c.mounted) toast(c, 'Booking ditolak');
                }),
              ),
            ]),
          ],
          if (!Session.isAdmin && b.status == 'Menunggu') ...[
            const SizedBox(height: 8),
            _miniBtn('Batalkan pengajuan', Icons.undo_rounded, kMuted,
                onTap: () => FirebaseService.i.cancelBooking(b.id)),
          ],
        ]),
      );
}

class BookingForm extends StatefulWidget {
  const BookingForm({super.key});
  @override
  State<BookingForm> createState() => _BookingFormState();
}

class _BookingFormState extends State<BookingForm> {
  final purpose = TextEditingController();
  final _cFasilitas = Kolom('Fasilitas');
  final _cKeperluan = Kolom('Keperluan');
  String? facilityId;
  DateTime date = DateTime.now().add(const Duration(days: 1));
  String start = '08:00';
  String end = '10:00';
  bool busy = false;

  static const _jam = [
    '07:00',
    '08:00',
    '09:00',
    '10:00',
    '11:00',
    '12:00',
    '13:00',
    '14:00',
    '15:00',
    '16:00',
  ];

  @override
  Widget build(BuildContext c) => AppPage('Ajukan booking', [
        StreamBuilder<List<Facility>>(
          stream: FirebaseService.i.facilitiesStream(),
          builder: (c, snap) {
            if (snap.hasError) {
              return GalatMuatan.dari(snap.error);
            }
            final list = (snap.data ?? []).where((f) => f.active).toList();
            final valid = list.any((f) => f.id == facilityId);
            return DropdownButtonFormField<String>(
              initialValue: valid ? facilityId : null,
              isExpanded: true,
              decoration: const InputDecoration(
                  labelText: 'Fasilitas',
                  prefixIcon: Icon(Icons.meeting_room_outlined, size: 18)),
              items: [
                for (final f in list)
                  DropdownMenuItem(value: f.id, child: _fasilitasItem(f)),
              ],
              onChanged: (v) => setState(() => facilityId = v),
            );
          },
        ),
        const SizedBox(height: 10),
        Card2(
          onTap: _pickDate,
          child: Row(children: [
            const IconTile(Icons.event_rounded, size: 42),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Tanggal',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    Text(fmtDateFull(date),
                        style: const TextStyle(color: kMuted, fontSize: 12)),
                  ]),
            ),
          ]),
        ),
        Row(children: [
          Expanded(
            child: DropdownButtonFormField<String>(
              initialValue: start,
              decoration: const InputDecoration(
                  labelText: 'Mulai',
                  prefixIcon: Icon(Icons.schedule_rounded, size: 18)),
              items: [
                for (final j in _jam)
                  DropdownMenuItem(value: j, child: Text(j)),
              ],
              onChanged: (v) => setState(() => start = v ?? start),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: DropdownButtonFormField<String>(
              initialValue: end,
              decoration: const InputDecoration(
                  labelText: 'Selesai',
                  prefixIcon: Icon(Icons.schedule_rounded, size: 18)),
              items: [
                for (final j in _jam)
                  DropdownMenuItem(value: j, child: Text(j)),
              ],
              onChanged: (v) => setState(() => end = v ?? end),
            ),
          ),
        ]),
        const SizedBox(height: 10),
        Field('Keperluan',
            controller: purpose, maxLines: 3, kolom: _cKeperluan),
        const SizedBox(height: 6),
        Btn(busy ? 'Mengirim...' : 'Kirim pengajuan', busy ? null : _save),
      ]);

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 180)),
    );
    if (picked != null) setState(() => date = picked);
  }

  Future<void> _save() async {
    final salah = periksa({
      _cFasilitas: facilityId == null ? 'Pilih fasilitas dulu' : null,
      _cKeperluan: salahWajib(purpose.text, 'Keperluan', min: 5),
    });
    if (!salah.cocok) {
      toast(context, salah.pesan);
      return;
    }
    if (start.compareTo(end) >= 0) {
      toast(context, 'Jam selesai harus setelah jam mulai');
      return;
    }
    setState(() => busy = true);
    try {
      final facilities = await FirebaseService.i.facilitiesStream().first;
      final f = facilities.firstWhere((x) => x.id == facilityId);
      await FirebaseService.i.createBooking(BookingReq(
        id: '',
        facilityId: facilityId!,
        facilityName: f.name,
        date: date,
        start: start,
        end: end,
        purpose: purpose.text.trim(),
        by: Session.name,
        ownerUid: Session.uid ?? '',
        createdAt: DateTime.now(),
      ));
      if (!mounted) return;
      Navigator.pop(context);
      toast(context, 'Pengajuan booking terkirim');
    } catch (e) {
      if (mounted) {
        toast(context, pesanGalat(e));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}
