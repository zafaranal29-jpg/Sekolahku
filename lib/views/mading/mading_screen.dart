import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:sekolahku/core/theme.dart';
import 'package:sekolahku/models/content.dart';
import 'package:sekolahku/models/role.dart';
import 'package:sekolahku/models/session.dart';
import 'package:sekolahku/services/firebase_service.dart';
import 'package:sekolahku/views/notif/notif_screen.dart';
import 'package:sekolahku/widgets/photo_picker.dart';
import 'package:sekolahku/widgets/widgets.dart';
import 'package:sekolahku/models/academic.dart';

/// Mading & pengumuman (PRD F1).
///
/// Alur: buat → (selain admin) Menunggu Persetujuan → admin Terbit/Ditolak.
class MadingScreen extends StatefulWidget {
  const MadingScreen({super.key});
  @override
  State<MadingScreen> createState() => _MadingScreenState();
}

class _MadingScreenState extends State<MadingScreen> {
  String cat = 'Semua';
  bool antrean = false;

  @override
  Widget build(BuildContext context) => AppPage.named(
        'Mading & Pengumuman',
        action: const NotifBell(),
        fab: Session.canPost
            ? fabAdd(() => go(context, const MadingForm()))
            : null,
        children: [
          Chips(
            ['Semua', ...kategoriMadingList],
            ['Semua', ...kategoriMadingList].indexOf(cat),
            (i) => setState(() => cat = ['Semua', ...kategoriMadingList][i]),
          ),
          if (Session.isAdmin || Session.isGuru)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(children: [
                const Text('Antrean persetujuan',
                    style: TextStyle(fontSize: 12, color: kMuted)),
                Switch(
                  value: antrean,
                  activeThumbColor: kPrimary,
                  onChanged: (v) => setState(() => antrean = v),
                ),
              ]),
            ),
          StreamBuilder<List<Mading>>(
            stream: FirebaseService.i.madingsStream(),
            builder: (c, snap) {
              if (!snap.hasData) return const LoadingBox();
              final me = Session.user;
              final all = snap.data ?? const <Mading>[];
              final list = all.where((m) {
                final catOk = cat == 'Semua' || m.cat == cat;
                if (!catOk) return false;
                if (antrean) {
                  return m.status == 'Menunggu' &&
                      (Session.isAdmin ||
                          (Session.isWaliKelas && m.targetValue == Session.waliKelas));
                }
                final mine = m.ownerUid == Session.uid;
                return (me != null && m.visibleTo(me)) ||
                    mine ||
                    Session.isAdmin;
              }).toList();
              if (list.isEmpty) {
                return const EmptyState('📣', 'Belum ada posting',
                    sub: 'Pengumuman yang sudah terbit akan tampil di sini.');
              }
              return Column(children: [
                for (final m in list) _card(context, m),
              ]);
            },
          ),
        ],
      );

  Widget _card(BuildContext c, Mading m) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: kSurface,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(kRCard),
              side: const BorderSide(color: kLine)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => go(c, MadingDetail(mading: m)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if ((m.imageUrl ?? '').isNotEmpty)
                Stack(children: [
                  FotoBox(m.imageUrl,
                      width: double.infinity,
                      height: 132,
                      radius: 0,
                      fallback: Icons.campaign_outlined),
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Pill(m.cat,
                        bg: kSurface.withValues(alpha: .92), fg: kPrimary),
                  ),
                  if (m.pinned)
                    const Positioned(
                      top: 10,
                      right: 10,
                      child: Pill('Penting', bg: kAmberBg, fg: kAmber),
                    ),
                ]),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if ((m.imageUrl ?? '').isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(children: [
                            Pill(m.cat),
                            const Spacer(),
                            if (m.pinned)
                              const Pill('Penting', bg: kAmberBg, fg: kAmber),
                          ]),
                        ),
                      Text(m.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              height: 1.3)),
                      const SizedBox(height: 4),
                      Text(m.body,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: kMuted, fontSize: 11.5, height: 1.45)),
                      const SizedBox(height: 8),
                      Row(children: [
                        const Icon(Icons.person_outline_rounded,
                            size: 13, color: kMuted),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text('${m.by} · ${fmtRelative(m.createdAt)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: kMuted, fontSize: 10.5)),
                        ),
                        if (m.attachmentUrl != null)
                          const Icon(Icons.attach_file_rounded,
                              size: 14, color: kMuted),
                        const SizedBox(width: 6),
                        Pill.status(m.status),
                      ]),
                    ]),
              ),
            ]),
          ),
        ),
      );
}

class MadingDetail extends StatelessWidget {
  final Mading mading;
  const MadingDetail({super.key, required this.mading});

