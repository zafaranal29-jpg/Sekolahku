import 'package:flutter/material.dart';

import 'package:sekolahku/core/theme.dart';
import 'package:sekolahku/models/academic.dart';
import 'package:sekolahku/models/role.dart';
import 'package:sekolahku/models/user.dart';
import 'package:sekolahku/services/firebase_service.dart';
import 'package:sekolahku/widgets/widgets.dart';

/// Manajemen pengguna, kelas, siswa, dan jabatan (PRD F12, F15).
class PenggunaScreen extends StatefulWidget {
  final int initialTab;
  const PenggunaScreen({super.key, this.initialTab = 0});
  @override
  State<PenggunaScreen> createState() => _PenggunaScreenState();
}

class _PenggunaScreenState extends State<PenggunaScreen> {
  late int tab = widget.initialTab;
  String roleFilter = 'Semua';

  @override
  Widget build(BuildContext c) => AppPage(
        'Manajemen',
        [
          Chips(['Pengguna', 'Kelas & Siswa'], tab, (i) => setState(() => tab = i)),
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

  // ---------------- Pengguna ----------------
  Widget _pengguna(BuildContext c) => Column(children: [
        Chips(
          ['Semua', ...Role.values.map(roleLabel)],
          ['Semua', ...Role.values.map(roleLabel)].indexOf(roleFilter),
          (i) => setState(() =>
              roleFilter = ['Semua', ...Role.values.map(roleLabel)][i]),
        ),
        const SizedBox(height: 4),
        StreamBuilder<List<AppUser>>(
          stream: FirebaseService.i.usersStream(),
          builder: (c, snap) {
            if (!snap.hasData) return const LoadingBox();
            final list = (snap.data ?? [])
                .where((u) =>
                    roleFilter == 'Semua' || roleLabel(u.role) == roleFilter)
                .toList();
            if (list.isEmpty) {
              return const EmptyState('👥', 'Belum ada pengguna');
            }
            return Column(children: [
              for (final u in list) _userCard(c, u),
            ]);
          },
        ),
      ]);

  Widget _userCard(BuildContext c, AppUser u) => Card2(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Emoji(roleEmoji(u.role), size: 44),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(u.name,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text('${roleLabel(u.role)} · ${u.infoLine}',
                        style: const TextStyle(color: kMuted, fontSize: 11)),
                    Text(u.email,
                        style: const TextStyle(color: kMuted, fontSize: 11)),
                  ]),
            ),
            Switch(
              value: u.active,
              activeThumbColor: kPrimary,
              onChanged: (v) async {
                await FirebaseService.i.setUserActive(uid: u.uid, active: v);
                if (c.mounted) {
                  toast(c, v ? '${u.name} diaktifkan' : '${u.name} dinonaktifkan');
                }
              },
            ),
          ]),
          if (u.role == Role.siswa || u.role == Role.guru)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Wrap(spacing: 6, runSpacing: 6, children: [
                if (u.role == Role.siswa)
                  ActionChip(
                    label: Text(u.jabatan == null
                        ? 'Tetapkan ketua'
                        : u.jabatan!.label),
                    onPressed: () => _jabatan(c, u),
                  ),
                if (u.role == Role.guru)
                  ActionChip(
                    label: Text(u.waliKelas == null
                        ? 'Tetapkan wali kelas'
                        : 'Wali kelas ${u.waliKelas}'),
                    onPressed: () => _waliKelas(c, u),
                  ),
                if (u.role == Role.guru)
                  ActionChip(
                    label: Text(u.kelasAjar.isEmpty
                        ? 'Kelas ajar: belum diatur'
                        : 'Kelas ajar (${u.kelasAjar.length})'),
                    onPressed: () => _kelasAjar(c, u),
                  ),
              ]),
            ),
        ]),
      );

  Future<void> _jabatan(BuildContext c, AppUser u) async {
    String? nama = u.jabatan?.nama;
    await showModalBottomSheet(
      context: c,
      builder: (sheet) => Padding(
        padding: const EdgeInsets.all(20),
        child: StatefulBuilder(
          builder: (sheet, setSheet) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Jabatan untuk ${u.name}',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final o in organisasiList)
                  ChoiceChip(
                    label: Text(o),
                    selected: nama == o,
                    showCheckmark: false,
                    selectedColor: kPrimary,
                    labelStyle:
                        TextStyle(color: nama == o ? Colors.white : kInk),
                    onSelected: (_) => setSheet(() => nama = o),
                  ),
              ]),
              const SizedBox(height: 10),
              Btn('Simpan', () async {
                if (nama == null) return;
                await FirebaseService.i.setJabatan(
                  uid: u.uid,
                  studentName: u.name,
                  jabatan: Jabatan(
                      nama == 'OSIS' ? 'osis' : 'ekskul', nama!),
                );
                if (sheet.mounted) Navigator.pop(sheet);
              }),
              Btn('Cabut jabatan', () async {
                await FirebaseService.i.setJabatan(
                    uid: u.uid, studentName: u.name, jabatan: null);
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
      builder: (sheet) => StatefulBuilder(
        builder: (sheet, setSheet) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Kelas yang diajar ${u.name}',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              const Text(
                'Guru hanya bisa menginput nilai, absen, dan catatan untuk kelas yang dicentang.',
                style: TextStyle(color: kMuted, fontSize: 12),
              ),
              const SizedBox(height: 10),
              if (classes.isEmpty)
                const Text('Belum ada kelas. Tambahkan dulu di tab Kelas & Siswa.',
                    style: TextStyle(color: kMuted, fontSize: 12))
              else
                Wrap(spacing: 6, runSpacing: 6, children: [
                  for (final k in classes)
                    FilterChip(
                      label: Text(k.nama, style: const TextStyle(fontSize: 11)),
                      selected: dipilih.contains(k.nama),
                      onSelected: (v) => setSheet(() {
                        if (v) {
                          dipilih.add(k.nama);
                        } else {
                          dipilih.remove(k.nama);
                        }
                      }),
                    ),
                ]),
              const SizedBox(height: 12),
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
      builder: (sheet) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Wali kelas untuk ${u.name}',
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            for (final k in classes)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Emoji('🏫', size: 40),
                title: Text(k.nama),
                subtitle: Text(k.waliKelasName.isEmpty
                    ? 'Belum ada wali kelas'
                    : k.waliKelasName),
                trailing: u.waliKelas == k.nama
                    ? const Icon(Icons.check_circle, color: kGreen)
                    : null,
                onTap: () async {
                  await FirebaseService.i.setWaliKelas(
                      guruUid: u.uid, guruName: u.name, kelas: k.nama);
                  if (sheet.mounted) Navigator.pop(sheet);
                },
              ),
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
            final classes = snap.data ?? const <SchoolClass>[];
            return Card2(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Kelas',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    if (classes.isEmpty)
                      const Text('Belum ada kelas',
                          style: TextStyle(color: kMuted, fontSize: 12))
                    else
                      for (final k in classes)
                        kv(k.nama,
                            k.waliKelasName.isEmpty ? 'tanpa wali' : k.waliKelasName),
                    const SizedBox(height: 4),
                    TextButton(
                        onPressed: () => _tambahKelas(c),
                        child: const Text('+ Tambah kelas')),
                  ]),
            );
          },
        ),
        StreamBuilder<List<Student>>(
          stream: FirebaseService.i.studentsStream(),
          builder: (c, snap) {
            if (!snap.hasData) return const LoadingBox();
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
                    const Emoji('🧑‍🎓', size: 40),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600)),
                            Text('${s.kelas} · NIS ${s.nis}',
                                style: const TextStyle(
                                    color: kMuted, fontSize: 11)),
                          ]),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline,
                          size: 18, color: kMuted),
                      onPressed: () async {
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
        content: TextField(
            controller: ctrl,
            decoration: const InputDecoration(hintText: 'Contoh: VII A')),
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
  final Set<String> mapel = {};
  final Set<String> kelasAjar = {};
  bool busy = false;

  @override
  Widget build(BuildContext c) => AppPage('Buat akun', [
        const Text(
          'Akun siswa, guru, admin, dan koperasi dibuat oleh admin. Wali murid mendaftar sendiri.',
          style: TextStyle(color: kMuted, fontSize: 12),
        ),
        const SizedBox(height: 8),
        Chips(
          [Role.siswa, Role.guru, Role.admin, Role.koperasi].map(roleLabel).toList(),
          [Role.siswa, Role.guru, Role.admin, Role.koperasi].indexOf(role),
          (i) => setState(() =>
              role = [Role.siswa, Role.guru, Role.admin, Role.koperasi][i]),
        ),
        Field('Nama lengkap', controller: name),
        Field('Email', controller: email),
        Field('Password awal', controller: pass),
        Field('Nomor HP (opsional)', controller: phone),
        if (role == Role.siswa) ...[
          Field('NIS', controller: nis),
          _kelasDropdown(c, 'Kelas siswa', kelas,
              (v) => setState(() => kelas = v)),
        ],
        if (role == Role.guru) ...[
          Field('NIP (opsional)', controller: nip),
          const SizedBox(height: 4),
          const Text('Mapel yang diampu',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final m in mapelList)
              FilterChip(
                label: Text(m, style: const TextStyle(fontSize: 11)),
                selected: mapel.contains(m),
                onSelected: (v) => setState(() {
                  if (v) {
                    mapel.add(m);
                  } else {
                    mapel.remove(m);
                  }
                }),
              ),
          ]),
          const SizedBox(height: 10),
          const Text('Kelas yang diajar',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
          const SizedBox(height: 6),
          StreamBuilder<List<SchoolClass>>(
            stream: FirebaseService.i.classesStream(),
            builder: (c, snap) {
              final classes = snap.data ?? const <SchoolClass>[];
              if (classes.isEmpty) {
                return const Text('Belum ada kelas',
                    style: TextStyle(color: kMuted, fontSize: 12));
              }
              return Wrap(spacing: 6, runSpacing: 6, children: [
                for (final k in classes)
                  FilterChip(
                    label: Text(k.nama, style: const TextStyle(fontSize: 11)),
                    selected: kelasAjar.contains(k.nama),
                    onSelected: (v) => setState(() {
                      if (v) {
                        kelasAjar.add(k.nama);
                      } else {
                        kelasAjar.remove(k.nama);
                      }
                    }),
                  ),
              ]);
            },
          ),
          const SizedBox(height: 8),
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
    if (name.text.trim().isEmpty ||
        email.text.trim().isEmpty ||
        pass.text.trim().length < 6) {
      toast(context, 'Nama, email, dan password (min. 6) wajib diisi');
      return;
    }
    if (role == Role.siswa && (nis.text.trim().isEmpty || kelas == null)) {
      toast(context, 'NIS dan kelas siswa wajib diisi');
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
        toast(context,
            e.toString().contains('email-already-in-use')
                ? 'Email sudah terdaftar'
                : 'Gagal: $e');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}
