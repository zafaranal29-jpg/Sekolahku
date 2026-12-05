import 'package:flutter/material.dart';

import 'package:sekolahku/core/theme.dart';
import 'package:sekolahku/core/validasi.dart';
import 'package:sekolahku/models/content.dart';
import 'package:sekolahku/models/role.dart';
import 'package:sekolahku/models/session.dart';
import 'package:sekolahku/services/firebase_service.dart';
import 'package:sekolahku/views/notif/notif_screen.dart';
import 'package:sekolahku/widgets/confirm.dart';
import 'package:sekolahku/widgets/skeleton.dart';
import 'package:sekolahku/widgets/widgets.dart';
import 'package:sekolahku/views/home/wali_child.dart';

/// Kalender agenda (PRD F2).
///
/// Sumber agenda: admin (event sekolah) dan wali kelas (akademik kelasnya).
/// Booking yang disetujui otomatis ikut tampil.
class KalenderScreen extends StatefulWidget {
  const KalenderScreen({super.key});
  @override
  State<KalenderScreen> createState() => _KalenderScreenState();
}

class _KalenderScreenState extends State<KalenderScreen> {
  late DateTime month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime? selected;
  String jenis = 'Semua';

  @override
  Widget build(BuildContext c) {
    if (Session.isWali) {
      // Agenda disaring per kelas anak yang sedang dilihat.
      return WaliChildScope(
        title: 'Kalender',
        builder: (c, nis, nama, kelas) => _page(c),
      );
    }
    return _page(c);
  }

  Widget _page(BuildContext c) => AppPage.named(
        'Kalender',
        action: const NotifBell(),
        fab: (Session.isAdmin || Session.isWaliKelas)
            ? fabAdd(() => go(c, const AgendaForm()))
            : null,
        children: [
          Card2(
            child: Column(children: [
              Row(children: [
                IconButton(
                  tooltip: 'Bulan sebelumnya',
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => setState(
                      () => month = DateTime(month.year, month.month - 1)),
                ),
                Expanded(
                  child: Center(
                    child: Text('${bulan[month.month - 1]} ${month.year}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15)),
                  ),
                ),
                IconButton(
                  tooltip: 'Bulan berikutnya',
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () => setState(
                      () => month = DateTime(month.year, month.month + 1)),
                ),
              ]),
              Row(children: [
                for (final d in hariSingkat)
                  Expanded(
                    child: Center(
                      child: Text(d,
                          style: const TextStyle(color: kMuted, fontSize: 11)),
                    ),
                  ),
              ]),
              const SizedBox(height: 4),
              StreamBuilder<List<AgendaEvent>>(
                stream: FirebaseService.i.agendasStream(),
                builder: (c, snap) {
                  if (snap.hasError) {
                    return GalatMuatan.dari(snap.error);
                  }
                  final all = snap.data ?? const <AgendaEvent>[];
                  final visible = all.where(_visible).toList();
                  return _MonthGrid(
                    month: month,
                    selected: selected,
                    events: visible,
                    onSelect: (d) => setState(() => selected = d),
                  );
                },
              ),
            ]),
          ),
          const SizedBox(height: 6),
          Chips(
              ['Semua', ...jenisAgendaList],
              ['Semua', ...jenisAgendaList].indexOf(jenis),
              (i) => setState(() => jenis = ['Semua', ...jenisAgendaList][i])),
          StreamBuilder<List<AgendaEvent>>(
            stream: FirebaseService.i.agendasStream(),
            builder: (c, snap) {
              if (snap.hasError) {
                return GalatMuatan.dari(snap.error);
              }
              if (!snap.hasData) {
                return const TundaGalat(
                    child: Shimmer(child: SkeletonList(count: 4)));
              }
              final list = (snap.data ?? [])
                  .where(_visible)
                  .where((a) =>
                      selected == null ||
                      (a.date.year == selected!.year &&
                          a.date.month == selected!.month &&
                          a.date.day == selected!.day))
                  .toList();
              if (list.isEmpty) {
                return const EmptyState('📅', 'Tidak ada agenda',
                    sub: 'Pilih tanggal lain atau ubah filter jenis agenda.');
              }
              return Column(children: [
                for (final a in list) _agendaCard(c, a),
              ]);
            },
          ),
        ],
      );

  bool _visible(AgendaEvent a) {
    if (jenis != 'Semua' && a.jenis != jenis) return false;
    // Siswa & wali hanya melihat agenda kelasnya + agenda umum.
    if (Session.isSiswa || Session.isWali) {
      final kelas = Session.isSiswa ? Session.kelas : Session.activeChildKelas;
      return a.kelas == null || a.kelas == kelas;
    }
    if (Session.isWaliKelas) {
      return a.kelas == null ||
          a.kelas == Session.waliKelas ||
          a.source == 'admin';
    }
    return true;
  }

  Widget _agendaCard(BuildContext c, AgendaEvent a) => Card2(
        padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          DateBadge(a.date, bg: kSoft, fg: kPrimary),
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(a.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 13.5)),
              if (a.desc.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(a.desc,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: kMuted, fontSize: 11.5, height: 1.4)),
              ],
              const SizedBox(height: 6),
              Row(children: [
                const Icon(Icons.schedule_rounded, size: 12, color: kMuted),
                const SizedBox(width: 4),
                Text(fmtTime(a.date),
                    style: const TextStyle(color: kMuted, fontSize: 10.5)),
                const SizedBox(width: 8),
                Pill(a.jenis),
                if (a.kelas != null) ...[
                  const SizedBox(width: 5),
                  Pill(a.kelas!, bg: kBg, fg: kMuted),
                ],
              ]),
            ]),
          ),
          if (Session.isAdmin || a.ownerUid == Session.uid)
            IconButton(
              icon: const Icon(Icons.delete_outline, size: 18, color: kMuted),
              onPressed: () async {
                // Agenda yang terhapus tidak bisa dikembalikan — tanya dulu.
                final ya = await konfirmasiHapus(c,
                    judul: 'Hapus agenda?',
                    pesan:
                        '"${a.title}" akan dihapus dari kalender semua pengguna.');
                if (!ya) return;
                await FirebaseService.i.deleteAgenda(a.id);
                if (c.mounted) toast(c, 'Agenda dihapus');
              },
            ),
        ]),
      );
}

