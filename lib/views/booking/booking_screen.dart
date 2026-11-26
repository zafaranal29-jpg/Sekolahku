import 'package:flutter/material.dart';

import 'package:sekolahku/core/theme.dart';
import 'package:sekolahku/models/layanan.dart';
import 'package:sekolahku/models/session.dart';
import 'package:sekolahku/services/firebase_service.dart';
import 'package:sekolahku/widgets/widgets.dart';
import 'package:sekolahku/models/role.dart';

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
            if (!snap.hasData) return const LoadingBox();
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
            const Emoji('📆', size: 44),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(b.facilityName,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text('${fmtDate(b.date)} · ${b.start}–${b.end}',
                        style: const TextStyle(color: kMuted, fontSize: 11)),
                  ]),
            ),
            Pill.status(b.status),
          ]),
          const SizedBox(height: 4),
          Text(b.purpose, style: const TextStyle(fontSize: 12)),
          Text('Pemohon: ${b.by}',
              style: const TextStyle(color: kMuted, fontSize: 11)),
          if (b.reason != null)
            Text('Alasan: ${b.reason}',
                style: const TextStyle(color: kRed, fontSize: 11)),
          if (Session.isAdmin && b.status == 'Menunggu') ...[
            const SizedBox(height: 6),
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
                  await FirebaseService.i.decideBooking(
                      b: b, approve: false, reason: 'Jadwal tidak tersedia');
                  if (c.mounted) toast(c, 'Booking ditolak');
                },
                child: const Text('Tolak'),
              ),
            ]),
          ],
          if (!Session.isAdmin && b.status == 'Menunggu')
            TextButton(
              onPressed: () => FirebaseService.i.cancelBooking(b.id),
              child: const Text('Batalkan pengajuan'),
            ),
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
  String? facilityId;
  DateTime date = DateTime.now().add(const Duration(days: 1));
  String start = '08:00';
  String end = '10:00';
  bool busy = false;

  static const _jam = [
    '07:00', '08:00', '09:00', '10:00', '11:00', '12:00',
    '13:00', '14:00', '15:00', '16:00',
  ];

  @override
  Widget build(BuildContext c) => AppPage('Ajukan booking', [
        StreamBuilder<List<Facility>>(
          stream: FirebaseService.i.facilitiesStream(),
          builder: (c, snap) {
            final list = (snap.data ?? []).where((f) => f.active).toList();
            return DropdownButtonFormField<String>(
              initialValue: facilityId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Fasilitas'),
              items: [
                for (final f in list)
                  DropdownMenuItem(
                      value: f.id, child: Text('${f.emoji} ${f.name}')),
              ],
              onChanged: (v) => setState(() => facilityId = v),
            );
          },
        ),
        const SizedBox(height: 10),
        Card2(
          onTap: _pickDate,
          child: Row(children: [
            const Emoji('📅', size: 42),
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
              decoration: const InputDecoration(labelText: 'Mulai'),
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
              decoration: const InputDecoration(labelText: 'Selesai'),
              items: [
                for (final j in _jam)
                  DropdownMenuItem(value: j, child: Text(j)),
              ],
              onChanged: (v) => setState(() => end = v ?? end),
            ),
          ),
        ]),
        const SizedBox(height: 10),
        Field('Keperluan', controller: purpose, maxLines: 3),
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
    if (facilityId == null || purpose.text.trim().isEmpty) {
      toast(context, 'Pilih fasilitas dan isi keperluan');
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
        toast(context,
            e.toString().contains('bentrok') ? 'Jadwal bentrok, pilih jam lain.' : 'Gagal: $e');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}
