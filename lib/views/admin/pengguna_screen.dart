import 'package:flutter/material.dart';

import 'package:sekolahku/core/galat.dart';
import 'package:sekolahku/core/theme.dart';
import 'package:sekolahku/core/validasi.dart';
import 'package:sekolahku/models/academic.dart';
import 'package:sekolahku/models/role.dart';
import 'package:sekolahku/models/user.dart';
import 'package:sekolahku/services/firebase_service.dart';
import 'package:sekolahku/widgets/confirm.dart';
import 'package:sekolahku/widgets/skeleton.dart';
import 'package:sekolahku/widgets/widgets.dart';

/// Manajemen pengguna, kelas, siswa, dan jabatan (PRD F12, F15).
class PenggunaScreen extends StatefulWidget {
  final int initialTab;
  const PenggunaScreen({super.key, this.initialTab = 0});
  @override
  State<PenggunaScreen> createState() => _PenggunaScreenState();
}

/// Warna + ikon Material per peran. Biar tiap peran langsung kebaca dari
/// tile-nya (pola kartu Layanan pada desain Stitch).
(Color, Color, IconData) _roleStyle(Role r) => switch (r) {
      Role.siswa => (kSoft, kPrimary, Icons.school_rounded),
      Role.guru => (kGreenBg, kGreen, Icons.person_rounded),
      Role.admin => (kLavenderBg, kPrimary, Icons.admin_panel_settings_rounded),
      Role.koperasi => (kYellowBg, kAmber, Icons.storefront_rounded),
      Role.wali => (
          kBlueBg,
          const Color(0xFF2563EB),
          Icons.family_restroom_rounded
        ),
    };

class _PenggunaScreenState extends State<PenggunaScreen> {
  late int tab = widget.initialTab;
  String roleFilter = 'Semua';

  /// Kata kunci pencarian nama/email. Dengan 100+ akun, tanpa pencarian admin
  /// harus menggulir daftar panjang hanya untuk menemukan satu orang.
  String _cari = '';

  @override
  Widget build(BuildContext c) => AppPage(
        'Manajemen',
        [
          _hero(),
          Chips(const ['Pengguna', 'Kelas & Siswa'], tab,
              (i) => setState(() => tab = i)),
          const SizedBox(height: 4),
          if (tab == 0) _pengguna(c) else _kelasSiswa(c),
        ],
        fab: fabAdd(() {
          if (tab == 0) {
            go(c, const AkunForm());
          } else {
            _tambahKelas(c);
          }
        }),
      );

