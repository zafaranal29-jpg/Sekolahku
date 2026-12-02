import 'package:flutter/material.dart';

import 'package:sekolahku/core/theme.dart';
import 'package:sekolahku/models/academic.dart';
import 'package:sekolahku/models/content.dart';
import 'package:sekolahku/models/koperasi.dart';
import 'package:sekolahku/models/role.dart';
import 'package:sekolahku/models/session.dart';
import 'package:sekolahku/models/user.dart';
import 'package:sekolahku/services/firebase_service.dart';
import 'package:sekolahku/views/admin/pengguna_screen.dart';
import 'package:sekolahku/views/admin/persetujuan_screen.dart';
import 'package:sekolahku/views/akademik/absen_screen.dart';
import 'package:sekolahku/views/akademik/catatan_screen.dart';
import 'package:sekolahku/views/akademik/nilai_screen.dart';
import 'package:sekolahku/views/booking/booking_screen.dart';
import 'package:sekolahku/views/kalender/kalender_screen.dart';
import 'package:sekolahku/views/koperasi/koperasi_screen.dart';
import 'package:sekolahku/views/layanan/layanan_screen.dart';
import 'package:sekolahku/views/layanan/aspirasi_screen.dart';
import 'package:sekolahku/views/layanan/lost_found_screen.dart';
import 'package:sekolahku/views/layanan/pengaduan_screen.dart';
import 'package:sekolahku/views/mading/mading_screen.dart';
import 'package:sekolahku/views/notif/notif_screen.dart';
import 'package:sekolahku/widgets/widgets.dart';

/// Satu tab pada bilah navigasi bawah.
class _Tab {
  final String label;
  final IconData icon, active;
  final Widget page;
  const _Tab(this.label, this.icon, this.active, this.page);
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

/// Shell utama semua role.
///
/// Navigasi mengikuti desain Stitch: 6 tab datar berikon garis, tab aktif
/// diberi pil lembut. Isi tab menyesuaikan role, tetapi kerangkanya sama.
class _HomeShellState extends State<HomeShell> {
  int tab = 0;

  @override
  void initState() {
    super.initState();
    // Dukungan tautan langsung: /?tab=3#/home membuka tab tertentu
    // (dipakai untuk uji tampilan & deep link dari notifikasi).
    final t = int.tryParse(Uri.base.queryParameters['tab'] ?? '');
    if (t != null && t >= 0) tab = t;
  }

