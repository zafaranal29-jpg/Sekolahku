import 'package:flutter/material.dart';

import 'package:sekolahku/core/theme.dart';
import 'package:sekolahku/models/layanan.dart';
import 'package:sekolahku/models/session.dart';
import 'package:sekolahku/services/firebase_service.dart';
import 'package:sekolahku/widgets/photo_picker.dart';
import 'package:sekolahku/widgets/widgets.dart';
import 'package:sekolahku/models/role.dart';

/// Pengaduan fasilitas (PRD F3).
///
/// Status: Diterima → Diproses → Selesai / Ditolak (dengan alasan).
class PengaduanScreen extends StatelessWidget {
  const PengaduanScreen({super.key});

  @override
  Widget build(BuildContext c) {
    final mine = !Session.isAdmin;
    return AppPage(
      'Pengaduan fasilitas',
      [
        if (mine)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text(
              'Laporkan kerusakan sarana sekolah. Setiap perubahan status akan dikirim sebagai notifikasi.',
              style: TextStyle(color: kMuted, fontSize: 12),
            ),
          ),
        StreamBuilder<List<Complaint>>(
          stream: FirebaseService.i
              .complaintsStream(mineUid: mine ? Session.uid : null),
          builder: (c, snap) {
            if (!snap.hasData) return const LoadingBox();
            final list = snap.data ?? const <Complaint>[];
            if (list.isEmpty) {
              return const EmptyState('🛠️', 'Belum ada pengaduan',
                  sub: 'Laporan yang masuk akan tampil di sini.');
            }
            return Column(children: [
              for (final x in list) _card(c, x),
            ]);
          },
        ),
      ],
      fab: mine ? fabAdd(() => go(c, const PengaduanForm())) : null,
    );
  }

  Widget _card(BuildContext c, Complaint x) => Card2(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Emoji('🛠️', size: 44),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(x.loc,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text('${x.by} · ${fmtRelative(x.createdAt)}',
                        style: const TextStyle(color: kMuted, fontSize: 11)),
                  ]),
            ),
            Pill.status(x.status),
          ]),
          const SizedBox(height: 6),
          Text(x.desc, style: const TextStyle(fontSize: 12)),
          if (x.imageUrl != null) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(x.imageUrl!,
                  height: 140,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (c, e, s) => const SizedBox.shrink()),
            ),
          ],
          if (x.note != null && x.note!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('Tindak lanjut: ${x.note}',
                style: const TextStyle(color: kGreen, fontSize: 11)),
          ],
          if (x.rejectReason != null) ...[
            const SizedBox(height: 6),
            Text('Alasan: ${x.rejectReason}',
                style: const TextStyle(color: kRed, fontSize: 11)),
          ],
          if (Session.isAdmin) ...[
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final st in ['Diterima', 'Diproses', 'Selesai'])
                ActionChip(
                  label: Text(st),
                  onPressed: x.status == st
                      ? null
                      : () => _update(c, x, st),
                ),
              ActionChip(
                label: const Text('Tolak'),
                onPressed: () => _reject(c, x),
              ),
            ]),
          ],
        ]),
      );

  Future<void> _update(BuildContext c, Complaint x, String status) async {
    await FirebaseService.i
        .updateComplaint(c: x, status: status, note: x.note);
    if (c.mounted) toast(c, 'Status: $status');
  }

  Future<void> _reject(BuildContext c, Complaint x) async {
    final ctrl = TextEditingController();
    final reason = await showDialog<String>(
      context: c,
      builder: (c) => AlertDialog(
        title: const Text('Tolak pengaduan'),
        content: TextField(
            controller: ctrl,
            maxLines: 3,
            decoration: const InputDecoration(hintText: 'Alasan penolakan')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c), child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(c, ctrl.text.trim()),
              child: const Text('Tolak')),
        ],
      ),
    );
    if (reason == null) return;
    await FirebaseService.i.updateComplaint(
        c: x, status: 'Ditolak', rejectReason: reason);
    if (c.mounted) toast(c, 'Pengaduan ditolak');
  }
}

class PengaduanForm extends StatefulWidget {
  const PengaduanForm({super.key});
  @override
  State<PengaduanForm> createState() => _PengaduanFormState();
}

class _PengaduanFormState extends State<PengaduanForm> {
  final loc = TextEditingController();
  final desc = TextEditingController();
  String? imageUrl;
  bool busy = false;

  @override
  Widget build(BuildContext c) => AppPage('Buat pengaduan', [
        Field('Lokasi / fasilitas', controller: loc),
        Field('Deskripsi masalah', controller: desc, maxLines: 4),
        const SizedBox(height: 6),
        const Text('Foto (opsional)',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
        const SizedBox(height: 6),
        PhotoPicker(
          folder: 'pengaduan',
          onChanged: (url) => setState(() => imageUrl = url),
        ),
        const SizedBox(height: 10),
        Btn(busy ? 'Mengirim...' : 'Kirim pengaduan', busy ? null : _save),
      ]);

  Future<void> _save() async {
    if (loc.text.trim().isEmpty || desc.text.trim().isEmpty) {
      toast(context, 'Lokasi dan deskripsi wajib diisi');
      return;
    }
    setState(() => busy = true);
    try {
      await FirebaseService.i.createComplaint(Complaint(
        id: '',
        loc: loc.text.trim(),
        desc: desc.text.trim(),
        imageUrl: imageUrl,
        by: Session.name,
        ownerUid: Session.uid ?? '',
        kelas: Session.kelas ?? '',
        createdAt: DateTime.now(),
      ));
      if (!mounted) return;
      Navigator.pop(context);
      toast(context, 'Pengaduan terkirim');
    } catch (e) {
      if (mounted) toast(context, 'Gagal: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}
