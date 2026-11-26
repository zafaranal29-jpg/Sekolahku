import 'package:flutter/material.dart';

import 'package:sekolahku/core/theme.dart';
import 'package:sekolahku/models/layanan.dart';
import 'package:sekolahku/models/session.dart';
import 'package:sekolahku/services/firebase_service.dart';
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
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text(
              'Sampaikan laporan atau aspirasi. Identitas Anda bisa disembunyikan (anonim).',
              style: TextStyle(color: kMuted, fontSize: 12),
            ),
          ),
        if (!isSender && !isResponder)
          const EmptyState('💬', 'Fitur ini untuk siswa, wali murid, admin, dan wali kelas.'),
        if (isSender || isResponder)
          StreamBuilder<List<Aspiration>>(
            stream: FirebaseService.i.aspirationsStream(
              mineUid: isSender ? Session.uid : null,
              waliKelasUid: (!isSender && Session.isWaliKelas) ? Session.uid : null,
            ),
            builder: (c, snap) {
              if (snap.hasError) {
                return const EmptyState('⚠️', 'Tidak bisa memuat aspirasi',
                    sub: 'Periksa izin akses atau coba lagi.');
              }
              if (!snap.hasData) return const LoadingBox();
              final list = snap.data ?? const <Aspiration>[];
              if (list.isEmpty) {
                return const EmptyState('💬', 'Belum ada aspirasi',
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

  Widget _card(BuildContext c, Aspiration a, bool canReply) => Card2(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Emoji(a.anon ? '🕵️' : '💬', size: 42),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a.displayBy,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(
                        '${a.kelas.isEmpty ? 'Umum' : a.kelas} · ${fmtRelative(a.createdAt)}',
                        style:
                            const TextStyle(color: kMuted, fontSize: 11)),
                  ]),
            ),
            Pill.status(a.status),
          ]),
          const SizedBox(height: 6),
          Text(a.body, style: const TextStyle(fontSize: 12)),
          if (a.reply != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                  color: kBg, borderRadius: BorderRadius.circular(12)),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tanggapan ${a.repliedBy ?? ''}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 11)),
                    Text(a.reply!, style: const TextStyle(fontSize: 12)),
                  ]),
            ),
          ],
          if (canReply && a.status != 'Selesai') ...[
            const SizedBox(height: 8),
            ActionChip(
              label: Text(a.reply == null ? 'Tanggapi' : 'Tandai selesai'),
              onPressed: () => _reply(c, a),
            ),
          ],
        ]),
      );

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
  bool anon = false;
  bool busy = false;

  @override
  Widget build(BuildContext c) => AppPage('Tulis aspirasi', [
        Field('Isi laporan / aspirasi', controller: body, maxLines: 5),
        Card2(
          child: Row(children: [
            const Emoji('🕵️', size: 42),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Kirim sebagai anonim',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    Text('Nama Anda tidak ditampilkan ke penanggap.',
                        style: TextStyle(color: kMuted, fontSize: 11)),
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
    if (body.text.trim().isEmpty) {
      toast(context, 'Isi aspirasi wajib diisi');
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
      if (mounted) toast(context, 'Gagal: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}