  List<_Tab> get _tabs {
    const beranda = _Tab('Beranda', Icons.home_outlined, Icons.home_rounded, _Beranda());
    const mading = _Tab('Mading', Icons.campaign_outlined, Icons.campaign_rounded, MadingScreen());
    const kalender = _Tab('Kalender', Icons.calendar_month_outlined, Icons.calendar_month_rounded, KalenderScreen());
    const layanan = _Tab('Layanan', Icons.support_agent_outlined, Icons.support_agent_rounded, LayananScreen());
    const koperasi = _Tab('Koperasi', Icons.storefront_outlined, Icons.storefront_rounded, KoperasiScreen());

    if (Session.isKoperasi) {
      return const [
        beranda,
        _Tab('Belanja', Icons.shopping_bag_outlined, Icons.shopping_bag_rounded, KoperasiScreen(initialTab: 0)),
        _Tab('Pesanan', Icons.receipt_long_outlined, Icons.receipt_long_rounded, KoperasiScreen(initialTab: 1)),
        _Tab('Kelola', Icons.inventory_2_outlined, Icons.inventory_2_rounded, KoperasiScreen(initialTab: 2)),
        _Tab('Rekap', Icons.bar_chart_outlined, Icons.bar_chart_rounded, KoperasiScreen(initialTab: 3)),
        mading,
      ];
    }
    if (Session.isAdmin) {
      return const [
        beranda,
        mading,
        kalender,
        _Tab('Manajemen', Icons.groups_outlined, Icons.groups_rounded, PenggunaScreen()),
        layanan,
        koperasi,
      ];
    }
    return const [
      beranda,
      mading,
      kalender,
      _Tab('Akademik', Icons.school_outlined, Icons.school_rounded, NilaiScreen()),
      layanan,
      koperasi,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final tabs = _tabs;
    final index = tab.clamp(0, tabs.length - 1);
    return Scaffold(
      backgroundColor: kBg,
      body: IndexedStack(index: index, children: [for (final t in tabs) t.page]),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: kSurface,
          border: Border(top: BorderSide(color: kLine)),
        ),
        child: SafeArea(
          top: false,
          child: NavigationBarTheme(
            data: NavigationBarThemeData(
              height: 66,
              backgroundColor: kSurface,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              indicatorColor: kSoft,
              indicatorShape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(kRPill)),
              labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
                  fontSize: 10.5,
                  fontWeight: s.contains(WidgetState.selected)
                      ? FontWeight.w800
                      : FontWeight.w600,
                  color: s.contains(WidgetState.selected) ? kPrimary : kMuted)),
              iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
                  size: 22,
                  color: s.contains(WidgetState.selected) ? kPrimary : kMuted)),
            ),
            child: NavigationBar(
              selectedIndex: index,
              onDestinationSelected: (i) => setState(() => tab = i),
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              destinations: [
                for (final t in tabs)
                  NavigationDestination(
                      icon: Icon(t.icon),
                      selectedIcon: Icon(t.active),
                      label: t.label),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// =====================================================================
// BERANDA
// =====================================================================

class _Beranda extends StatelessWidget {
  const _Beranda();

  @override
  Widget build(BuildContext c) => switch (Session.role) {
        Role.siswa => const _SiswaHome(),
        Role.guru => const _GuruHome(),
        Role.wali => const _WaliHome(),
        Role.admin => const _AdminHome(),
        Role.koperasi => const _KoperasiHome(),
      };
}

class _HomeHeader extends StatelessWidget {
  final String sub;
  final Widget? ring;
  const _HomeHeader({required this.sub, this.ring});

  String get _sapaan {
    final h = DateTime.now().hour;
    if (h < 11) return 'Selamat pagi,';
    if (h < 15) return 'Selamat siang,';
    if (h < 18) return 'Selamat sore,';
    return 'Selamat malam,';
  }

  @override
  Widget build(BuildContext c) {
    final initial = Session.name.isEmpty
        ? '?'
        : Session.name.trim().characters.first.toUpperCase();
    return GCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .16),
                borderRadius: BorderRadius.circular(15)),
            child: Text(initial,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_sapaan,
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 11.5)),
                  const SizedBox(height: 1),
                  Text(Session.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17.5,
                          fontWeight: FontWeight.w800)),
                ]),
          ),
          if (ring != null) ...[const SizedBox(width: 6), ring!],
        ]),
        const SizedBox(height: 10),
        Text(sub,
            style: const TextStyle(
                color: Colors.white70, fontSize: 11.5, height: 1.45)),
        const SizedBox(height: 10),
        Wrap(spacing: 6, runSpacing: 6, children: [
          Pill(roleLabel(Session.role), bg: Colors.white24, fg: Colors.white),
          if (Session.isWaliKelas)
            Pill('Wali kelas ${Session.waliKelas}',
                bg: Colors.white24, fg: Colors.white),
          if (Session.isKetua)
            Pill(Session.user!.jabatan!.label,
                bg: Colors.white24, fg: Colors.white),
          if (Session.isSiswa && (Session.kelas ?? '').isNotEmpty)
            Pill('Kelas ${Session.kelas}', bg: Colors.white24, fg: Colors.white),
        ]),
      ]),
    );
  }
}

/// Aksi kanan header Beranda: pintasan Menu (semua fitur) dan Akun.
class _HeaderActions extends StatelessWidget {
  const _HeaderActions();

  Widget _round(IconData icon, VoidCallback onTap) => Material(
        color: kSurface,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
            side: const BorderSide(color: kLine)),
        child: InkWell(
          borderRadius: BorderRadius.circular(13),
          onTap: onTap,
          child: SizedBox(
              width: 38,
              height: 38,
              child: Icon(icon, size: 19, color: kPrimary)),
        ),
      );

  @override
  Widget build(BuildContext c) => Row(mainAxisSize: MainAxisSize.min, children: [
        _round(Icons.grid_view_rounded, () => go(c, const _MenuTab())),
        const SizedBox(width: 8),
        _round(Icons.person_outline_rounded, () => go(c, const _AkunTab())),
      ]);
}

class _SiswaHome extends StatelessWidget {
  const _SiswaHome();