  /// Header navy gradien — pola yang sama dengan kartu hero di layar Layanan.
  Widget _hero() => GCard(
        padding: const EdgeInsets.all(18),
        child: Row(children: [
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .14),
                borderRadius: BorderRadius.circular(14)),
            child: const Icon(Icons.manage_accounts_rounded,
                color: Colors.white, size: 24),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('MANAJEMEN AKUN',
                  style: TextStyle(
                      color: Colors.white70,
                      fontSize: 10.5,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w700)),
              SizedBox(height: 4),
              Text('Kelola akun & kelas',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      height: 1.25,
                      fontWeight: FontWeight.w800)),
              SizedBox(height: 4),
              Text(
                  'Buat akun guru/siswa, atur peran, wali kelas, dan kelas ajar.',
                  style: TextStyle(
                      color: Colors.white70, fontSize: 11.5, height: 1.4)),
            ]),
          ),
        ]),
      );

  // ---------------- Pengguna ----------------
  Widget _pengguna(BuildContext c) => Column(children: [
        TextField(
          onChanged: (v) => setState(() => _cari = v.trim().toLowerCase()),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Cari nama atau email…',
            prefixIcon: const Icon(Icons.search_rounded, size: 20),
            isDense: true,
            filled: true,
            fillColor: kSurface,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(kRField),
                borderSide: const BorderSide(color: kLine)),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(kRField),
                borderSide: const BorderSide(color: kLine)),
          ),
        ),
        const SizedBox(height: 8),
        Chips(
          ['Semua', ...Role.values.map(roleLabel)],
          ['Semua', ...Role.values.map(roleLabel)].indexOf(roleFilter),
          (i) => setState(
              () => roleFilter = ['Semua', ...Role.values.map(roleLabel)][i]),
        ),
        const SizedBox(height: 4),
        StreamBuilder<List<AppUser>>(
          stream: FirebaseService.i.usersStream(),
          builder: (c, snap) {
            if (snap.hasError) {
              return GalatMuatan.dari(snap.error);
            }
            if (!snap.hasData) {
              return const TundaGalat(
                  child: Shimmer(child: SkeletonList(count: 4)));
            }
            final all = snap.data ?? const <AppUser>[];
            final list = all
                .where((u) =>
                    roleFilter == 'Semua' || roleLabel(u.role) == roleFilter)
                .where((u) =>
                    _cari.isEmpty ||
                    u.name.toLowerCase().contains(_cari) ||
                    u.email.toLowerCase().contains(_cari))
                .toList();
            final aktif = all.where((u) => u.active).length;
            return Column(children: [
              // Ringkasan cepat (pola kartu statistik Beranda).
              Row(children: [
                statTile(
                    icon: Icons.groups_rounded,
                    value: '${all.length}',
                    label: 'Total akun'),
                statTile(
                    icon: Icons.check_circle_rounded,
                    value: '$aktif',
                    label: 'Aktif',
                    bg: kGreenBg,
                    fg: kGreen),
                statTile(
                    icon: Icons.pause_circle_outline_rounded,
                    value: '${all.length - aktif}',
                    label: 'Nonaktif',
                    bg: kYellowBg,
                    fg: kAmber),
              ]),
              const SizedBox(height: 8),
              if (list.isEmpty)
                const EmptyState('👥', 'Belum ada pengguna',
                    sub:
                        'Ubah filter peran atau buat akun baru lewat tombol +.')
              else
                for (final u in list) _userCard(c, u),
            ]);
          },
        ),
      ]);

  Widget _userCard(BuildContext c, AppUser u) {
    final (bg, fg, icon) = _roleStyle(u.role);
    return Card2(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          IconTile(icon, size: 46, bg: bg, fg: fg),
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text(u.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 14)),
                ),
                const SizedBox(width: 8),
                Pill(roleLabel(u.role), bg: bg, fg: fg),
              ]),
              const SizedBox(height: 3),
              Text(u.infoLine,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: kMuted, fontSize: 11.5)),
              Text(u.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: kMuted, fontSize: 11)),
            ]),
          ),
          Switch(
            value: u.active,
            // Thumb navy di atas track navy membuatnya tampak menonjol keluar
            // track (bug tampilan). Material 3: thumb putih, track navy.
            activeThumbColor: Colors.white,
            activeTrackColor: kPrimary,
            inactiveThumbColor: Colors.white,
            inactiveTrackColor: kLine,
            onChanged: (v) async {
              await FirebaseService.i.setUserActive(uid: u.uid, active: v);
              if (c.mounted) {
                toast(
                    c, v ? '${u.name} diaktifkan' : '${u.name} dinonaktifkan');
              }
            },
          ),
        ]),
        if (u.role == Role.siswa || u.role == Role.guru) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Container(height: 1, color: kLine),
          ),
          Wrap(spacing: 8, runSpacing: 8, children: [
            if (u.role == Role.siswa)
              _AksiChip(
                Icons.military_tech_rounded,
                u.jabatan == null ? 'Tetapkan ketua' : u.jabatan!.label,
                () => _jabatan(c, u),
                aktif: u.jabatan != null,
              ),
            if (u.role == Role.guru)
              _AksiChip(
                Icons.supervisor_account_rounded,
                u.waliKelas == null
                    ? 'Tetapkan wali kelas'
                    : 'Wali kelas ${u.waliKelas}',
                () => _waliKelas(c, u),
                aktif: u.waliKelas != null,
              ),
            if (u.role == Role.guru)
              _AksiChip(
                Icons.menu_book_rounded,
                u.kelasAjar.isEmpty
                    ? 'Kelas ajar: belum diatur'
                    : 'Kelas ajar (${u.kelasAjar.length})',
                () => _kelasAjar(c, u),
                aktif: u.kelasAjar.isNotEmpty,
              ),
          ]),
        ],
      ]),
    );
  }

  Future<void> _jabatan(BuildContext c, AppUser u) async {
    String? nama = u.jabatan?.nama;
    await showModalBottomSheet(
      context: c,
      showDragHandle: true,
      builder: (sheet) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: StatefulBuilder(
          builder: (sheet, setSheet) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sheetHead(Icons.military_tech_rounded, 'Jabatan untuk ${u.name}',
                  'Pilih satu organisasi — ketua OSIS atau ketua ekskul.'),
              const SizedBox(height: 12),
              if (organisasiList.isEmpty)
                const Text('Belum ada organisasi.',
                    style: TextStyle(color: kMuted, fontSize: 12))
              else
                Chips(
                  organisasiList,
                  organisasiList.indexOf(nama ?? ''),
                  (i) => setSheet(() => nama = organisasiList[i]),
                ),
              const SizedBox(height: 12),
              Btn(
                  'Simpan',
                  nama == null
                      ? null
                      : () async {
                          await FirebaseService.i.setJabatan(
                            uid: u.uid,
                            studentName: u.name,
                            jabatan: Jabatan(
                                nama == 'OSIS' ? 'osis' : 'ekskul', nama!),
                          );
                          if (sheet.mounted) Navigator.pop(sheet);
                        }),
              Btn('Cabut jabatan', () async {
                await FirebaseService.i
                    .setJabatan(uid: u.uid, studentName: u.name, jabatan: null);
                if (sheet.mounted) Navigator.pop(sheet);
              }, outlined: true),
            ],
          ),
        ),
      ),
    );
  }

  /// Admin menentukan kelas yang diajar seorang guru. Hanya kelas yang
  /// dicentang yang boleh diinput nilai/absen/catatannya.
  Future<void> _kelasAjar(BuildContext c, AppUser u) async {
    final classes = await FirebaseService.i.classesStream().first;
    final dipilih = {...u.kelasAjar};
    if (!c.mounted) return;
    await showModalBottomSheet(
      context: c,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheet) => StatefulBuilder(
        builder: (sheet, setSheet) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sheetHead(Icons.menu_book_rounded, 'Kelas yang diajar ${u.name}',
                  'Guru hanya bisa menginput nilai, absen, dan catatan untuk kelas yang dicentang.'),
              const SizedBox(height: 12),
              _PilihChips(
                [for (final k in classes) k.nama],
                dipilih,
                (nama, on) => setSheet(
                    () => on ? dipilih.add(nama) : dipilih.remove(nama)),
                emptyText:
                    'Belum ada kelas. Tambahkan dulu di tab Kelas & Siswa.',
              ),
              const SizedBox(height: 16),
              Btn('Simpan kelas ajar', () async {
                await FirebaseService.i.setKelasAjar(
                    uid: u.uid, kelasAjar: dipilih.toList()..sort());
                if (sheet.mounted) Navigator.pop(sheet);
                if (c.mounted) toast(c, 'Kelas ajar ${u.name} diperbarui');
              }),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _waliKelas(BuildContext c, AppUser u) async {
    final classes = await FirebaseService.i.classesStream().first;
    if (!c.mounted) return;
    await showModalBottomSheet(
      context: c,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheet) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sheetHead(Icons.supervisor_account_rounded,
                'Wali kelas untuk ${u.name}', 'Pilih kelas yang diwalikan.'),
            const SizedBox(height: 8),
            if (classes.isEmpty)
              const Text('Belum ada kelas.',
                  style: TextStyle(color: kMuted, fontSize: 12))
            else
              for (final k in classes)
                tileCard(
                  icon: Icons.school_rounded,
                  title: k.nama,
                  sub: k.waliKelasName.isEmpty
                      ? 'Belum ada wali kelas'
                      : k.waliKelasName,
                  bg: u.waliKelas == k.nama ? kGreenBg : kSoft,
                  fg: u.waliKelas == k.nama ? kGreen : kPrimary,
                  trailing: u.waliKelas == k.nama
                      ? const Icon(Icons.check_circle_rounded, color: kGreen)
                      : null,
                  onTap: () async {
                    await FirebaseService.i.setWaliKelas(
                        guruUid: u.uid, guruName: u.name, kelas: k.nama);
                    if (sheet.mounted) Navigator.pop(sheet);
                  },
                ),
            const SizedBox(height: 4),
            Btn('Cabut status wali kelas', () async {
              await FirebaseService.i
                  .setWaliKelas(guruUid: u.uid, guruName: u.name, kelas: null);
              if (sheet.mounted) Navigator.pop(sheet);
            }, outlined: true),
          ],
        ),
      ),
    );
  }

  // ---------------- Kelas & siswa ----------------
  Widget _kelasSiswa(BuildContext c) => Column(children: [
        StreamBuilder<List<SchoolClass>>(
          stream: FirebaseService.i.classesStream(),
          builder: (c, snap) {
            if (snap.hasError) {
              return GalatMuatan.dari(snap.error);
            }
            final classes = snap.data ?? const <SchoolClass>[];
            return Card2(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const IconTile(Icons.groups_rounded,
                          size: 40, bg: kSoft, fg: kPrimary),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text('Kelas',
                            style: TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 14)),
                      ),
                      Pill('${classes.length}', bg: kSoft, fg: kPrimary),
                    ]),
                    const SizedBox(height: 12),
                    if (classes.isEmpty)
                      const Text('Belum ada kelas',
                          style: TextStyle(color: kMuted, fontSize: 12))
                    else
                      for (final k in classes)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(children: [
                            const Icon(Icons.class_rounded,
                                size: 16, color: kMuted),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(k.nama,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12.5)),
                            ),
                            Text(
                                k.waliKelasName.isEmpty
                                    ? 'tanpa wali'
                                    : k.waliKelasName,
                                style: const TextStyle(
                                    color: kMuted, fontSize: 11.5)),
                          ]),
                        ),
                    const SizedBox(height: 2),
                    _AksiChip(Icons.add_rounded, 'Tambah kelas',
                        () => _tambahKelas(c)),
                  ]),
            );
          },
        ),
        StreamBuilder<List<Student>>(
          stream: FirebaseService.i.studentsStream(),
          builder: (c, snap) {
            if (snap.hasError) {
              return GalatMuatan.dari(snap.error);
            }
            if (!snap.hasData) {
              return const TundaGalat(
                  child: Shimmer(child: SkeletonList(count: 4)));
            }
            final students = snap.data ?? const <Student>[];
            if (students.isEmpty) {
              return const EmptyState('🧑‍🎓', 'Belum ada siswa',
                  sub: 'Tambahkan siswa atau buat akun siswa.');
            }
            return Column(children: [
              const H('Siswa'),
              for (final s in students)
                Card2(
                  child: Row(children: [
                    const IconTile(Icons.school_rounded,
                        size: 40, bg: kSoft, fg: kPrimary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5)),
                            Text('${s.kelas} · NIS ${s.nis}',
                                style: const TextStyle(
                                    color: kMuted, fontSize: 11)),
                          ]),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded,
                          size: 18, color: kRed),
                      onPressed: () async {
                        // Hapus siswa ikut mencabut nilai & absensinya — tanya
                        // dulu sebelum jalan.
                        final ya = await konfirmasiHapus(c,
                            judul: 'Hapus siswa?',
                            pesan:
                                '${s.name} (${s.kelas} · NIS ${s.nis}) beserta datanya akan dihapus permanen.');
                        if (!ya) return;
                        await FirebaseService.i.deleteStudent(s.nis);
                        if (c.mounted) toast(c, 'Siswa dihapus');
                      },
                    ),
                  ]),
                ),
            ]);
          },
        ),
      ]);

  Future<void> _tambahKelas(BuildContext c) async {
    final ctrl = TextEditingController();
    final nama = await showDialog<String>(
      context: c,
      builder: (c) => AlertDialog(
        title: const Text('Tambah kelas'),
        content: Field('Nama kelas', controller: ctrl, hint: 'Contoh: VII A'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c), child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(c, ctrl.text.trim()),
              child: const Text('Simpan')),
        ],
      ),
    );
    if (nama == null || nama.isEmpty) return;
    await FirebaseService.i.upsertClass(SchoolClass(
      nama: nama,
      waliKelasUid: '',
      waliKelasName: '',
    ));
    if (c.mounted) toast(c, 'Kelas $nama ditambahkan');
  }
}