  @override
  Widget build(BuildContext c) => AppPage('Detail posting', [
        Card2(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Emoji(mading.emoji, size: 46),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(mading.title,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 16)),
                      Text('${mading.by} · ${fmtDateTime(mading.createdAt)}',
                          style:
                              const TextStyle(color: kMuted, fontSize: 11)),
                    ]),
              ),
              Pill.status(mading.status),
            ]),
            if (mading.imageUrl != null) ...[
              const SizedBox(height: 12),
              FotoBox(mading.imageUrl,
                  height: 190, width: double.infinity, radius: 14),
            ],
            const SizedBox(height: 12),
            Text(mading.body, style: const TextStyle(height: 1.5)),
            if (mading.attachmentUrl != null) ...[
              const SizedBox(height: 10),
              Card2(
                padding: const EdgeInsets.all(12),
                onTap: () => launchUrl(Uri.parse(mading.attachmentUrl!),
                    mode: LaunchMode.externalApplication),
                child: Row(children: [
                  const Emoji('📎', size: 34),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(mading.attachmentName ?? 'Lampiran',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600)),
                          const Text('Ketuk untuk membuka lampiran',
                              style:
                                  TextStyle(color: kMuted, fontSize: 11)),
                        ]),
                  ),
                  const Icon(Icons.open_in_new, size: 18, color: kMuted),
                ]),
              ),
            ],
            const SizedBox(height: 10),
            Row(children: [
              Pill(mading.cat),
              const SizedBox(width: 6),
              Pill('Target: ${mading.targetType == 'Semua' ? 'Semua' : '${mading.targetType} ${mading.targetValue}'}',
                  bg: kBg, fg: kMuted),
            ]),
            if (mading.rejectReason != null) ...[
              const SizedBox(height: 10),
              Text('Alasan penolakan: ${mading.rejectReason}',
                  style: const TextStyle(color: kRed, fontSize: 12)),
            ],
          ]),
        ),
        if (Session.isAdmin) ...[
          const H('Tindakan admin'),
          Row(children: [
            Expanded(
              child: Btn('Terbitkan', mading.status == 'Terbit'
                  ? null
                  : () async {
                      await FirebaseService.i.decideMading(
                          m: mading, approve: true);
                      if (c.mounted) Navigator.pop(c);
                    }),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Btn('Tolak', () async {
                final reason = await _askReason(c);
                if (reason == null) return;
                await FirebaseService.i.decideMading(
                    m: mading, approve: false, reason: reason);
                if (c.mounted) Navigator.pop(c);
              }, outlined: true),
            ),
          ]),
          Btn(
              mading.pinned ? 'Lepas sematan' : 'Sematkan di atas',
              () async {
            await FirebaseService.i.setMadingPinned(mading.id, !mading.pinned);
            if (c.mounted) Navigator.pop(c);
          }, outlined: true),
          Btn('Hapus posting', () async {
            await FirebaseService.i.deleteMading(mading.id);
            if (c.mounted) Navigator.pop(c);
          }, outlined: true),
        ],
      ]);

  Future<String?> _askReason(BuildContext c) async {
    final ctrl = TextEditingController();
    return showDialog<String>(
      context: c,
      builder: (c) => AlertDialog(
        title: const Text('Alasan penolakan'),
        content: TextField(
            controller: ctrl,
            maxLines: 3,
            decoration: const InputDecoration(hintText: 'Tulis alasan...')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(c, ctrl.text.trim()),
              child: const Text('Tolak')),
        ],
      ),
    );
  }
}

class MadingForm extends StatefulWidget {
  const MadingForm({super.key});
  @override
  State<MadingForm> createState() => _MadingFormState();
}

class _MadingFormState extends State<MadingForm> {
  final title = TextEditingController();
  final body = TextEditingController();
  String cat = 'Pengumuman';
  String emoji = '📌';
  String targetType = 'Semua';
  String? targetValue;
  String? imageUrl;
  String? attachmentUrl;
  String? attachmentName;
  bool uploadingFile = false;
  bool busy = false;

  static const _emojis = ['📌', '📣', '📚', '🏆', '📅', '⚠️', '🎉'];