  @override
  Widget build(BuildContext c) {
    final nis = Session.nis ?? '';
    return AppPage.named('Beranda', back: false,
        action: const _HeaderActions(), children: [
      StreamBuilder<List<Attendance>>(
        stream: FirebaseService.i.attendanceFor(nis),
        builder: (c, as) {
          final att = as.data ?? const <Attendance>[];
          final hadir = att.where((a) => a.status == 'Hadir').length;
          final pct = att.isEmpty ? 0 : (hadir * 100 / att.length).round();
          return StreamBuilder<List<Grade>>(
            stream: FirebaseService.i.gradesFor(nis),
            builder: (c, gs) {
              final grades = gs.data ?? const <Grade>[];
              final avg = grades.isEmpty
                  ? 0.0
                  : grades.map((g) => g.nilai).reduce((a, b) => a + b) /
                      grades.length;
              return Column(children: [
                _HomeHeader(
                  sub: 'Semangat belajar hari ini!',
                  ring: ProgressRing(
                    value: pct / 100,
                    label: '$pct%',
                    sub: 'hadir',
                    size: 66,
                  ),
                ),
                Row(children: [
                  statTile(
                      icon: Icons.grading_rounded,
                      value: grades.isEmpty ? '-' : avg.toStringAsFixed(1),
                      label: 'Rata-rata',
                      bg: kSoft),
                  statTile(
                      icon: Icons.fact_check_outlined,
                      value: att.isEmpty ? '-' : '$pct%',
                      label: 'Kehadiran',
                      bg: kGreenBg,
                      fg: kGreen),
                  statTile(
                      icon: Icons.event_available_outlined,
                      value: '${att.length}',
                      label: 'Pertemuan',
                      bg: kYellowBg,
                      fg: kAmber),
                ]),
              ]);
            },
          );
        },
      ),
      _SectionTitle('Aksi cepat'),
      _QuickGrid(items: [
        (Icons.insights_rounded, 'Nilai saya', () => go(c, const NilaiScreen())),
        (Icons.event_note_rounded, 'Absensi', () => go(c, const AbsenScreen())),
        (Icons.sticky_note_2_outlined, 'Catatan guru',
            () => go(c, const CatatanScreen())),
        (Icons.backpack_outlined, 'Lost & found',
            () => go(c, const LostFoundScreen())),
      ]),
      _SectionTitle('Agenda terdekat',
          more: 'Kalender', onMore: () => go(c, const KalenderScreen())),
      _AgendaPreview(kelas: Session.kelas),
      _SectionTitle('Mading terbaru',
          more: 'Lihat semua', onMore: () => go(c, const MadingScreen())),
      const _MadingPreview(),
    ]);
  }
}

class _GuruHome extends StatelessWidget {
  const _GuruHome();

  @override
  Widget build(BuildContext c) => AppPage.named('Beranda', back: false,
          action: const _HeaderActions(), children: [
        _HomeHeader(
            sub: Session.isWaliKelas
                ? 'Wali kelas ${Session.waliKelas}'
                : 'Guru ${(Session.user?.mapel ?? []).join(', ')}'),
        StreamBuilder<List<Mading>>(
          stream: FirebaseService.i.madingsStream(),
          builder: (c, ms) {
            final mine = (ms.data ?? [])
                .where((m) => m.ownerUid == Session.uid)
                .toList();
            final menunggu =
                mine.where((m) => m.status == 'Menunggu').length;
            final terbit = mine.where((m) => m.status == 'Terbit').length;
            return Row(children: [
              statBox('$menunggu', 'Menunggu ACC', kYellowBg),
              statBox('$terbit', 'Posting terbit', kGreenBg),
              statBox('${mine.length}', 'Total posting', kSoft),
            ]);
          },
        ),
        const SizedBox(height: 8),
        _SectionTitle('Aksi cepat'),
        _QuickGrid(items: [
          (Icons.insights_rounded, 'Input nilai', () => go(c, const NilaiScreen())),
          (Icons.event_note_rounded, 'Input absen', () => go(c, const AbsenScreen())),
          (Icons.sticky_note_2_outlined, 'Catatan guru', () => go(c, const CatatanScreen())),
          (Icons.meeting_room_outlined, 'Booking fasilitas', () => go(c, const BookingScreen())),
        ]),
        if (Session.isWaliKelas) ...[
          const SizedBox(height: 8),
          _SectionTitle('Tugas wali kelas'),
          actionCard(
            emoji: '✅',
            title: 'Persetujuan akun & tautan',
            sub: 'Setujui pendaftaran wali murid kelas ${Session.waliKelas}',
            onTap: () => go(c, const PersetujuanScreen()),
          ),
          actionCard(
            emoji: '💬',
            title: 'Aspirasi kelas ${Session.waliKelas}',
            sub: 'Tanggapi laporan siswa di kelas Anda',
            onTap: () => go(c, const AspirasiScreen()),
          ),
        ],
        const SizedBox(height: 8),
        _SectionTitle('Agenda terdekat'),
        _AgendaPreview(kelas: Session.waliKelas ?? Session.kelas),
      ]);
}

class _WaliHome extends StatefulWidget {
  const _WaliHome();
  @override
  State<_WaliHome> createState() => _WaliHomeState();
}

