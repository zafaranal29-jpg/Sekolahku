import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:sekolahku/core/galat.dart';
import 'package:sekolahku/core/theme.dart';
import 'package:sekolahku/core/validasi.dart';
import 'package:sekolahku/models/content.dart';
import 'package:sekolahku/models/role.dart';
import 'package:sekolahku/models/session.dart';
import 'package:sekolahku/services/firebase_service.dart';
import 'package:sekolahku/views/notif/notif_screen.dart';
import 'package:sekolahku/widgets/confirm.dart';
import 'package:sekolahku/widgets/photo_picker.dart';
import 'package:sekolahku/widgets/skeleton.dart';
import 'package:sekolahku/widgets/widgets.dart';
import 'package:sekolahku/models/academic.dart';

/// Mading & pengumuman (PRD F1).
///
/// Alur: buat → (selain admin) Menunggu Persetujuan → admin Terbit/Ditolak.
/// Tampilan mengikuti design system Stitch SekolahKu: kartu putih dengan
/// badge ikon di kiri judul, foto (kalau ada), isi ringkas, lalu baris chip
/// kategori + target + status.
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
            const ['Semua', ...kategoriMadingList],
            const ['Semua', ...kategoriMadingList].indexOf(cat),
            (i) =>
                setState(() => cat = const ['Semua', ...kategoriMadingList][i]),
          ),
          // Saklar antrean — cuma buat admin & guru/wali kelas.
          if (Session.isAdmin || Session.isGuru)
            Card2(
              padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
              child: Row(children: [
                const IconTile(Icons.inbox_rounded, size: 38),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Antrean persetujuan',
                            style: TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 13)),
                        SizedBox(height: 2),
                        Text('Lihat posting yang menunggu di-acc',
                            style: TextStyle(color: kMuted, fontSize: 11)),
                      ]),
                ),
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
              if (snap.hasError) {
                return GalatMuatan.dari(snap.error);
              }
              if (!snap.hasData) {
                return const TundaGalat(
                    child: Shimmer(
                  child: Column(children: [
                    SkeletonFeedCard(),
                    SkeletonFeedCard(imageHeight: 96),
                  ]),
                ));
              }
              final me = Session.user;
              final all = snap.data ?? const <Mading>[];
              final list = all.where((m) {
                final catOk = cat == 'Semua' || m.cat == cat;
                if (!catOk) return false;
                if (antrean) {
                  return m.status == 'Menunggu' &&
                      (Session.isAdmin ||
                          (Session.isWaliKelas &&
                              m.targetValue == Session.waliKelas));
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

  /// Kartu mading gaya Stitch: badge ikon di kiri judul, foto (kalau ada),
  /// isi ringkas, baris bawah chip kategori + target + status.
  Widget _card(BuildContext c, Mading m) {
    final hasImg = (m.imageUrl ?? '').isNotEmpty;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: kSurface,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(kRCard),
            side: const BorderSide(color: kLine)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => go(c, MadingDetail(mading: m)),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Header: badge ikon + judul + meta, tombol semat di kanan atas.
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
              child:
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Emoji(m.emoji, size: 46),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(m.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                                height: 1.3)),
                        const SizedBox(height: 3),
                        Text('${m.by} · ${fmtRelative(m.createdAt)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                const TextStyle(color: kMuted, fontSize: 11)),
                      ]),
                ),
                if (m.pinned) ...[
                  const SizedBox(width: 8),
                  Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: kYellowBg,
                        borderRadius: BorderRadius.circular(11)),
                    child: const Icon(Icons.push_pin_rounded,
                        size: 17, color: kAmber),
                  ),
                ],
              ]),
            ),
            if (hasImg)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: FotoBox(m.imageUrl,
                    width: double.infinity,
                    height: 148,
                    radius: 12,
                    fallback: Icons.campaign_outlined),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m.body,
                        maxLines: hasImg ? 2 : 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: kMuted, fontSize: 12, height: 1.45)),
                    const SizedBox(height: 12),
                    Row(children: [
                      Pill(m.cat, bg: kSoft, fg: kPrimary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          // "Semua" dulu tampil sebagai teks polos di antara dua
                          // chip, sehingga baris tag terlihat bolong.
                          child: _targetLabel(m) == 'Semua'
                              ? const Pill('Semua')
                              : Text(_targetLabel(m),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      color: kMuted, fontSize: 11)),
                        ),
                      ),
                      if ((m.attachmentUrl ?? '').isNotEmpty) ...[
                        const Icon(Icons.attach_file_rounded,
                            size: 14, color: kMuted),
                        const SizedBox(width: 6),
                      ],
                      Pill.status(m.status),
                    ]),
                  ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Label target pembaca yang ringkas: "Semua" atau "Kelas VII A".
String _targetLabel(Mading m) =>
    (m.targetType == 'Semua' || m.targetValue.isEmpty)
        ? 'Semua'
        : '${m.targetType} ${m.targetValue}';

class MadingDetail extends StatelessWidget {
  final Mading mading;
  const MadingDetail({super.key, required this.mading});