/// Judul kecil di dalam bottom sheet: tile ikon + judul + keterangan.
Widget _sheetHead(IconData icon, String title, String sub) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconTile(icon, size: 40, bg: kSoft, fg: kPrimary),
        const SizedBox(width: 12),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(sub,
                style: const TextStyle(
                    color: kMuted, fontSize: 11.5, height: 1.4)),
          ]),
        ),
      ],
    );

/// Chip aksi kecil di dalam kartu pengguna (Tetapkan ketua / wali kelas /
/// kelas ajar). Bukan tombol besar — biar kartunya tetap ringkas.
class _AksiChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool aktif;
  const _AksiChip(this.icon, this.label, this.onTap, {this.aktif = false});

  @override
  Widget build(BuildContext c) => Material(
        color: aktif ? kSoft : kSurface,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(kRPill),
            side: BorderSide(
                color: aktif ? kPrimary.withValues(alpha: .35) : kLine,
                width: 1.2)),
        child: InkWell(
          borderRadius: BorderRadius.circular(kRPill),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 14, color: aktif ? kPrimary : kMuted),
              const SizedBox(width: 6),
              Text(label,
                  style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: aktif ? kPrimary : kInk)),
            ]),
          ),
        ),
      );
}

/// Deretan chip pilih-banyak bergaya pill navy (kelas ajar, mapel).
class _PilihChips extends StatelessWidget {
  final List<String> items;
  final Set<String> selected;
  final void Function(String nama, bool on) onToggle;
  final String emptyText;
  const _PilihChips(this.items, this.selected, this.onToggle,
      {this.emptyText = 'Belum ada pilihan'});