class _WaliHomeState extends State<_WaliHome> {
  @override
  Widget build(BuildContext c) => AppPage.named('Beranda', back: false,
          action: const _HeaderActions(), children: [
        const _HomeHeader(sub: 'Pantau perkembangan anak Anda'),
        StreamBuilder<List<ParentLink>>(
          stream: FirebaseService.i.linksForParent(Session.uid ?? ''),
          builder: (c, snap) {
            final approved = (snap.data ?? [])
                .where((l) => l.approved)
                .toList();
            final pending =
                (snap.data ?? []).where((l) => !l.approved).toList();
            if (snap.connectionState == ConnectionState.waiting) {
              return const LoadingBox();
            }
            if (approved.isEmpty) {
              return Column(children: [
                const EmptyState('🔗', 'Belum ada anak tertaut',
                    sub: 'Ajukan tautan anak, lalu tunggu persetujuan wali kelas.'),
                Btn('Ajukan tautan anak', () => _showLinkSheet(c)),
                if (pending.isNotEmpty)
                  Card2(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Menunggu persetujuan',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700, color: kAmber)),
                          for (final p in pending)
                            kv(p.studentName, '${p.kelas} · ${p.status}'),
                        ]),
                  ),
              ]);
            }
            // Urutan prioritas: pilihan aktif → anak terakhir dipakai → pertama.
            final wanted = Session.activeChildNis ?? Session.user?.lastChildNis;
            final current = approved.firstWhere(
                (l) => l.nis == wanted,
                orElse: () => approved.first);
            if (Session.activeChildNis != current.nis) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                Session.setActiveChild(
                    nis: current.nis,
                    name: current.studentName,
                    kelas: current.kelas);
              });
            }
            return Column(children: [
              if (approved.length > 1)
                Card2(
                  child: Row(children: [
                    const Emoji('👨‍👩‍👧', size: 44),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          isExpanded: true,
                          value: current.nis,
                          items: [
                            for (final l in approved)
                              DropdownMenuItem(
                                  value: l.nis,
                                  child: Text('${l.studentName} · ${l.kelas}')),
                          ],
                          onChanged: (v) {
                            final link =
                                approved.firstWhere((l) => l.nis == v);
                            Session.setActiveChild(
                                nis: link.nis,
                                name: link.studentName,
                                kelas: link.kelas);
                            // Ingat pilihan terakhir di dokumen user.
                            FirebaseService.i.setLastChild(link.nis);
                            setState(() {});
                          },
                        ),
                      ),
                    ),
                  ]),
                ),
              _ChildSummary(link: current),
            ]);
          },
        ),
        const SizedBox(height: 8),
        _SectionTitle('Aksi cepat'),
        _QuickGrid(items: [
          (Icons.grading_rounded, 'Nilai anak', () => go(c, const NilaiScreen())),
          (Icons.fact_check_outlined, 'Absensi anak', () => go(c, const AbsenScreen())),
          (Icons.sticky_note_2_outlined, 'Catatan guru', () => go(c, const CatatanScreen())),
          (Icons.forum_outlined, 'Lapor & aspirasi', () => go(c, const AspirasiScreen())),
        ]),
        const SizedBox(height: 8),
        _SectionTitle('Agenda akademik'),
        _AgendaPreview(kelas: null),
      ]);
}

class _ChildSummary extends StatelessWidget {
  final ParentLink link;
  const _ChildSummary({required this.link});

  @override
  Widget build(BuildContext c) => Column(children: [
        Card2(
          child: Row(children: [
            const Emoji('🧑‍🎓', size: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(link.studentName,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text('Kelas ${link.kelas} · NIS ${link.nis}',
                        style: const TextStyle(color: kMuted, fontSize: 12)),
                  ]),
            ),
            const Pill('Tertaut', bg: kGreenBg, fg: kGreen),
          ]),
        ),
        StreamBuilder<List<Grade>>(
          stream: FirebaseService.i.gradesFor(link.nis),
          builder: (c, gs) {
            final grades = gs.data ?? const <Grade>[];
            final avg = grades.isEmpty
                ? 0.0
                : grades.map((g) => g.nilai).reduce((a, b) => a + b) /
                    grades.length;
            return StreamBuilder<List<Attendance>>(
              stream: FirebaseService.i.attendanceFor(link.nis),
              builder: (c, as) {
                final att = as.data ?? const <Attendance>[];
                final hadir = att.where((a) => a.status == 'Hadir').length;
                final pct =
                    att.isEmpty ? 0 : (hadir * 100 / att.length).round();
                return Row(children: [
                  statBox(grades.isEmpty ? '-' : avg.toStringAsFixed(1),
                      'Rata-rata', kSoft),
                  statBox(att.isEmpty ? '-' : '$pct%', 'Kehadiran', kGreenBg),
                  statBox('${grades.length}', 'Nilai', kYellowBg),
                ]);
              },
            );
          },
        ),
      ]);
}

class _AdminHome extends StatelessWidget {
  const _AdminHome();

