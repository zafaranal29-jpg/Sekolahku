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

/// Lapor & aspirasi (PRD F4).
///
/// Pengirim: siswa & wali murid (opsi anonim). Penanggap: admin atau
/// wali kelas untuk siswa kelasnya.
class AspirasiScreen extends StatelessWidget {
  const AspirasiScreen({super.key});

  @override
  Widget build(BuildContext c) {
    final isSender = Session.isSiswa || Session.isWali;
    final isResponder = Session.isAdmin || Session.isWaliKelas;
    return AppPage(
      'Lapor & aspirasi',
      [
        if (isSender)
          _callout(Icons.info_outline_rounded,
              'Sampaikan laporan atau aspirasi. Identitas Anda bisa disembunyikan (anonim).'),
        if (!isSender && !isResponder)
          const _Empty(Icons.lock_outline_rounded,
              'Fitur ini untuk siswa, wali murid, admin, dan wali kelas.'),
        if (isSender || isResponder)
          StreamBuilder<List<Aspiration>>(
            stream: FirebaseService.i.aspirationsStream(
              mineUid: isSender ? Session.uid : null,
              waliKelasUid:
                  (!isSender && Session.isWaliKelas) ? Session.uid : null,
            ),
            builder: (c, snap) {
              if (snap.hasError) {
                return const _Empty(
                    Icons.warning_amber_rounded, 'Tidak bisa memuat aspirasi',
                    sub: 'Periksa izin akses atau coba lagi.');
              }
              if (!snap.hasData) {
                return const TundaGalat(
                    child: Shimmer(child: SkeletonList(count: 4)));
              }
              final list = snap.data ?? const <Aspiration>[];
              if (list.isEmpty) {
                return const _Empty(Icons.forum_outlined, 'Belum ada aspirasi',
                    sub: 'Aspirasi yang dikirim akan tampil di sini.');
              }
              return Column(children: [
                for (final a in list) _card(c, a, isResponder),
              ]);
            },
          ),
      ],
      fab: isSender ? fabAdd(() => go(c, const AspirasiForm())) : null,
    );
  }

  Widget _card(BuildContext c, Aspiration a, bool canReply) {
    final anon = a.anon;
    return Card2(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          IconTile(
            anon ? Icons.visibility_off_outlined : Icons.forum_outlined,
            bg: anon ? kSoft : kGreenBg,
            fg: anon ? kPrimary : kGreen,
          ),
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(a.displayBy,
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 13.5)),
              const SizedBox(height: 2),
              Text(
                  '${a.kelas.isEmpty ? 'Umum' : a.kelas} · ${fmtRelative(a.createdAt)}',
                  style: const TextStyle(color: kMuted, fontSize: 11)),
            ]),
          ),
          const SizedBox(width: 8),
          Pill.status(a.status),
        ]),
        if (a.body.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(a.body, style: const TextStyle(fontSize: 12.5, height: 1.5)),
        ],
        if (a.reply != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: kSoft, borderRadius: BorderRadius.circular(12)),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.reply_rounded, size: 14, color: kPrimary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text('Tanggapan ${a.repliedBy ?? ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 11.5,
                          color: kPrimary)),
                ),
              ]),
              const SizedBox(height: 4),
              Text(a.reply!,
                  style: const TextStyle(fontSize: 12, height: 1.45)),
            ]),
          ),
        ],
        if (canReply && a.status != 'Selesai') ...[
          const SizedBox(height: 10),
          _chip(a.reply == null ? 'Tanggapi' : 'Tandai selesai',
              () => _reply(c, a)),
        ],
      ]),
    );
  }

  Future<void> _reply(BuildContext c, Aspiration a) async {
    final ctrl = TextEditingController(text: a.reply ?? '');
    final res = await showDialog<String>(
      context: c,
      builder: (c) => AlertDialog(
        title: const Text('Tanggapan'),
        content: TextField(
            controller: ctrl,
            maxLines: 4,
            decoration: const InputDecoration(hintText: 'Tulis tanggapan')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c), child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(c, ctrl.text.trim()),
              child: const Text('Kirim')),
        ],
      ),
    );
    if (res == null || res.isEmpty) return;
    await FirebaseService.i
        .replyAspiration(a: a, reply: res, close: a.reply != null);
    if (c.mounted) toast(c, 'Tanggapan terkirim');
  }
}

class AspirasiForm extends StatefulWidget {
  const AspirasiForm({super.key});
  @override
  State<AspirasiForm> createState() => _AspirasiFormState();
}

class _AspirasiFormState extends State<AspirasiForm> {
  final body = TextEditingController();
  final _cIsi = Kolom('Isi aspirasi');
  bool anon = false;
  bool busy = false;

  @override
  Widget build(BuildContext c) => AppPage('Tulis aspirasi', [
        Field('Isi laporan / aspirasi',
            controller: body,
            maxLines: 5,
            icon: Icons.edit_note_rounded,
            kolom: _cIsi),
        Card2(
          child: Row(children: [
            IconTile(
                anon ? Icons.visibility_off_outlined : Icons.forum_outlined,
                bg: kSoft,
                fg: kPrimary),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Kirim sebagai anonim',
                        style: TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 13.5)),
                    SizedBox(height: 2),
                    Text('Nama Anda tidak ditampilkan ke penanggap.',
                        style: TextStyle(color: kMuted, fontSize: 11.5)),
                  ]),
            ),
            Switch(
              value: anon,
              activeThumbColor: kPrimary,
              onChanged: (v) => setState(() => anon = v),
            ),
          ]),
        ),
        const SizedBox(height: 8),
        Btn(busy ? 'Mengirim...' : 'Kirim', busy ? null : _save),
      ]);

  Future<void> _save() async {
    final salah = periksa({_cIsi: salahWajib(body.text, 'Isi aspirasi', min: 10)});
    if (!salah.cocok) {
      toast(context, salah.pesan);
      return;
    }
    setState(() => busy = true);
    try {
      await FirebaseService.i.createAspiration(Aspiration(
        id: '',
        body: body.text.trim(),
        anon: anon,
        by: Session.name,
        ownerUid: Session.uid ?? '',
        kelas: Session.kelas ?? Session.activeChildKelas ?? '',
        createdAt: DateTime.now(),
      ));
      if (!mounted) return;
      Navigator.pop(context);
      toast(context, 'Aspirasi terkirim');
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

/// Chip aksi (Tanggapi / Tandai selesai), gaya selaras komponen Chips.
Widget _chip(String label, VoidCallback onTap) => ChoiceChip(
      label: Text(label),
      selected: false,
      showCheckmark: false,
      backgroundColor: kSurface,
      selectedColor: kPrimary,
      side: const BorderSide(color: kLine),
      labelStyle: const TextStyle(
          color: kPrimary, fontWeight: FontWeight.w700, fontSize: 11.5),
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