  @override
  Widget build(BuildContext c) => items.isEmpty
      ? Text(emptyText, style: const TextStyle(color: kMuted, fontSize: 12))
      : Wrap(spacing: 8, runSpacing: 8, children: [
          for (final s in items)
            _PilihChip(s, selected.contains(s), (on) => onToggle(s, on)),
        ]);
}

class _PilihChip extends StatelessWidget {
  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;
  const _PilihChip(this.label, this.selected, this.onSelected);

  @override
  Widget build(BuildContext c) => Material(
        color: selected ? kPrimary : kSurface,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(kRPill),
            side: BorderSide(color: selected ? kPrimary : kLine, width: 1.2)),
        child: InkWell(
          borderRadius: BorderRadius.circular(kRPill),
          onTap: () => onSelected(!selected),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (selected) ...[
                const Icon(Icons.check_rounded, size: 14, color: Colors.white),
                const SizedBox(width: 5),
              ],
              Text(label,
                  style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : kMuted)),
            ]),
          ),
        ),
      );
}

/// Form pembuatan akun oleh admin (PRD F12).
class AkunForm extends StatefulWidget {
  const AkunForm({super.key});
  @override
  State<AkunForm> createState() => _AkunFormState();
}

class _AkunFormState extends State<AkunForm> {
  final name = TextEditingController();
  final email = TextEditingController();
  final pass = TextEditingController();
  final nis = TextEditingController();
  final nip = TextEditingController();
  final phone = TextEditingController();
  Role role = Role.siswa;
  String? kelas;
  String? waliKelas;

