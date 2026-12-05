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

/// Lost & found (PRD F5).
///
/// Foto barang (opsional) diunggah lewat PhotoPicker ke Supabase Storage,
/// lalu URL-nya disimpan pada `LfItem.imageUrl`.
class LostFoundScreen extends StatefulWidget {
  const LostFoundScreen({super.key});
  @override
  State<LostFoundScreen> createState() => _LostFoundScreenState();
}

class _LostFoundScreenState extends State<LostFoundScreen> {
  static const _filters = ['Semua', 'Hilang', 'Ditemukan', 'Selesai'];
  String filter = 'Semua';

  @override
  Widget build(BuildContext c) => AppPage(
        'Lost & found',
        [
          Chips(_filters, _filters.indexOf(filter),
              (i) => setState(() => filter = _filters[i])),
          StreamBuilder<List<LfItem>>(
            stream: FirebaseService.i.lfItemsStream(),
            builder: (c, snap) {
              if (snap.hasError) {
                return GalatMuatan.dari(snap.error);
              }
              if (!snap.hasData) {
                return const TundaGalat(
                    child: Shimmer(child: SkeletonList(count: 4)));
              }
              final list = (snap.data ?? []).where((i) {
                if (filter == 'Semua') return i.status != 'Selesai';
                if (filter == 'Selesai') return i.status == 'Selesai';
                return i.kind == filter && i.status != 'Selesai';
              }).toList();
              if (list.isEmpty) {
                return const _Empty(
                    Icons.backpack_outlined, 'Belum ada laporan barang',
                    sub: 'Barang hilang atau ditemukan akan tampil di sini.');
              }
              return Column(children: [
                for (final i in list)
                  Card2(
                    onTap: () => go(c, LfDetail(item: i)),
                    child: Row(children: [
                      _thumb(i, 48),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(i.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13.5)),
                              const SizedBox(height: 2),
                              Text(
                                  '${i.kind} · ${i.where.isEmpty ? 'Lokasi belum diisi' : i.where}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      color: kMuted, fontSize: 11)),
                              const SizedBox(height: 2),
                              Text(fmtDate(i.when),
                                  style: const TextStyle(
                                      color: kMuted, fontSize: 10.5)),
                            ]),
                      ),
                      const SizedBox(width: 8),
                      Pill.status(i.status),
                    ]),
                  ),
              ]);
            },
          ),
        ],
        fab: fabAdd(() => go(c, const LfForm())),
      );
}

class LfDetail extends StatelessWidget {
  final LfItem item;
  const LfDetail({super.key, required this.item});

  @override
  Widget build(BuildContext c) {
    final isOwner = item.ownerUid == Session.uid;
    final canConfirm = Session.isAdmin || isOwner;
    final hasFoto = (item.imageUrl ?? '').trim().isNotEmpty;
    return AppPage('Detail barang', [
      Card2(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            _thumb(item, 52),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.name,
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 16)),
                    const SizedBox(height: 2),
                    Text('${item.kind} · ${item.where}',
                        style: const TextStyle(color: kMuted, fontSize: 12)),
                  ]),
            ),
            const SizedBox(width: 8),
            Pill.status(item.status),
          ]),
          if (item.desc.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(item.desc,
                style: const TextStyle(fontSize: 12.5, height: 1.5)),
          ],
          const SizedBox(height: 10),
          _meta(Icons.person_outline_rounded,
              'Dilaporkan ${item.by} · ${fmtDateTime(item.createdAt)}'),
          if (hasFoto) ...[
            const SizedBox(height: 12),
            FotoBox(item.imageUrl,
                height: 190,
                width: double.infinity,
                radius: 14,
                fallback: _kindIcon(item.kind)),
          ],
        ]),
      ),
      if (item.status == 'Aktif' && !isOwner)
        Btn('Ajukan klaim', () => _claim(c)),
      if (item.status == 'Diklaim' && canConfirm)
        Btn('Tandai selesai', () async {
          await FirebaseService.i.closeLfItem(item.id);
          if (c.mounted) Navigator.pop(c);
        }),
      const H('Klaim masuk'),
      StreamBuilder<List<LfClaim>>(
        stream: FirebaseService.i.lfClaimsStream(),
        builder: (c, snap) {
          if (snap.hasError) {
            return GalatMuatan.dari(snap.error);
          }
          if (!snap.hasData) {
            return const TundaGalat(
                child: Shimmer(child: SkeletonList(count: 4)));
          }
          final list =
              (snap.data ?? []).where((x) => x.itemId == item.id).toList();
          if (list.isEmpty) {
            return const _Empty(Icons.inbox_outlined, 'Belum ada klaim');
          }
          return Column(children: [
            for (final x in list)
              Card2(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Expanded(
                          child: Text(x.by,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                        ),
                        Pill.status(x.status),
                      ]),
                      if (x.desc.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(x.desc,
                            style: const TextStyle(fontSize: 12, height: 1.45)),
                      ],
                      if (canConfirm && x.status == 'Menunggu')
                        Row(children: [
                          _chip('Setujui', kGreen, () async {
                            await FirebaseService.i
                                .decideLfClaim(claim: x, approve: true);
                            if (c.mounted) Navigator.pop(c);
                          }),
                          const SizedBox(width: 8),
                          _chip(
                              'Tolak',
                              kRed,
                              () => FirebaseService.i
                                  .decideLfClaim(claim: x, approve: false)),
                        ]),
                    ]),
              ),
          ]);
        },
      ),
    ]);
  }

  Future<void> _claim(BuildContext c) async {
    final ctrl = TextEditingController();
    final desc = await showDialog<String>(
      context: c,
      builder: (c) => AlertDialog(
        title: const Text('Ajukan klaim'),
        content: TextField(
            controller: ctrl,
            maxLines: 3,
            decoration: const InputDecoration(
                hintText: 'Ciri-ciri barang / bukti kepemilikan')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c), child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(c, ctrl.text.trim()),
              child: const Text('Kirim')),
        ],
      ),
    );
    if (desc == null || desc.isEmpty) return;
    await FirebaseService.i.createLfClaim(LfClaim(
      id: '',
      itemId: item.id,
      itemName: item.name,
      by: Session.name,
      ownerUid: Session.uid ?? '',
      desc: desc,
      createdAt: DateTime.now(),
    ));
    if (c.mounted) toast(c, 'Klaim dikirim ke pemosting');
  }
}

