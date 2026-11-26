import 'package:flutter/material.dart';

import 'package:sekolahku/core/theme.dart';
import 'package:sekolahku/models/layanan.dart';
import 'package:sekolahku/models/session.dart';
import 'package:sekolahku/services/firebase_service.dart';
import 'package:sekolahku/widgets/photo_picker.dart';
import 'package:sekolahku/widgets/widgets.dart';
import 'package:sekolahku/models/role.dart';

/// Lost & found (PRD F5).
class LostFoundScreen extends StatefulWidget {
  const LostFoundScreen({super.key});
  @override
  State<LostFoundScreen> createState() => _LostFoundScreenState();
}

class _LostFoundScreenState extends State<LostFoundScreen> {
  String filter = 'Semua';

  @override
  Widget build(BuildContext c) => AppPage(
        'Lost & found',
        [
          Chips(['Semua', 'Hilang', 'Ditemukan', 'Selesai'],
              ['Semua', 'Hilang', 'Ditemukan', 'Selesai'].indexOf(filter),
              (i) => setState(
                  () => filter = ['Semua', 'Hilang', 'Ditemukan', 'Selesai'][i])),
          StreamBuilder<List<LfItem>>(
            stream: FirebaseService.i.lfItemsStream(),
            builder: (c, snap) {
              if (!snap.hasData) return const LoadingBox();
              final list = (snap.data ?? []).where((i) {
                if (filter == 'Semua') return i.status != 'Selesai';
                if (filter == 'Selesai') return i.status == 'Selesai';
                return i.kind == filter && i.status != 'Selesai';
              }).toList();
              if (list.isEmpty) {
                return const EmptyState('🎒', 'Belum ada laporan barang');
              }
              return Column(children: [
                for (final i in list)
                  Card2(
                    onTap: () => go(c, LfDetail(item: i)),
                    child: Row(children: [
                      Emoji(i.kind == 'Hilang' ? '🔍' : '🎒', size: 44),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(i.name,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                              Text('${i.kind} · ${i.where}',
                                  style: const TextStyle(
                                      color: kMuted, fontSize: 11)),
                              Text(fmtDate(i.when),
                                  style: const TextStyle(
                                      color: kMuted, fontSize: 11)),
                            ]),
                      ),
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
    return AppPage('Detail barang', [
      Card2(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Emoji(item.kind == 'Hilang' ? '🔍' : '🎒', size: 48),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.name,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 16)),
                    Text('${item.kind} · ${item.where}',
                        style: const TextStyle(color: kMuted, fontSize: 12)),
                  ]),
            ),
            Pill.status(item.status),
          ]),
          if (item.desc.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(item.desc, style: const TextStyle(fontSize: 12)),
          ],
          const SizedBox(height: 8),
          Text('Dilaporkan ${item.by} · ${fmtDateTime(item.createdAt)}',
              style: const TextStyle(color: kMuted, fontSize: 11)),
          if (item.imageUrl != null) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(item.imageUrl!,
                  height: 160,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (c, e, s) => const SizedBox.shrink()),
            ),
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
          if (!snap.hasData) return const LoadingBox();
          final list = (snap.data ?? [])
              .where((x) => x.itemId == item.id)
              .toList();
          if (list.isEmpty) {
            return const EmptyState('📭', 'Belum ada klaim');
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
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700)),
                        ),
                        Pill.status(x.status),
                      ]),
                      if (x.desc.isNotEmpty)
                        Text(x.desc,
                            style: const TextStyle(fontSize: 12)),
                      if (canConfirm && x.status == 'Menunggu')
                        Row(children: [
                          TextButton(
                            onPressed: () async {
                              await FirebaseService.i.decideLfClaim(
                                  claim: x, approve: true);
                              if (c.mounted) Navigator.pop(c);
                            },
                            child: const Text('Setujui'),
                          ),
                          TextButton(
                            onPressed: () => FirebaseService.i.decideLfClaim(
                                claim: x, approve: false),
                            child: const Text('Tolak'),
                          ),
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
    if (desc == null) return;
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
  String kind = 'Hilang';
  DateTime when = DateTime.now();
  String? imageUrl;
  bool busy = false;

  @override
  Widget build(BuildContext c) => AppPage('Lapor barang', [
        Chips(['Hilang', 'Ditemukan'], kind == 'Hilang' ? 0 : 1,
            (i) => setState(() => kind = i == 0 ? 'Hilang' : 'Ditemukan')),
        Field('Nama barang', controller: name),
        Field('Ciri-ciri / keterangan', controller: desc, maxLines: 3),
        Field('Lokasi', controller: where),
        Card2(
          onTap: _pickDate,
          child: Row(children: [
            const Emoji('📅', size: 42),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Waktu kejadian',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    Text(fmtDateFull(when),
                        style: const TextStyle(color: kMuted, fontSize: 12)),
                  ]),
            ),
          ]),
        ),
        const SizedBox(height: 6),
        PhotoPicker(
          folder: 'lostfound',
          onChanged: (url) => setState(() => imageUrl = url),
        ),
        const SizedBox(height: 10),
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
    if (name.text.trim().isEmpty) {
      toast(context, 'Nama barang wajib diisi');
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
      if (mounted) toast(context, 'Gagal: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}