  @override
  Widget build(BuildContext c) => AppPage.named('Beranda', back: false,
          action: const _HeaderActions(), children: [
        const _HomeHeader(sub: 'Pusat kendali sekolah'),
        StreamBuilder<List<AppUser>>(
          stream: FirebaseService.i.usersStream(),
          builder: (c, us) {
            final users = us.data ?? const <AppUser>[];
            final inactive = users.where((u) => !u.active).length;
            return StreamBuilder<List<ParentLink>>(
              stream: FirebaseService.i.linksStream(),
              builder: (c, ls) {
                final links = ls.data ?? const <ParentLink>[];
                final pendingLinks =
                    links.where((l) => l.status == 'Menunggu').length;
                return StreamBuilder<List<Mading>>(
                  stream: FirebaseService.i.madingsStream(),
                  builder: (c, ms) {
                    final pendingMading = (ms.data ?? [])
                        .where((m) => m.status == 'Menunggu')
                        .length;
                    return Row(children: [
                      statBox('$inactive', 'Akun nonaktif', kYellowBg),
                      statBox('$pendingLinks', 'Tautan baru', kSoft),
                      statBox('$pendingMading', 'Mading antre', kGreenBg),
                    ]);
                  },
                );
              },
            );
          },
        ),
        const SizedBox(height: 8),
        _SectionTitle('Persetujuan'),
        actionCard(
          emoji: '✅',
          title: 'Pusat persetujuan',
          sub: 'Akun wali murid, tautan anak, mading, dan booking',
          onTap: () => go(c, const PersetujuanScreen()),
        ),
        _SectionTitle('Manajemen'),
        _QuickGrid(items: [
          (Icons.groups_rounded, 'Pengguna', () => go(c, const PenggunaScreen())),
          (Icons.school_outlined, 'Kelas & siswa', () => go(c, const PenggunaScreen(initialTab: 1))),
          (Icons.campaign_outlined, 'Mading', () => go(c, const MadingScreen())),
          (Icons.calendar_month_outlined, 'Kalender', () => go(c, const KalenderScreen())),
        ]),
        const SizedBox(height: 8),
        _SectionTitle('Jejak audit terakhir'),
        StreamBuilder<List<ApprovalLog>>(
          stream: FirebaseService.i.logsStream(),
          builder: (c, snap) {
            final logs = (snap.data ?? []).take(4).toList();
            if (logs.isEmpty) {
              return const EmptyState('🧾', 'Belum ada aktivitas persetujuan');
            }
            return Column(children: [
              for (final l in logs)
                Card2(
                  child: Row(children: [
                    Emoji(l.decision == 'Disetujui' ? '✅' : '⚠️',
                        size: 40, bg: kBg),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${l.type} · ${l.targetName}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style:
                                    const TextStyle(fontWeight: FontWeight.w600)),
                            Text('${l.actorName} · ${fmtRelative(l.at)}',
                                style: const TextStyle(
                                    color: kMuted, fontSize: 11)),
                          ]),
                    ),
                    Pill.status(l.decision),
                  ]),
                ),
            ]);
          },
        ),
      ]);
}

class _KoperasiHome extends StatelessWidget {
  const _KoperasiHome();

  @override
  Widget build(BuildContext c) => AppPage.named('Beranda', back: false,
          action: const _HeaderActions(), children: [
        const _HomeHeader(sub: 'Kelola pesanan & stok koperasi'),
        StreamBuilder<List<Order>>(
          stream: FirebaseService.i.ordersStream(),
          builder: (c, os) {
            final orders = os.data ?? const <Order>[];
            final baru = orders
                .where((o) => o.status == 'Menunggu Verifikasi')
                .length;
            final siap =
                orders.where((o) => o.status == 'Siap Diambil').length;
            return StreamBuilder<List<Product>>(
              stream: FirebaseService.i.productsStream(),
              builder: (c, ps) {
                final produk = ps.data ?? const <Product>[];
                final habis = produk.where((p) => p.habis).length;
                return Row(children: [
                  statBox('$baru', 'Perlu verifikasi', kYellowBg),
                  statBox('$siap', 'Siap diambil', kGreenBg),
                  statBox('$habis', 'Stok habis', kRedBg),
                ]);
              },
            );
          },
        ),
        const SizedBox(height: 8),
        _SectionTitle('Aksi cepat'),
        _QuickGrid(items: [
          (Icons.receipt_long_outlined, 'Pesanan masuk', () => go(c, const KoperasiScreen())),
          (Icons.inventory_2_outlined, 'Kelola produk', () => go(c, const KoperasiScreen(initialTab: 2))),
          (Icons.bar_chart_rounded, 'Rekap penjualan', () => go(c, const KoperasiScreen(initialTab: 3))),
        ]),
      ]);
}

// =====================================================================
// MENU
// =====================================================================

class _MenuTab extends StatelessWidget {
  const _MenuTab();

