import 'package:flutter/material.dart';

import 'package:sekolahku/core/galat.dart';
import 'package:sekolahku/core/theme.dart';
import 'package:sekolahku/core/validasi.dart';
import 'package:sekolahku/models/layanan.dart';
import 'package:sekolahku/models/session.dart';
import 'package:sekolahku/services/firebase_service.dart';
import 'package:sekolahku/widgets/photo_picker.dart';
import 'package:sekolahku/widgets/skeleton.dart';
import 'package:sekolahku/widgets/widgets.dart';
import 'package:sekolahku/models/role.dart';

/// Pengaduan fasilitas (PRD F3).
///
/// Status: Diterima → Diproses → Selesai / Ditolak (dengan alasan).
/// Siswa & wali boleh melampirkan foto — fotonya diunggah ke Supabase Storage
/// (bucket `foto`) lewat PhotoPicker, lalu hanya URL-nya yang disimpan.
class PengaduanScreen extends StatelessWidget {
  const PengaduanScreen({super.key});

  @override
  Widget build(BuildContext c) {
    final mine = !Session.isAdmin;
    return AppPage(
      'Pengaduan fasilitas',
      [
        if (mine)
          _callout(Icons.info_outline_rounded,
              'Laporkan kerusakan sarana sekolah. Setiap perubahan status akan dikirim sebagai notifikasi.'),
        StreamBuilder<List<Complaint>>(
          stream: FirebaseService.i
              .complaintsStream(mineUid: mine ? Session.uid : null),
          builder: (c, snap) {
            if (snap.hasError) {
              return GalatMuatan.dari(snap.error);
            }
            if (!snap.hasData) {
              return const TundaGalat(
                  child: Shimmer(child: SkeletonList(count: 4)));
            }
            final list = snap.data ?? const <Complaint>[];
            if (list.isEmpty) {
              return const _Empty(
                  Icons.handyman_outlined, 'Belum ada pengaduan',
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

  Widget _card(BuildContext c, Complaint x) {
    final hasFoto = (x.imageUrl ?? '').trim().isNotEmpty;
    return Card2(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const IconTile(Icons.handyman_outlined, bg: kBlueBg, fg: kAccent),
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(x.loc,
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 13.5)),
              const SizedBox(height: 2),
              Text('${x.by} · ${fmtRelative(x.createdAt)}',
                  style: const TextStyle(color: kMuted, fontSize: 11)),
            ]),
          ),
          const SizedBox(width: 8),
          Pill.status(x.status),
        ]),
        if (x.desc.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(x.desc, style: const TextStyle(fontSize: 12.5, height: 1.5)),
        ],
        if (hasFoto) ...[
          const SizedBox(height: 10),
          FotoBox(x.imageUrl,
              height: 150,
              width: double.infinity,
              radius: 14,
              fallback: Icons.handyman_outlined),
        ],
        if ((x.note ?? '').isNotEmpty) ...[
          const SizedBox(height: 10),
          _box(Icons.check_circle_outline_rounded, kGreenBg, kGreen,
              'Tindak lanjut: ${x.note}'),
        ],
        if ((x.rejectReason ?? '').isNotEmpty) ...[
          const SizedBox(height: 8),
          _box(
              Icons.cancel_outlined, kRedBg, kRed, 'Alasan: ${x.rejectReason}'),
        ],
        if (Session.isAdmin) ...[
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final st in ['Diterima', 'Diproses', 'Selesai'])
              st == x.status
                  ? _chip(st, active: true)
                  : _chip(st, onTap: () => _update(c, x, st)),
            _chip('Tolak', onTap: () => _reject(c, x), danger: true),
          ]),
        ],
      ]),
    );
  }

  Future<void> _update(BuildContext c, Complaint x, String status) async {
    await FirebaseService.i.updateComplaint(c: x, status: status, note: x.note);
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
    if (reason == null || reason.isEmpty) return;
    await FirebaseService.i
        .updateComplaint(c: x, status: 'Ditolak', rejectReason: reason);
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
  final _cLokasi = Kolom('Lokasi / fasilitas');
  final _cMasalah = Kolom('Deskripsi masalah');
  String? imageUrl;
  bool busy = false;

  @override
  Widget build(BuildContext c) => AppPage('Buat pengaduan', [
        Field('Lokasi / fasilitas',
            controller: loc, icon: Icons.place_outlined, kolom: _cLokasi),
        Field('Deskripsi masalah',
            controller: desc,
            maxLines: 4,
            icon: Icons.notes_rounded,
            kolom: _cMasalah),
        const SizedBox(height: 6),
        const Text('FOTO (OPSIONAL)', style: kMicro),
        const SizedBox(height: 8),
        PhotoPicker(
          folder: 'pengaduan',
          onChanged: (url) => setState(() => imageUrl = url),
        ),
        const SizedBox(height: 14),
        Btn(busy ? 'Mengirim...' : 'Kirim pengaduan', busy ? null : _save),
      ]);

  Future<void> _save() async {
    final salah = periksa({
      _cLokasi: salahWajib(loc.text, 'Lokasi / fasilitas', min: 2),
      _cMasalah: salahWajib(desc.text, 'Deskripsi masalah', min: 10),
    });
    if (!salah.cocok) {
      toast(context, salah.pesan);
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
      if (mounted) toast(context, pesanGalat(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}

// =====================================================================
// POTONGAN KECIL — dipakai berulang di layar ini
// =====================================================================

/// Callout info lembut ala desain Stitch (ikon + teks muted).
Widget _callout(IconData icon, String text) => Card2(
      color: kSoft,
      padding: const EdgeInsets.all(12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 16, color: kMuted),
        const SizedBox(width: 10),
        Expanded(
          child: Text(text,
              style:
                  const TextStyle(color: kMuted, fontSize: 11.5, height: 1.45)),
        ),
      ]),
    );

/// Kotak catatan berwarna untuk tindak lanjut / alasan penolakan.
Widget _box(IconData icon, Color bg, Color fg, String text) => Container(
      padding: const EdgeInsets.all(10),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 15, color: fg),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text,
              style: TextStyle(
                  color: fg,
                  fontSize: 11.5,
                  height: 1.4,
                  fontWeight: FontWeight.w600)),
        ),
      ]),
    );

/// Chip aksi status — gaya sama dengan komponen Chips di widgets.dart.
Widget _chip(String label,
        {VoidCallback? onTap, bool danger = false, bool active = false}) =>
    ChoiceChip(
      label: Text(label),
      selected: active,
      showCheckmark: false,
      backgroundColor: kSurface,
      selectedColor: kPrimary,
      side: const BorderSide(color: kLine),
      labelStyle: TextStyle(
          color: active ? Colors.white : (danger ? kRed : kPrimary),
          fontWeight: FontWeight.w700,
          fontSize: 11.5),
      shape: const StadiumBorder(),
      onSelected: (_) => onTap?.call(),
    );

/// Keadaan kosong berikon Material (tanpa emoji), selaras dgn EmptyState.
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