  @override
  Widget build(BuildContext c) => AppPage('Detail posting', [
        Card2(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Emoji(mading.emoji, size: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(mading.title,
                          style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15.5,
                              height: 1.3)),
                      const SizedBox(height: 3),
                      Text('${mading.by} · ${fmtDateTime(mading.createdAt)}',
                          style: const TextStyle(color: kMuted, fontSize: 11)),
                    ]),
              ),
              const SizedBox(width: 8),
              Pill.status(mading.status),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Pill(mading.cat, bg: kSoft, fg: kPrimary),
              const SizedBox(width: 6),
              Flexible(
                child: Pill('Target: ${_targetLabel(mading)}',
                    bg: kField, fg: kMuted),
              ),
            ]),
            if ((mading.imageUrl ?? '').isNotEmpty) ...[
              const SizedBox(height: 12),
              FotoBox(mading.imageUrl,
                  height: 200,
                  width: double.infinity,
                  radius: 14,
                  fallback: Icons.campaign_outlined),
            ],
            const SizedBox(height: 12),
            Text(mading.body,
                style: const TextStyle(height: 1.55, fontSize: 13.5)),
            if ((mading.attachmentUrl ?? '').isNotEmpty) ...[
              const SizedBox(height: 12),
              Card2(
                padding: const EdgeInsets.all(12),
                onTap: () => launchUrl(Uri.parse(mading.attachmentUrl!),
                    mode: LaunchMode.externalApplication),
                child: Row(children: [
                  const IconTile(Icons.attach_file_rounded, size: 44),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(mading.attachmentName ?? 'Lampiran',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 13)),
                          const SizedBox(height: 2),
                          const Text('Ketuk untuk membuka lampiran',
                              style: TextStyle(color: kMuted, fontSize: 11)),
                        ]),
                  ),
                  const Icon(Icons.open_in_new, size: 18, color: kMuted),
                ]),
              ),
            ],
            if ((mading.rejectReason ?? '').isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('Alasan penolakan: ${mading.rejectReason}',
                  style: const TextStyle(color: kRed, fontSize: 12)),
            ],
          ]),
        ),
        if (Session.isAdmin) ...[
          const H('Tindakan admin'),
          Row(children: [
            Expanded(
              child: Btn(
                  'Terbitkan',
                  mading.status == 'Terbit'
                      ? null
                      : () async {
                          await FirebaseService.i
                              .decideMading(m: mading, approve: true);
                          if (c.mounted) Navigator.pop(c);
                        }),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Btn('Tolak', () async {
                final reason = await _askReason(c);
                if (reason == null) return;
                await FirebaseService.i
                    .decideMading(m: mading, approve: false, reason: reason);
                if (c.mounted) Navigator.pop(c);
              }, outlined: true),
            ),
          ]),
          Btn(mading.pinned ? 'Lepas sematan' : 'Sematkan di atas', () async {
            await FirebaseService.i.setMadingPinned(mading.id, !mading.pinned);
            if (c.mounted) Navigator.pop(c);
          }, outlined: true),
          Btn('Hapus posting', () async {
            // Posting + komentarnya hilang permanen — minta konfirmasi dulu.
            final ya = await konfirmasiHapus(c,
                judul: 'Hapus posting?',
                pesan:
                    '"${mading.title}" beserta komentarnya akan dihapus permanen.');
            if (!ya) return;
            await FirebaseService.i.deleteMading(mading.id);
            if (c.mounted) Navigator.pop(c);
            toast(c, 'Posting dihapus');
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
          TextButton(
              onPressed: () => Navigator.pop(c), child: const Text('Batal')),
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
  final _cJudul = Kolom('Judul');
  final _cIsi = Kolom('Isi pengumuman');
  final _cTarget = Kolom('Target pembaca');
  String cat = 'Pengumuman';
  String emoji = '📌';
  String targetType = 'Semua';
  String? targetValue;
  String? imageUrl;
  String? attachmentUrl;
  String? attachmentName;
  bool uploadingFile = false;
  bool busy = false;

  // Pilihan ikon posting. Nilainya tetap emoji (disimpan apa adanya di
  // Firestore), tapi ditampilkan sebagai ikon garis Material lewat
  // `iconForEmoji` — biar nggak ada emoji mentah di UI.
  static const _emojis = ['📌', '📣', '📚', '🏆', '📅', '⚠️', '📝'];

  @override
  Widget build(BuildContext c) => AppPage('Buat posting', [
        Card2(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Field('Judul', controller: title, kolom: _cJudul),
            Field('Isi pengumuman',
                controller: body, maxLines: 6, kolom: _cIsi),
          ]),
        ),
        _secTitle('Kategori'),
        Chips(kategoriMadingList, kategoriMadingList.indexOf(cat),
            (i) => setState(() => cat = kategoriMadingList[i])),
        const SizedBox(height: 16),
        _secTitle('Ikon'),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final e in _emojis)
            GestureDetector(
              onTap: () => setState(() => emoji = e),
              child: Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: emoji == e ? kPrimary : kSurface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: emoji == e ? kPrimary : kLine, width: 1.2)),
                child: Icon(iconForEmoji(e) ?? Icons.circle_outlined,
                    size: 22, color: emoji == e ? Colors.white : kPrimary),
              ),
            ),
        ]),
        const SizedBox(height: 16),
        _secTitle('Target pembaca'),
        TandaKolom(
            kolom: _cTarget,
            child:
                Chips(const ['Semua', 'Kelas', 'Role'],
                    const ['Semua', 'Kelas', 'Role'].indexOf(targetType), (i) {
              setState(() {
                targetType = ['Semua', 'Kelas', 'Role'][i];
                targetValue = null;
              });
              _cTarget.bersih();
            })),
        const SizedBox(height: 10),
        if (targetType == 'Kelas')
          StreamBuilder<List<SchoolClass>>(
            stream: FirebaseService.i.classesStream(),
            builder: (c, snap) {
              if (snap.hasError) {
                return GalatMuatan.dari(snap.error);
              }
              final items = (snap.data ?? []).map((e) => e.nama).toList();
              return DropdownButtonFormField<String>(
                initialValue: targetValue,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Pilih kelas'),
                items: [
                  for (final k in items)
                    DropdownMenuItem(value: k, child: Text(k)),
                ],
                onChanged: (v) => setState(() {
                  targetValue = v;
                  _cTarget.bersih();
                }),
              );
            },
          ),
        if (targetType == 'Role')
          DropdownButtonFormField<String>(
            initialValue: targetValue,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Pilih role'),
            items: [
              for (final r in [Role.siswa, Role.guru, Role.wali])
                DropdownMenuItem(value: r.name, child: Text(roleLabel(r))),
            ],
            onChanged: (v) => setState(() {
                  targetValue = v;
                  _cTarget.bersih();
                }),
          ),
        const SizedBox(height: 16),
        _secTitle('Gambar (opsional)'),
        PhotoPicker(
          folder: 'mading',
          onChanged: (url) => setState(() => imageUrl = url),
        ),
        const SizedBox(height: 16),
        _secTitle('Lampiran file (opsional · maks 5 MB)'),
        if (uploadingFile)
          const Card2(
            padding: EdgeInsets.all(12),
            child: Row(children: [
              SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2)),
              SizedBox(width: 12),
              Text('Mengunggah lampiran...'),
            ]),
          )
        else if (attachmentUrl != null)
          Card2(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              const IconTile(Icons.attach_file_rounded, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(attachmentName ?? 'Lampiran',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 13)),
                      const SizedBox(height: 2),
                      const Text('Terlampir',
                          style: TextStyle(color: kMuted, fontSize: 11)),
                    ]),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, size: 20, color: kMuted),
                onPressed: () => setState(() {
                  attachmentUrl = null;
                  attachmentName = null;
                }),
              ),
            ]),
          )
        else
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _pickLampiran,
              icon: const Icon(Icons.attach_file_rounded, size: 18),
              label: const Text('Tambah lampiran (PDF/dokumen)'),
            ),
          ),
        const SizedBox(height: 14),
        Card2(
          color: kYellowBg,
          child: Row(children: [
            const Icon(Icons.info_outline_rounded, size: 18, color: kAmber),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                Session.isAdmin
                    ? 'Posting admin langsung terbit dan mengirim notifikasi.'
                    : 'Posting Anda akan masuk antrean persetujuan admin sebelum terbit.',
                style: const TextStyle(fontSize: 12, color: kAmber),
              ),
            ),
          ]),
        ),
        Btn(busy ? 'Menyimpan...' : 'Kirim posting', busy ? null : _submit),
      ]);

  /// Judul bagian form (Kategori, Ikon, Gambar, Lampiran, dst.).
  Widget _secTitle(String t) => Padding(
        padding: const EdgeInsets.only(top: 2, bottom: 8),
        child: Text(t,
            style:
                const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
      );

  /// Unggah lampiran (PDF/dokumen) ke storage — PRD F1 & §10 (maks 5 MB).
  ///
  /// `FirebaseService.uploadImage` meneruskan ke `StorageService`
  /// (Supabase bucket `foto`) dan hasilnya (URL publik) disimpan ke
  /// `attachmentUrl` → ikut tersimpan ke Firestore saat `_submit`.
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
      if (mounted) toast(context, pesanGalat(e));
    } finally {
      if (mounted) setState(() => uploadingFile = false);
    }
  }

  Future<void> _submit() async {
    final salah = periksa({
      _cJudul: salahWajib(title.text, 'Judul', min: 3),
      _cIsi: salahWajib(body.text, 'Isi pengumuman', min: 10),
      _cTarget: targetType != 'Semua' && (targetValue ?? '').isEmpty
          ? 'Pilih kelas / role tujuan'
          : null,
    });
    if (!salah.cocok) {
      toast(context, salah.pesan);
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
      toast(
          context,
          Session.isAdmin
              ? 'Posting terbit'
              : 'Terkirim, menunggu persetujuan admin');
    } catch (e) {
      if (mounted) toast(context, pesanGalat(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}