  List<(String, String, Widget)> _items() {
    final list = <(String, String, Widget)>[
      ('📣', 'Mading & pengumuman', const MadingScreen()),
      ('📅', 'Kalender agenda', const KalenderScreen()),
    ];
    if (Session.isSiswa || Session.isGuru || Session.isWali) {
      list.add(('📊', 'Nilai', const NilaiScreen()));
      list.add(('🗓️', 'Absensi', const AbsenScreen()));
      list.add(('📝', 'Catatan guru', const CatatanScreen()));
    }
    if (Session.isSiswa || Session.isGuru || Session.isWali) {
      list.add(('💬', 'Lapor & aspirasi', const AspirasiScreen()));
    }
    if (Session.isSiswa || Session.isGuru) {
      list.add(('🛠️', 'Pengaduan fasilitas', const PengaduanScreen()));
      list.add(('🎒', 'Lost & found', const LostFoundScreen()));
    }
    if (Session.isGuru || Session.isKetua || Session.isAdmin) {
      list.add(('📆', 'Booking fasilitas', const BookingScreen()));
    }
    if (Session.isSiswa || Session.isGuru || Session.isWali) {
      list.add(('🛍️', 'Koperasi', const KoperasiScreen()));
    }
    if (Session.isKoperasi) {
      list.add(('🧾', 'Kelola koperasi', const KoperasiScreen()));
    }
    if (Session.canApproveWali) {
      list.add(('✅', 'Persetujuan', const PersetujuanScreen()));
    }
    if (Session.isAdmin) {
      list.add(('👥', 'Manajemen pengguna', const PenggunaScreen()));
    }
    return list;
  }

  @override
  Widget build(BuildContext c) => AppPage.named('Menu', back: true,
          action: const _HeaderActions(), children: [
        for (final item in _items())
          actionCard(
            emoji: item.$1,
            title: item.$2,
            sub: _subFor(item.$2),
            onTap: () => go(c, item.$3),
          ),
      ]);

  String _subFor(String title) => switch (title) {
        'Mading & pengumuman' => 'Pengumuman sekolah dan posting kelas',
        'Kalender agenda' => 'Agenda akademik, ujian, dan event sekolah',
        'Nilai' => 'Nilai per mapel dan jenis penilaian',
        'Absensi' => 'Rekap kehadiran per pertemuan',
        'Catatan guru' => 'Catatan personal perkembangan siswa',
        'Lapor & aspirasi' => 'Sampaikan laporan, bisa anonim',
        'Pengaduan fasilitas' => 'Laporkan kerusakan sarana sekolah',
        'Lost & found' => 'Barang hilang dan ditemukan',
        'Booking fasilitas' => 'Ajukan pemakaian fasilitas sekolah',
        'Koperasi' => 'Pesan makanan, minuman, dan alat tulis',
        'Kelola koperasi' => 'Produk, stok, pesanan, dan rekap',
        'Persetujuan' => 'Akun wali murid, tautan anak, mading, booking',
        'Manajemen pengguna' => 'Akun, kelas, siswa, dan jabatan organisasi',
        _ => '',
      };
}

// =====================================================================
// AKUN
// =====================================================================

class _AkunTab extends StatelessWidget {
  const _AkunTab();

  @override
  Widget build(BuildContext c) {
    final u = Session.user;
    final initial = Session.name.isEmpty
        ? '?'
        : Session.name.trim().characters.first.toUpperCase();
    return AppPage.named('Profil', back: true, children: [
      GCard(
        child: Row(children: [
          Container(
            width: 62,
            height: 62,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .16),
                borderRadius: BorderRadius.circular(20)),
            child: Text(initial,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(Session.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17.5,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(u?.email ?? '-',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 11.5)),
                  const SizedBox(height: 8),
                  Pill(roleLabel(Session.role),
                      bg: Colors.white24, fg: Colors.white),
                ]),
          ),
        ]),
      ),
      const SectionHead('Informasi akun'),
      Card2(
        child: Column(children: [
          kv('Nama', Session.name),
          kv('Role', roleLabel(Session.role)),
          if (u?.nis != null) kv('NIS', u!.nis!),
          if (u?.kelas != null) kv('Kelas', u!.kelas!),
          if (u?.nip != null) kv('NIP', u!.nip!),
          if (u?.waliKelas != null) kv('Wali kelas', u!.waliKelas!),
          if (u?.jabatan != null) kv('Jabatan', u!.jabatan!.label),
          if (u?.mapel.isNotEmpty ?? false) kv('Mapel', u!.mapel.join(', ')),
          if (u?.kelasAjar.isNotEmpty ?? false)
            kv('Kelas ajar', u!.kelasAjar.join(', ')),
          if (u?.phone != null && u!.phone!.isNotEmpty) kv('No. HP', u.phone!),
        ]),
      ),
      const SectionHead('Lainnya'),
      tileCard(
        icon: Icons.notifications_none_rounded,
        title: 'Notifikasi',
        sub: 'Pengumuman, persetujuan, dan pesanan',
        bg: kYellowBg,
        fg: kAmber,
        onTap: () => go(c, const NotifScreen()),
      ),
      tileCard(
        icon: Icons.support_agent_rounded,
        title: 'Pusat layanan',
        sub: 'Pengaduan fasilitas, aspirasi, lost & found',
        bg: kGreenBg,
        fg: kGreen,
        onTap: () => go(c, const LayananScreen()),
      ),
      tileCard(
        icon: Icons.info_outline_rounded,
        title: 'Tentang aplikasi',
        sub: 'Versi aplikasi & info sekolah',
        bg: kSoft,
        onTap: () => _tentangApp(c),
      ),
      const SizedBox(height: 14),
      Btn('Keluar', () async {
        final nav = Navigator.of(c, rootNavigator: true);
        await FirebaseService.i.logout();
        if (!c.mounted) return;
        // Tunggu satu frame: halaman ini masih dipakai sebagai context navigasi,
        // kalau langsung dibuang dari dalam callback-nya sendiri Flutter bisa
        // melempar assert `_dependents.isEmpty` (layar merah) di mode debug.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          nav.pushNamedAndRemoveUntil('/auth', (r) => false);
        });
      }, outlined: true),
    ]);
  }
}