  @override
  Widget build(BuildContext c) => AppPage('Buat posting', [
        Field('Judul', controller: title),
        Field('Isi pengumuman', controller: body, maxLines: 6),
        const SizedBox(height: 4),
        const Text('Kategori',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
        const SizedBox(height: 6),
        Chips(kategoriMadingList, kategoriMadingList.indexOf(cat),
            (i) => setState(() => cat = kategoriMadingList[i])),
        const SizedBox(height: 6),
        const Text('Ikon',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
        const SizedBox(height: 6),
        Wrap(spacing: 6, children: [
          for (final e in _emojis)
            GestureDetector(
              onTap: () => setState(() => emoji = e),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                    color: emoji == e ? kSoft : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: emoji == e ? kPrimary : const Color(0xFFE6E3F5))),
                child: Text(e, style: const TextStyle(fontSize: 18)),
              ),
            ),
        ]),
        const SizedBox(height: 12),
        const Text('Target pembaca',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
        const SizedBox(height: 6),
        Chips(['Semua', 'Kelas', 'Role'], ['Semua', 'Kelas', 'Role'].indexOf(targetType),
            (i) => setState(() {
                  targetType = ['Semua', 'Kelas', 'Role'][i];
                  targetValue = null;
                })),
        if (targetType == 'Kelas')
          StreamBuilder<List<SchoolClass>>(
            stream: FirebaseService.i.classesStream(),
            builder: (c, snap) {
              final items = (snap.data ?? []).map((e) => e.nama).toList();
              return DropdownButtonFormField<String>(
                initialValue: targetValue,
                decoration: const InputDecoration(labelText: 'Pilih kelas'),
                items: [
                  for (final k in items)
                    DropdownMenuItem(value: k, child: Text(k)),
                ],
                onChanged: (v) => setState(() => targetValue = v),
              );
            },
          ),
        if (targetType == 'Role')
          DropdownButtonFormField<String>(
            initialValue: targetValue,
            decoration: const InputDecoration(labelText: 'Pilih role'),
            items: [
              for (final r in [Role.siswa, Role.guru, Role.wali])
                DropdownMenuItem(value: r.name, child: Text(roleLabel(r))),
            ],
            onChanged: (v) => setState(() => targetValue = v),
          ),
        const SizedBox(height: 10),
        const Text('Gambar (opsional)',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
        const SizedBox(height: 6),
        PhotoPicker(
          folder: 'mading',
          onChanged: (url) => setState(() => imageUrl = url),
        ),
        const SizedBox(height: 12),
        const Text('Lampiran file (opsional · maks 5 MB)',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
        const SizedBox(height: 6),
        if (uploadingFile)
          const Card2(
            padding: EdgeInsets.all(12),
            child: Row(children: [
              SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2)),
              SizedBox(width: 12),
              Text('Mengunggah lampiran…'),
            ]),
          )
        else if (attachmentUrl != null)
          Card2(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              const Emoji('📎', size: 34),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(attachmentName ?? 'Lampiran',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              const TextStyle(fontWeight: FontWeight.w600)),
                      Text('Terlampir',
                          style:
                              const TextStyle(color: kMuted, fontSize: 11)),
                    ]),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, size: 20),
                onPressed: () => setState(() {
                  attachmentUrl = null;
                  attachmentName = null;
                }),
              ),
            ]),
          )
        else
          OutlinedButton.icon(
            onPressed: _pickLampiran,
            icon: const Icon(Icons.attach_file),
            label: const Text('Tambah lampiran (PDF/dokumen)'),
          ),
        const SizedBox(height: 12),
        Card2(
          color: kYellowBg,
          child: Text(
            Session.isAdmin
                ? 'Posting admin langsung terbit dan mengirim notifikasi.'
                : 'Posting Anda akan masuk antrean persetujuan admin sebelum terbit.',
            style: const TextStyle(fontSize: 12, color: kAmber),
          ),
        ),
        Btn(busy ? 'Menyimpan...' : 'Kirim posting', busy ? null : _submit),
      ]);

  /// Unggah lampiran (PDF/dokumen) ke storage — PRD F1 & §10 (maks 5 MB).
  Future<void> _pickLampiran() async {
    final files = await FilePicker.pickFiles();
    if (files.isEmpty) return;
    final f = files.first;
    final size = f.lengthSync() ?? await f.length() ?? 0;
    if (size > 5 * 1024 * 1024) {
      if (mounted) toast(context, 'Lampiran maksimal 5 MB');
      return;
    }
    setState(() => uploadingFile = true);
    try {
      final bytes = await f.readAsBytes();
      final url = await FirebaseService.i.uploadImage(
        folder: 'lampiran',
        filename: f.name,
        bytes: bytes,
      );
      if (!mounted) return;
      if (url == null) {
        toast(context, 'Gagal mengunggah lampiran');
        return;
      }
      setState(() {
        attachmentUrl = url;
        attachmentName = f.name;
      });
    } catch (e) {
      if (mounted) toast(context, 'Gagal: $e');
    } finally {
      if (mounted) setState(() => uploadingFile = false);
    }
  }

  Future<void> _submit() async {
    if (title.text.trim().isEmpty || body.text.trim().isEmpty) {
      toast(context, 'Judul dan isi wajib diisi');
      return;
    }
    if (targetType != 'Semua' && (targetValue ?? '').isEmpty) {
      toast(context, 'Pilih target pembaca');
      return;
    }
    setState(() => busy = true);
    try {
      await FirebaseService.i.createMading(Mading(
        id: '',
        title: title.text.trim(),
        body: body.text.trim(),
        cat: cat,
        emoji: emoji,
        targetType: targetType,
        targetValue: targetValue ?? '',
        imageUrl: imageUrl,
        attachmentUrl: attachmentUrl,
        attachmentName: attachmentName,
        status: Session.isAdmin ? 'Terbit' : 'Menunggu',
        by: Session.name,
        ownerUid: Session.uid ?? '',
        createdAt: DateTime.now(),
        publishedAt: Session.isAdmin ? DateTime.now() : null,
      ));
      if (!mounted) return;
      Navigator.pop(context);
      toast(context, Session.isAdmin
          ? 'Posting terbit'
          : 'Terkirim, menunggu persetujuan admin');
    } catch (e) {
      if (mounted) toast(context, 'Gagal: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}