class _MonthGrid extends StatelessWidget {
  final DateTime month;
  final DateTime? selected;
  final List<AgendaEvent> events;
  final ValueChanged<DateTime> onSelect;

  const _MonthGrid({
    required this.month,
    required this.selected,
    required this.events,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext c) {
    final first = DateTime(month.year, month.month, 1);
    final days = DateTime(month.year, month.month + 1, 0).day;
    final offset = first.weekday - 1; // Senin = 0
    final cells = <Widget>[];
    for (var i = 0; i < offset; i++) {
      cells.add(const SizedBox(height: 40));
    }
    final today = DateTime.now();
    for (var d = 1; d <= days; d++) {
      final date = DateTime(month.year, month.month, d);
      final hasEvent = events.any((e) =>
          e.date.year == date.year &&
          e.date.month == date.month &&
          e.date.day == date.day);
      final isToday = today.year == date.year &&
          today.month == date.month &&
          today.day == date.day;
      final isSel = selected != null &&
          selected!.year == date.year &&
          selected!.month == date.month &&
          selected!.day == date.day;
      cells.add(GestureDetector(
        onTap: () => onSelect(date),
        child: Container(
          height: 40,
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: isSel ? kPrimary : (isToday ? kSoft : Colors.transparent),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text('$d',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight:
                        isSel || isToday ? FontWeight.w700 : FontWeight.w400,
                    color: isSel ? Colors.white : kInk)),
            if (hasEvent)
              Container(
                width: 4,
                height: 4,
                margin: const EdgeInsets.only(top: 2),
                decoration: BoxDecoration(
                    color: isSel ? Colors.white : kPrimary,
                    shape: BoxShape.circle),
              ),
          ]),
        ),
      ));
    }
    return GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1.1,
      children: cells,
    );
  }
}

class AgendaForm extends StatefulWidget {
  const AgendaForm({super.key});
  @override
  State<AgendaForm> createState() => _AgendaFormState();
}

class _AgendaFormState extends State<AgendaForm> {
  final title = TextEditingController();
  final desc = TextEditingController();
  final _cJudul = Kolom('Judul agenda');
  DateTime date = DateTime.now().add(const Duration(days: 1));
  String jenis = 'Akademik';
  String? kelas;

  @override
  Widget build(BuildContext c) => AppPage('Tambah agenda', [
        Field('Judul agenda', controller: title, kolom: _cJudul),
        Field('Keterangan', controller: desc, maxLines: 3),
        Card2(
          onTap: _pickDate,
          child: Row(children: [
            const IconTile(Icons.calendar_month_rounded, size: 44),
            const SizedBox(width: 12),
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
            const Icon(Icons.edit_outlined, size: 18, color: kMuted),
          ]),
        ),
        const SizedBox(height: 6),
        const Text('Jenis agenda',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
        const SizedBox(height: 6),
        Chips(jenisAgendaList, jenisAgendaList.indexOf(jenis),
            (i) => setState(() => jenis = jenisAgendaList[i])),
        if (Session.isWaliKelas) ...[
          const SizedBox(height: 6),
          Card2(
            child: Row(children: [
              const IconTile(Icons.meeting_room_outlined, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Khusus kelas',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      Text(kelas ?? 'Semua kelas (${Session.waliKelas})',
                          style: const TextStyle(color: kMuted, fontSize: 12)),
                    ]),
              ),
              Switch(
                value: kelas != null,
                activeThumbColor: kPrimary,
                onChanged: (v) =>
                    setState(() => kelas = v ? Session.waliKelas : null),
              ),
            ]),
          ),
        ],
        const SizedBox(height: 10),
        Btn('Simpan agenda', () async {
          final salah = periksa(
              {_cJudul: salahWajib(title.text, 'Judul agenda', min: 3)});
          if (!salah.cocok) {
            toast(c, salah.pesan);
            return;
          }
          await FirebaseService.i.addAgenda(AgendaEvent(
            id: '',
            title: title.text.trim(),
            desc: desc.text.trim(),
            emoji:
                jenis == 'Ujian' ? '📝' : (jenis == 'Akademik' ? '📚' : '🎉'),
            date: date,
            jenis: jenis,
            kelas: kelas,
            ownerUid: Session.uid ?? '',
            ownerName: Session.name,
            source: Session.isAdmin ? 'admin' : 'waliKelas',
          ));
          if (c.mounted) Navigator.pop(c);
        }),
      ]);

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (picked != null) {
      setState(() => date = DateTime(picked.year, picked.month, picked.day, 8));
    }
  }
}