/// Dialog "Tentang aplikasi" versi kita sendiri — tanpa halaman lisensi
/// bawaan Flutter (isi lisensi package tidak relevan buat pengguna sekolah).
Future<void> _tentangApp(BuildContext c) => showDialog(
      context: c,
      builder: (d) => AlertDialog(
        backgroundColor: kSurface,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(kRCard)),
        titlePadding: const EdgeInsets.fromLTRB(22, 20, 22, 0),
        contentPadding: const EdgeInsets.fromLTRB(22, 12, 22, 0),
        actionsPadding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
        title: Row(children: [
          Container(
              width: 42,
              height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: kSoft, borderRadius: BorderRadius.circular(13)),
              child: const Icon(Icons.school_rounded, color: kPrimary, size: 22)),
          const SizedBox(width: 12),
          const Expanded(
              child: Text('SekolahKu',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17))),
        ]),
        content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                  'Mading, kalender, nilai, absensi, layanan, dan koperasi '
                  'sekolah dalam satu aplikasi.',
                  style:
                      TextStyle(color: kMuted, fontSize: 12.5, height: 1.5)),
              const SizedBox(height: 14),
              kv('Versi', '1.0'),
              kv('Tahun ajaran', '2025/2026'),
              kv('Sekolah', 'SMP–SMA SekolahKu · Bekasi'),
            ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(d),
              child: const Text('Tutup',
                  style: TextStyle(
                      color: kPrimary, fontWeight: FontWeight.w800))),
        ],
      ),
    );

// =====================================================================
// KOMPONEN KECIL
// =====================================================================

class _SectionTitle extends StatelessWidget {
  final String text;
  final String? more;
  final VoidCallback? onMore;
  const _SectionTitle(this.text, {this.more, this.onMore});
  @override
  Widget build(BuildContext c) =>
      SectionHead(text, action: more, onAction: onMore);
}

class _QuickGrid extends StatelessWidget {
  final List<(IconData, String, VoidCallback)> items;
  const _QuickGrid({required this.items});

  static const _warna = [
    (kSoft, kPrimary),
    (kGreenBg, kGreen),
    (kYellowBg, kAmber),
    (kLavenderBg, kAccent),
  ];

  @override
  Widget build(BuildContext c) {
    final width = (MediaQuery.sizeOf(c).width - 54) / 2;
    return Wrap(spacing: 10, runSpacing: 10, children: [
      for (var i = 0; i < items.length; i++)
        SizedBox(
          width: width,
          child: Container(
            decoration: BoxDecoration(
                color: kSurface,
                borderRadius: BorderRadius.circular(kRCard),
                border: Border.all(color: kLine)),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(kRCard),
              child: InkWell(
                borderRadius: BorderRadius.circular(kRCard),
                onTap: items[i].$3,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        IconTile(items[i].$1,
                            size: 38,
                            bg: _warna[i % 4].$1,
                            fg: _warna[i % 4].$2),
                        const SizedBox(height: 9),
                        Text(items[i].$2,
                            maxLines: 2,
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 12.5)),
                      ]),
                ),
              ),
            ),
          ),
        ),
    ]);
  }
}

class _AgendaPreview extends StatelessWidget {
  final String? kelas;
  const _AgendaPreview({this.kelas});