  // Penanda kolom: hanya kolom yang ditolak yang jadi merah + bergetar.
  final _cNama = Kolom('Nama lengkap');
  final _cEmail = Kolom('Email sekolah');
  final _cSandi = Kolom('Password awal');
  final _cNis = Kolom('NIS');
  final Set<String> mapel = {};
  final Set<String> kelasAjar = {};
  bool busy = false;

  @override
  Widget build(BuildContext c) => AppPage('Buat akun', [
        const Card2(
          color: kLavenderBg,
          border: kLine,
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.info_outline_rounded, size: 16, color: kMuted),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Akun siswa, guru, admin, dan koperasi dibuat oleh admin. Wali murid mendaftar sendiri.',
                style: TextStyle(color: kMuted, fontSize: 11.5, height: 1.45),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 4),
        const SectionHead('Peran akun'),
        Chips(
          [Role.siswa, Role.guru, Role.admin, Role.koperasi]
              .map(roleLabel)
              .toList(),
          [Role.siswa, Role.guru, Role.admin, Role.koperasi].indexOf(role),
          (i) => setState(() =>
              role = [Role.siswa, Role.guru, Role.admin, Role.koperasi][i]),
        ),
        const SizedBox(height: 8),
        const SectionHead('Data akun'),
        Field('Nama lengkap', controller: name, kolom: _cNama),
        Field('Email sekolah',
            controller: email,
            hint: 'nama@$kDomainSekolah',
            keyboardType: TextInputType.emailAddress,
            kolom: _cEmail),
        Field('Password awal',
            controller: pass, hint: 'Minimal $kMinSandi karakter', kolom: _cSandi),
        Field('Nomor HP (opsional)', controller: phone),
        if (role == Role.siswa) ...[
          Field('NIS', controller: nis, kolom: _cNis),
          _kelasDropdown(
              c, 'Kelas siswa', kelas, (v) => setState(() => kelas = v)),
        ],
        if (role == Role.guru) ...[
          Field('NIP (opsional)', controller: nip),
          const SizedBox(height: 4),
          const SectionHead('Mapel yang diampu'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final m in mapelList)
              _PilihChip(
                  m,
                  mapel.contains(m),
                  (on) => setState(() {
                        if (on) {
                          mapel.add(m);
                        } else {
                          mapel.remove(m);
                        }
                      })),
          ]),
          const SizedBox(height: 12),
          const SectionHead('Kelas yang diajar'),
          StreamBuilder<List<SchoolClass>>(
            stream: FirebaseService.i.classesStream(),
            builder: (c, snap) {
              if (snap.hasError) {
                return GalatMuatan.dari(snap.error);
              }
              final classes = snap.data ?? const <SchoolClass>[];
              return _PilihChips(
                [for (final k in classes) k.nama],
                kelasAjar,
                (nama, on) => setState(() {
                  if (on) {
                    kelasAjar.add(nama);
                  } else {
                    kelasAjar.remove(nama);
                  }
                }),
                emptyText: 'Belum ada kelas',
              );
            },
          ),
          const SizedBox(height: 12),
          _kelasDropdown(c, 'Jadikan wali kelas (opsional)', waliKelas,
              (v) => setState(() => waliKelas = v)),
        ],
        const SizedBox(height: 10),
        Btn(busy ? 'Membuat akun...' : 'Buat akun', busy ? null : _save),
      ]);

  Widget _kelasDropdown(BuildContext c, String label, String? value,
          ValueChanged<String?> onChanged) =>
      StreamBuilder<List<SchoolClass>>(
        stream: FirebaseService.i.classesStream(),
        builder: (c, snap) {
          if (snap.hasError) {
            return GalatMuatan.dari(snap.error);
          }
          final items = (snap.data ?? []).map((e) => e.nama).toList();
          return DropdownButtonFormField<String>(
            initialValue: items.contains(value) ? value : null,
            isExpanded: true,
            decoration: InputDecoration(labelText: label),
            items: [
              for (final k in items) DropdownMenuItem(value: k, child: Text(k)),
            ],
            onChanged: onChanged,
          );
        },
      );

  Future<void> _save() async {
    // Periksa kolom satu per satu: yang salah saja yang ditandai merah.
    final salah = periksa({
      _cNama: salahWajib(name.text, 'Nama lengkap', min: 3),
      _cEmail: salahEmail(email.text),
      _cSandi: salahSandi(pass.text),
      if (role == Role.siswa) _cNis: salahWajib(nis.text, 'NIS'),
    });
    if (!salah.cocok) {
      toast(context, salah.pesan);
      return;
    }
    if (role == Role.siswa && kelas == null) {
      toast(context, 'Kelas siswa wajib dipilih');
      return;
    }
    setState(() => busy = true);
    try {
      await FirebaseService.i.createAccount(
        name: name.text.trim(),
        email: email.text.trim(),
        password: pass.text.trim(),
        role: role,
        nis: nis.text.trim(),
        kelas: kelas,
        nip: nip.text.trim(),
        mapel: mapel.toList(),
        kelasAjar: kelasAjar.toList(),
        waliKelas: waliKelas,
        phone: phone.text.trim().isEmpty ? null : phone.text.trim(),
      );
      if (!mounted) return;
      Navigator.pop(context);
      toast(context, 'Akun ${name.text.trim()} dibuat');
    } catch (e) {
      if (mounted) {
        toast(
            context,
            e.toString().contains('email-already-in-use')
                ? 'Email sudah terdaftar'
                : pesanGalat(e));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}