class LfForm extends StatefulWidget {
  const LfForm({super.key});
  @override
  State<LfForm> createState() => _LfFormState();
}

class _LfFormState extends State<LfForm> {
  final name = TextEditingController();
  final desc = TextEditingController();
  final where = TextEditingController();
  final _cNama = Kolom('Nama barang');
  String kind = 'Hilang';
  DateTime when = DateTime.now();
  String? imageUrl;
  bool busy = false;

  @override
  Widget build(BuildContext c) => AppPage('Lapor barang', [
        Chips(const ['Hilang', 'Ditemukan'], kind == 'Hilang' ? 0 : 1,
            (i) => setState(() => kind = i == 0 ? 'Hilang' : 'Ditemukan')),
        Field('Nama barang',
            controller: name, icon: Icons.inventory_2_outlined, kolom: _cNama),
        Field('Ciri-ciri / keterangan',
            controller: desc, maxLines: 3, icon: Icons.notes_rounded),
        Field('Lokasi', controller: where, icon: Icons.place_outlined),
        Card2(
          onTap: _pickDate,
          child: Row(children: [
            const IconTile(Icons.event_outlined, bg: kYellowBg, fg: kAmber),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Waktu kejadian',
                        style: TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 13.5)),
                    const SizedBox(height: 2),
                    Text(fmtDateFull(when),
                        style: const TextStyle(color: kMuted, fontSize: 12)),
                  ]),
            ),
            const Icon(Icons.chevron_right_rounded, size: 20, color: kMuted),
          ]),
        ),
        const SizedBox(height: 6),
        const Text('FOTO (OPSIONAL)', style: kMicro),
        const SizedBox(height: 8),
        PhotoPicker(
          folder: 'lostfound',
          onChanged: (url) => setState(() => imageUrl = url),
        ),
        const SizedBox(height: 14),
        Btn(busy ? 'Menyimpan...' : 'Simpan laporan', busy ? null : _save),
      ]);

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: when,
      firstDate: DateTime.now().subtract(const Duration(days: 90)),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => when = picked);
  }

  Future<void> _save() async {
    final salah = periksa({_cNama: salahWajib(name.text, 'Nama barang', min: 3)});
    if (!salah.cocok) {
      toast(context, salah.pesan);
      return;
    }
    setState(() => busy = true);
    try {
      await FirebaseService.i.createLfItem(LfItem(
        id: '',
        name: name.text.trim(),
        desc: desc.text.trim(),
        kind: kind,
        where: where.text.trim(),
        when: when,
        imageUrl: imageUrl,
        by: Session.name,
        ownerUid: Session.uid ?? '',
        createdAt: DateTime.now(),
      ));
      if (!mounted) return;
      Navigator.pop(context);
      toast(context, 'Laporan tersimpan');
    } catch (e) {
      if (mounted) toast(context, pesanGalat(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}

// =====================================================================
// POTONGAN KECIL
// =====================================================================

/// Ikon garis sesuai jenis barang.
IconData _kindIcon(String kind) =>
    kind == 'Hilang' ? Icons.travel_explore_rounded : Icons.backpack_outlined;

/// Thumbnail barang: foto bila ada (FotoBox), kalau tidak tile ikon.
Widget _thumb(LfItem i, double size) {
  final hilang = i.kind == 'Hilang';
  final icon = _kindIcon(i.kind);
  final foto = (i.imageUrl ?? '').trim();
  if (foto.isEmpty) {
    return IconTile(icon,
        size: size,
        bg: hilang ? kYellowBg : kGreenBg,
        fg: hilang ? kAmber : kGreen);
  }
  return FotoBox(i.imageUrl,
      width: size, height: size, radius: size * .32, fallback: icon);
}

/// Baris meta ringkas: ikon kecil + teks muted.
Widget _meta(IconData icon, String text) => Row(children: [
      Icon(icon, size: 13, color: kMuted),
      const SizedBox(width: 6),
      Expanded(
          child:
              Text(text, style: const TextStyle(color: kMuted, fontSize: 11))),
    ]);

/// Chip aksi kecil untuk klaim (Setujui / Tolak).
Widget _chip(String label, Color fg, VoidCallback onTap) => ChoiceChip(
      label: Text(label),
      selected: false,
      showCheckmark: false,
      backgroundColor: kSurface,
      selectedColor: kPrimary,
      side: const BorderSide(color: kLine),
      labelStyle:
          TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: 11.5),
      shape: const StadiumBorder(),
      onSelected: (_) => onTap(),
    );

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