  @override
  Widget build(BuildContext c) => StreamBuilder<List<AgendaEvent>>(
        stream: FirebaseService.i.agendasStream(),
        builder: (c, snap) {
          if (!snap.hasData) return const LoadingBox();
          final now = DateTime.now();
          final list = (snap.data ?? [])
              .where((a) =>
                  a.date.isAfter(now.subtract(const Duration(days: 1))) &&
                  (a.kelas == null || kelas == null || a.kelas == kelas))
              .take(3)
              .toList();
          if (list.isEmpty) {
            return const EmptyState('📅', 'Belum ada agenda terdekat');
          }
          return Column(children: [
            for (final a in list)
              Card2(
                child: Row(children: [
                  DateBadge(a.date, bg: kSoft, fg: kPrimary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(a.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 13.5)),
                          const SizedBox(height: 3),
                          Text('${fmtDate(a.date)} · ${a.jenis}',
                              style: const TextStyle(
                                  color: kMuted, fontSize: 11)),
                        ]),
                  ),
                  const SizedBox(width: 6),
                  Pill(a.jenis),
                ]),
              ),
          ]);
        },
      );
}

class _MadingPreview extends StatelessWidget {
  const _MadingPreview();

  @override
  Widget build(BuildContext c) => StreamBuilder<List<Mading>>(
        stream: FirebaseService.i.madingsStream(),
        builder: (c, snap) {
          if (!snap.hasData) return const LoadingBox();
          final list = (snap.data ?? [])
              .where((m) => Session.user != null && m.visibleTo(Session.user!))
              .take(2)
              .toList();
          if (list.isEmpty) {
            return const EmptyState('📣', 'Belum ada pengumuman');
          }
          return Column(children: [
            for (final m in list)
              Card2(
                padding: const EdgeInsets.all(10),
                child: Row(children: [
                  FotoBox(
                    m.imageUrl,
                    width: 68,
                    height: 62,
                    radius: 12,
                    fallback: Icons.campaign_outlined,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Pill(m.cat, bg: kSoft, fg: kPrimary),
                            if (m.pinned) ...[
                              const SizedBox(width: 6),
                              const Pill('Penting', bg: kYellowBg, fg: kAmber),
                            ],
                          ]),
                          const SizedBox(height: 4),
                          Text(m.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  height: 1.3)),
                          const SizedBox(height: 3),
                          Text('${m.by} · ${fmtRelative(m.createdAt)}',
                              style: const TextStyle(
                                  color: kMuted, fontSize: 10.5)),
                        ]),
                  ),
                ]),
              ),
          ]);
        },
      );
}

void _showLinkSheet(BuildContext c) {
  final nis = TextEditingController();
  final nama = TextEditingController();
  String? kelas;
  showModalBottomSheet(
    context: c,
    isScrollControlled: true,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, MediaQuery.viewInsetsOf(sheetContext).bottom + 20),
      child: StatefulBuilder(
        builder: (sheetContext, setSheet) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Ajukan tautan anak',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            const Text('Wali kelas akan memverifikasi data ini.',
                style: TextStyle(color: kMuted, fontSize: 12)),
            const SizedBox(height: 12),
            Field('Nama anak', controller: nama),
            Field('NIS anak', controller: nis),
            StreamBuilder<List<SchoolClass>>(
              stream: FirebaseService.i.classesStream(),
              builder: (c2, snap) {
                final items = (snap.data ?? [])
                    .map((e) => e.nama)
                    .where((e) => e.isNotEmpty)
                    .toList();
                // Kosong berarti admin belum membuat kelas — jangan tampilkan
                // kelas karangan.
                final opts = items;
                return DropdownButtonFormField<String>(
                  initialValue: kelas,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Kelas anak',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18)),
                  ),
                  items: [
                    for (final k in opts)
                      DropdownMenuItem(value: k, child: Text(k)),
                  ],
                  onChanged: (v) => setSheet(() => kelas = v),
                );
              },
            ),
            const SizedBox(height: 12),
            Btn('Kirim pengajuan', () async {
              if (nis.text.trim().isEmpty ||
                  nama.text.trim().isEmpty ||
                  kelas == null) {
                toast(sheetContext, 'Lengkapi data anak');
                return;
              }
              try {
                await FirebaseService.i.requestLink(
                  nis: nis.text.trim(),
                  studentName: nama.text.trim(),
                  kelas: kelas!,
                );
                if (sheetContext.mounted) {
                  Navigator.pop(sheetContext);
                  toast(c, 'Pengajuan terkirim, menunggu wali kelas');
                }
              } catch (e) {
                final msg = e
                    .toString()
                    .replaceFirst('Exception: ', '')
                    .replaceFirst('Exception', 'Gagal');
                if (sheetContext.mounted) toast(sheetContext, msg);
              }
            }),
          ],
        ),
      ),
    ),
  );
}
