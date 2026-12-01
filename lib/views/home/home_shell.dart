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
  const _HomeHeader({required this.sub});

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
                  const Text('Selamat datang kembali',
                      style: TextStyle(color: Colors.white70, fontSize: 11)),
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
    return AppPage.named('Beranda', back: false, action: const _HeaderActions(), children: [
      const _HomeHeader(sub: 'Semangat belajar hari ini!'),
      StreamBuilder<List<Grade>>(
        stream: FirebaseService.i.gradesFor(nis),
        builder: (c, gs) {
          final grades = gs.data ?? const <Grade>[];
          final avg = grades.isEmpty
              ? 0.0
              : grades.map((g) => g.nilai).reduce((a, b) => a + b) / grades.length;
          return StreamBuilder<List<Attendance>>(
            stream: FirebaseService.i.attendanceFor(nis),
            builder: (c, as) {
              final att = as.data ?? const <Attendance>[];
              final hadir = att.where((a) => a.status == 'Hadir').length;
              final pct = att.isEmpty ? 0 : (hadir * 100 / att.length).round();
              return Row(children: [
                statBox(grades.isEmpty ? '-' : avg.toStringAsFixed(1),
                    'Rata-rata nilai', kSoft),
                statBox(att.isEmpty ? '-' : '$pct%', 'Kehadiran', kGreenBg),
                statBox('${att.length}', 'Pertemuan', kYellowBg),
              ]);
            },
          );
        },
      ),
      const SizedBox(height: 8),
      _SectionTitle('Aksi cepat'),
      _QuickGrid(items: [
        ('📊', 'Nilai saya', () => go(c, const NilaiScreen())),
        ('🗓️', 'Absensi', () => go(c, const AbsenScreen())),
        ('📝', 'Catatan guru', () => go(c, const CatatanScreen())),
        ('🎒', 'Lost & found', () => go(c, const LostFoundScreen())),
      ]),
      const SizedBox(height: 8),
      _SectionTitle('Agenda terdekat'),
      _AgendaPreview(kelas: Session.kelas),
      const SizedBox(height: 8),
      _SectionTitle('Mading terbaru'),
      _MadingPreview(),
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
          ('📊', 'Input nilai', () => go(c, const NilaiScreen())),
          ('🗓️', 'Input absen', () => go(c, const AbsenScreen())),
          ('📝', 'Catatan guru', () => go(c, const CatatanScreen())),
          ('📆', 'Booking fasilitas', () => go(c, const BookingScreen())),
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
            final current = approved.firstWhere(
                (l) => l.nis == Session.activeChildNis,
                orElse: () => approved.first);
            Session.activeChildNis = current.nis;
            Session.activeChildName = current.studentName;
            Session.activeChildKelas = current.kelas;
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
                            setState(() {
                              Session.activeChildNis = link.nis;
                              Session.activeChildName = link.studentName;
                              Session.activeChildKelas = link.kelas;
                            });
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
          ('📊', 'Nilai anak', () => go(c, const NilaiScreen())),
          ('🗓️', 'Absensi anak', () => go(c, const AbsenScreen())),
          ('📝', 'Catatan guru', () => go(c, const CatatanScreen())),
          ('💬', 'Lapor & aspirasi', () => go(c, const AspirasiScreen())),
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
          ('👥', 'Pengguna', () => go(c, const PenggunaScreen())),
          ('🏫', 'Kelas & siswa', () => go(c, const PenggunaScreen(initialTab: 1))),
          ('📣', 'Mading', () => go(c, const MadingScreen())),
          ('📆', 'Kalender', () => go(c, const KalenderScreen())),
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
          ('🧾', 'Pesanan masuk', () => go(c, const KoperasiScreen())),
          ('📦', 'Kelola produk', () => go(c, const KoperasiScreen(initialTab: 2))),
          ('📊', 'Rekap penjualan', () => go(c, const KoperasiScreen(initialTab: 3))),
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
  Widget build(BuildContext c) => AppPage.named('Menu', back: false,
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
    return AppPage.named('Akun', back: false, children: [
      Card2(
        child: Row(children: [
          Emoji(roleEmoji(Session.role), size: 56),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(Session.name,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 16)),
                  Text(u?.email ?? '-',
                      style: const TextStyle(color: kMuted, fontSize: 12)),
                  const SizedBox(height: 4),
                  Pill(roleLabel(Session.role)),
                ]),
          ),
        ]),
      ),
      const H('Data akun'),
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
        ]),
      ),
      const SizedBox(height: 8),
      Btn('Keluar', () async {
        await FirebaseService.i.logout();
        if (c.mounted) {
          Navigator.pushNamedAndRemoveUntil(c, '/auth', (r) => false);
        }
      }, outlined: true),
      const Center(
        child: Padding(
          padding: EdgeInsets.only(top: 12),
          child: Text('SekolahKu v1.0 · PRD 27 November 2026',
              style: TextStyle(color: kMuted, fontSize: 11)),
        ),
      ),
    ]);
  }
}

// =====================================================================
// KOMPONEN KECIL
// =====================================================================

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);
  @override
  Widget build(BuildContext c) => Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 8),
        child: Text(text,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
      );
}

class _QuickGrid extends StatelessWidget {
  final List<(String, String, VoidCallback)> items;
  const _QuickGrid({required this.items});

  @override
  Widget build(BuildContext c) {
    final width = (MediaQuery.sizeOf(c).width - 56) / 2;
    return Wrap(spacing: 10, runSpacing: 10, children: [
      for (final item in items)
        SizedBox(
          width: width,
          child: Card2(
            onTap: item.$3,
            padding: const EdgeInsets.all(12),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Emoji(item.$1, size: 40),
                  const SizedBox(height: 8),
                  Text(item.$2,
                      maxLines: 2,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 12)),
                ]),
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
                  Emoji(a.emoji, size: 42),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(a.title,
                              style: const TextStyle(fontWeight: FontWeight.w700)),
                          Text('${fmtDate(a.date)} · ${a.jenis}',
                              style: const TextStyle(
                                  color: kMuted, fontSize: 11)),
                        ]),
                  ),
                  Pill(a.jenis),
                ]),
              ),
          ]);
        },
      );
}

class _MadingPreview extends StatelessWidget {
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
                child: Row(children: [
                  Emoji(m.emoji, size: 42),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(m.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w700)),
                          Text('${m.by} · ${fmtRelative(m.createdAt)}',
                              style: const TextStyle(
                                  color: kMuted, fontSize: 11)),
                        ]),
                  ),
                  if (m.pinned) const Pill('📌', bg: kYellowBg, fg: kAmber),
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
                if (sheetContext.mounted) toast(sheetContext, 'Gagal: $e');
              }
            }),
          ],
        ),
      ),
    ),
  );
}
