// Halaman Profil: identitas, akun (foto/nama/HP/sandi), anak tertaut (wali),
// preferensi notifikasi, bantuan, dan keluar.
import 'package:flutter/material.dart';

import 'package:sekolahku/core/theme.dart';
import 'package:sekolahku/models/academic.dart';
import 'package:sekolahku/models/role.dart';
import 'package:sekolahku/models/session.dart';
import 'package:sekolahku/models/user.dart';
import 'package:sekolahku/services/firebase_service.dart';
import 'package:sekolahku/views/auth/auth_screen.dart';
import 'package:sekolahku/views/layanan/layanan_screen.dart';
import 'package:sekolahku/widgets/photo_picker.dart';
import 'package:sekolahku/widgets/skeleton.dart';
import 'package:sekolahku/widgets/widgets.dart';

class ProfilScreen extends StatelessWidget {
  /// Kalau diisi (dipakai widget test / pratinjau), data langsung dipakai
  /// tanpa membaca Firestore.
  final AppUser? user;
  const ProfilScreen({super.key, this.user});

  @override
  Widget build(BuildContext c) {
    if (user != null) return _ProfilBody(user: user!);
    return _stream(c);
  }

  Widget _stream(BuildContext c) {
    // Hanya dokumen milik sendiri: `usersStream()` membaca seluruh koleksi dan
    // ditolak aturan Firestore untuk siswa (layar jadi "tidak punya akses").
    final uid = Session.uid ?? '';
    if (uid.isEmpty) {
      final me = Session.user;
      if (me == null) {
        return const AppPage('Profil', [Shimmer(child: SkeletonProfile())]);
      }
      return _ProfilBody(user: me);
    }
    return StreamBuilder<AppUser?>(
      stream: FirebaseService.i.meStream(uid),
      builder: (c, snap) {
        if (snap.hasError) {
          return GalatMuatan.dari(snap.error);
        }
        final me = snap.data ?? Session.user;
        if (me == null) {
          return const AppPage('Profil', [Shimmer(child: SkeletonProfile())]);
        }
        return _ProfilBody(user: me);
      },
    );
  }
}

class _ProfilBody extends StatelessWidget {
  final AppUser user;
  const _ProfilBody({required this.user});

  @override
  Widget build(BuildContext c) {
    final initial = user.name.trim().isEmpty
        ? '?'
        : user.name.trim().characters.first.toUpperCase();
    return AppPage.named('Profil', back: true, children: [
      // ------------------------------------------------ kartu identitas
      GCard(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
        child: Column(children: [
          Row(children: [
            _Avatar(user: user, initial: initial, onTap: () => _fotoSheet(c)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17.5,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(user.email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 11.5)),
                    const SizedBox(height: 8),
                    Wrap(spacing: 6, runSpacing: 6, children: [
                      Pill(roleLabel(user.role),
                          bg: Colors.white24, fg: Colors.white),
                      if (user.infoLine.isNotEmpty)
                        Pill(user.infoLine,
                            bg: Colors.white.withValues(alpha: .10),
                            fg: Colors.white70),
                    ]),
                  ]),
            ),
          ]),
          const SizedBox(height: 14),
          Material(
            color: Colors.white.withValues(alpha: .12),
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _fotoSheet(c),
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child:
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.photo_camera_outlined,
                      size: 17, color: Colors.white),
                  SizedBox(width: 8),
                  Text('Ganti foto profil',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700)),
                ]),
              ),
            ),
          ),
        ]),
      ),

      // ------------------------------------------------------- akun
      const SectionHead('Akun'),
      tileCard(
        icon: Icons.badge_outlined,
        title: 'Nama tampilan',
        sub: user.name,
        onTap: () => _namaDialog(c, user),
      ),
      tileCard(
        icon: Icons.phone_iphone_rounded,
        title: 'Nomor HP',
        sub: (user.phone ?? '').isEmpty ? 'Belum diisi' : user.phone!,
        bg: kGreenBg,
        fg: kGreen,
        onTap: () => _hpDialog(c, user),
      ),
      tileCard(
        icon: Icons.lock_outline_rounded,
        title: 'Ganti kata sandi',
        sub: 'Verifikasi sandi lama, lalu buat sandi baru',
        bg: kYellowBg,
        fg: kAmber,
        onTap: () => _sandiSheet(c, user),
      ),
      tileCard(
        icon: Icons.alternate_email_rounded,
        title: 'Email',
        sub: user.email,
        trailing: const Pill('Tetap', bg: kSoft, fg: kPrimary),
        // Email dipakai untuk login, jadi tidak bisa diubah dari aplikasi.
        onTap: () => toast(c, 'Email login tidak bisa diubah dari aplikasi'),
      ),

      // ------------------------------------------- anak tertaut (wali)
      if (user.role == Role.wali) ...[
        const SectionHead('Anak tertaut'),
        _AnakTertaut(uid: user.uid),
      ],

      // -------------------------------------------------- preferensi
      const SectionHead('Preferensi'),
      _NotifPref(
          user: user,
          kunci: 'mading',
          label: 'Mading & pengumuman',
          sub: 'Info sekolah, posting guru, dan pengumuman kelas'),
      _NotifPref(
          user: user,
          kunci: 'nilai',
          label: 'Nilai',
          sub: 'Notifikasi saat guru menambahkan nilai baru'),
      _NotifPref(
          user: user,
          kunci: 'absen',
          label: 'Absensi',
          sub: 'Pemberitahuan ketidakhadiran dan rekap kehadiran'),
      _NotifPref(
          user: user,
          kunci: 'pesanan',
          label: 'Pesanan koperasi',
          sub: 'Status pesanan siap diambil atau dibatalkan'),

      // --------------------------------------------- bantuan & info
      const SectionHead('Bantuan & info'),
      tileCard(
        icon: Icons.support_agent_rounded,
        title: 'Pusat layanan',
        sub: 'Pengaduan fasilitas, aspirasi, lost & found',
        bg: kGreenBg,
        fg: kGreen,
        onTap: () => go(c, const LayananScreen()),
      ),
      tileCard(
        icon: Icons.menu_book_outlined,
        title: 'Panduan & FAQ',
        sub: 'Cara pakai aplikasi dan pertanyaan yang sering muncul',
        onTap: () => _panduanDialog(c),
      ),
      tileCard(
        icon: Icons.chat_bubble_outline_rounded,
        title: 'Kontak sekolah',
        sub: 'Tata usaha · 0812-0000-0000 · Senin–Jumat 07.00–15.00',
        bg: kLavenderBg,
        fg: kAccent,
        onTap: () => _kontakDialog(c),
      ),
      tileCard(
        icon: Icons.privacy_tip_outlined,
        title: 'Kebijakan privasi',
        sub: 'Data apa yang disimpan dan siapa yang bisa melihat',
        onTap: () => _privasiDialog(c),
      ),
      tileCard(
        icon: Icons.info_outline_rounded,
        title: 'Tentang aplikasi',
        sub: 'Versi aplikasi & info sekolah',
        bg: kSoft,
        onTap: () => tentangAppDialog(c),
      ),

      const SizedBox(height: 16),
      Btn('Keluar', () => _keluarDialog(c), outlined: true),
      const SizedBox(height: 8),
      const Center(
        child: Text('SekolahKu · v1.0 · TA 2025/2026',
            style: TextStyle(color: kMuted, fontSize: 11)),
      ),
    ]);
  }
}

// =====================================================================
// AVATAR
// =====================================================================

class _Avatar extends StatelessWidget {
  final AppUser user;
  final String initial;
  final VoidCallback onTap;
  const _Avatar(
      {required this.user, required this.initial, required this.onTap});

  @override
  Widget build(BuildContext c) {
    final url = (user.photoUrl ?? '').trim();
    return GestureDetector(
      onTap: onTap,
      child: Stack(clipBehavior: Clip.none, children: [
        Container(
          width: 66,
          height: 66,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .16),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white24),
          ),
          clipBehavior: Clip.antiAlias,
          child: url.isEmpty
              ? Center(
                  child: Text(initial,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 25,
                          fontWeight: FontWeight.w800)),
                )
              : Image.network(url,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Center(
                      child: Text(initial,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 25,
                              fontWeight: FontWeight.w800)))),
        ),
        Positioned(
          right: -2,
          bottom: -2,
          child: Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: kPrimary, width: 1.5)),
            child: const Icon(Icons.edit, size: 12, color: kPrimary),
          ),
        ),
      ]),
    );
  }
}

// =====================================================================
// SHEET / DIALOG PROFIL
// =====================================================================

/// Sheet pilih + unggah foto profil (disimpan ke Supabase / Storage).
void _fotoSheet(BuildContext c) => showModalBottomSheet(
      context: c,
      isScrollControlled: true,
      backgroundColor: kSurface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (s) => Padding(
        padding: EdgeInsets.fromLTRB(
            20, 18, 20, MediaQuery.viewInsetsOf(s).bottom + 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Foto profil',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          const Text(
              'Foto tampil di beranda, daftar guru, dan komentar mading.',
              textAlign: TextAlign.center,
              style: TextStyle(color: kMuted, fontSize: 12, height: 1.4)),
          const SizedBox(height: 14),
          PhotoPicker(
            folder: 'avatar',
            initialUrl: Session.user?.photoUrl,
            onChanged: (url) async {
              try {
                await FirebaseService.i
                    .updateProfile(uid: Session.uid!, photoUrl: url ?? '');
                await _refreshMe();
                if (s.mounted) {
                  Navigator.pop(s);
                  toast(
                      c,
                      url == null
                          ? 'Foto profil dihapus'
                          : 'Foto profil diperbarui');
                }
              } catch (e) {
                if (s.mounted) toast(s, 'Gagal menyimpan foto');
              }
            },
          ),
          const SizedBox(height: 6),
        ]),
      ),
    );

Future<void> _refreshMe() async {
  final uid = Session.uid;
  if (uid == null) return;
  final fresh = await FirebaseService.i.userOnce(uid);
  if (fresh != null) Session.user = fresh;
}

/// Dialog isian yang ringkas & mendatar: label di kiri, kolom di kanan,
/// tombol dalam satu baris. AlertDialog bawaan menumpuk judul + label + kolom
/// + tombol ke bawah, jadi di layar HP terlihat tinggi dan sempit.
void _dialogIsian(
  BuildContext c, {
  required String judul,
  required String label,
  required TextEditingController ctrl,
  required IconData ikon,
  required String hint,
  required Future<void> Function(String nilai) simpan,
  String? catatan,
  TextInputType? keyboardType,
  int minPanjang = 0,
}) {
  showDialog(
    context: c,
    builder: (d) => Dialog(
      backgroundColor: kSurface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 430),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            // ------------------------------------------------ judul + tutup
            Row(children: [
              Expanded(
                child: Text(judul,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w800)),
              ),
              InkWell(
                onTap: () => Navigator.pop(d),
                borderRadius: BorderRadius.circular(99),
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.close_rounded, size: 18, color: kMuted),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            // ------------------------------------ label kiri, kolom kanan
            Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              SizedBox(
                width: 78,
                child: Text(label,
                    style: const TextStyle(
                        color: kMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w700)),
              ),
              Expanded(
                child: TextField(
                  controller: ctrl,
                  autofocus: true,
                  keyboardType: keyboardType,
                  textInputAction: TextInputAction.done,
                  style: const TextStyle(fontSize: 13.5),
                  decoration: InputDecoration(
                    hintText: hint,
                    isDense: true,
                    filled: true,
                    fillColor: kField,
                    prefixIcon: Icon(ikon, size: 17, color: kMuted),
                    prefixIconConstraints:
                        const BoxConstraints(minWidth: 38, minHeight: 38),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 12),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none),
                  ),
                  onSubmitted: (_) async {
                    final v = ctrl.text.trim();
                    if (v.length < minPanjang) return;
                    await simpan(v);
                    if (d.mounted) Navigator.pop(d);
                  },
                ),
              ),
            ]),
            if (catatan != null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(left: 78),
                  child: Text(catatan,
                      style: const TextStyle(color: kMuted, fontSize: 10.5)),
                ),
              ),
            ],
            const SizedBox(height: 12),
            // ------------------------------------------------------- aksi
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              TextButton(
                  onPressed: () => Navigator.pop(d),
                  style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact),
                  child: const Text('Batal',
                      style: TextStyle(
                          color: kMuted, fontWeight: FontWeight.w700))),
              const SizedBox(width: 4),
              FilledButton(
                onPressed: () async {
                  final v = ctrl.text.trim();
                  if (v.length < minPanjang) {
                    toast(c, '$label minimal $minPanjang karakter');
                    return;
                  }
                  await simpan(v);
                  if (d.mounted) Navigator.pop(d);
                },
                style: FilledButton.styleFrom(
                    backgroundColor: kPrimary,
                    visualDensity: VisualDensity.compact,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11))),
                child: const Text('Simpan',
                    style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ]),
          ]),
        ),
      ),
    ),
  );
}

void _namaDialog(BuildContext c, AppUser u) {
  final ctrl = TextEditingController(text: u.name);
  _dialogIsian(
    c,
    judul: 'Nama tampilan',
    label: 'Nama',
    ctrl: ctrl,
    ikon: Icons.person_outline_rounded,
    hint: 'Nama lengkap',
    minPanjang: 3,
    simpan: (v) async {
      await FirebaseService.i.updateProfile(uid: u.uid, name: v);
      await _refreshMe();
      toast(c, 'Nama diperbarui');
    },
  );
}

void _hpDialog(BuildContext c, AppUser u) {
  final ctrl = TextEditingController(text: u.phone ?? '');
  _dialogIsian(
    c,
    judul: 'Nomor HP',
    label: 'Nomor',
    ctrl: ctrl,
    ikon: Icons.phone_iphone_rounded,
    hint: '08xxxxxxxxxx',
    keyboardType: TextInputType.phone,
    minPanjang: 9,
    catatan: 'Dipakai untuk dihubungi wali kelas.',
    simpan: (v) async {
      await FirebaseService.i.updateProfile(uid: u.uid, phone: v);
      await _refreshMe();
      toast(c, 'Nomor HP diperbarui');
    },
  );
}

/// Sheet ganti kata sandi: verifikasi sandi lama → sandi baru.
void _sandiSheet(BuildContext c, AppUser u) {
  final lama = TextEditingController();
  final baru = TextEditingController();
  final ulang = TextEditingController();
  bool sibuk = false;
  showModalBottomSheet(
    context: c,
    isScrollControlled: true,
    backgroundColor: kSurface,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (s) => Padding(
      padding: EdgeInsets.fromLTRB(
          20, 18, 20, MediaQuery.viewInsetsOf(s).bottom + 24),
      child: StatefulBuilder(
        builder: (s, setSheet) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Ganti kata sandi',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text('Masukkan sandi lama untuk memastikan ini benar Anda.',
                style: TextStyle(color: kMuted, fontSize: 12, height: 1.4)),
            const SizedBox(height: 14),
            Field('Kata sandi lama', controller: lama, obscure: true),
            Field('Kata sandi baru',
                controller: baru, obscure: true, hint: 'Minimal 6 karakter'),
            Field('Ulangi kata sandi baru', controller: ulang, obscure: true),
            Btn(sibuk ? 'Menyimpan…' : 'Simpan sandi baru', () async {
              if (sibuk) return;
              if (baru.text.length < 6) {
                toast(s, 'Sandi baru minimal 6 karakter');
                return;
              }
              if (baru.text != ulang.text) {
                toast(s, 'Ulangi sandi belum sama');
                return;
              }
              setSheet(() => sibuk = true);
              try {
                await FirebaseService.i.changePassword(
                    currentPassword: lama.text, newPassword: baru.text);
                if (s.mounted) {
                  Navigator.pop(s);
                  toast(c, 'Kata sandi berhasil diganti');
                }
              } catch (e) {
                final msg = e.toString();
                final jelas = msg.contains('wrong-password') ||
                        msg.contains('invalid-credential')
                    ? 'Sandi lama salah'
                    : 'Gagal mengganti sandi, coba lagi';
                setSheet(() => sibuk = false);
                toast(s, jelas);
              }
            }),
            TextButton(
                onPressed: () async {
                  try {
                    await FirebaseService.i.sendResetEmail(u.email);
                    if (s.mounted) {
                      Navigator.pop(s);
                      toast(c, 'Tautan reset dikirim ke ${u.email}');
                    }
                  } catch (_) {
                    toast(s, 'Gagal mengirim email reset');
                  }
                },
                child: const Center(
                  child: Text('Lupa sandi lama? Kirim tautan reset ke email',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: kAccent,
                          fontSize: 12,
                          fontWeight: FontWeight.w700)),
                )),
          ],
        ),
      ),
    ),
  );
}

// =====================================================================
// ANAK TERTAUT (WALI)
// =====================================================================

class _AnakTertaut extends StatelessWidget {
  final String uid;
  const _AnakTertaut({required this.uid});

  @override
  Widget build(BuildContext c) => StreamBuilder<List<ParentLink>>(
        stream: FirebaseService.i.linksForParent(uid),
        builder: (c, snap) {
          if (snap.hasError) {
            return GalatMuatan.dari(snap.error);
          }
          if (snap.connectionState == ConnectionState.waiting &&
              !snap.hasData) {
            return const Shimmer(child: SkeletonList(count: 2));
          }
          final links = snap.data ?? const <ParentLink>[];
          return Column(children: [
            if (links.isEmpty)
              const EmptyState('🔗', 'Belum ada anak tertaut',
                  sub:
                      'Ajukan tautan anak, lalu tunggu persetujuan wali kelas.')
            else
              for (final l in links)
                Card2(
                  child: Row(children: [
                    IconTile(
                        l.approved
                            ? Icons.verified_user_rounded
                            : Icons.hourglass_bottom_rounded,
                        size: 44,
                        bg: l.approved ? kGreenBg : kYellowBg,
                        fg: l.approved ? kGreen : kAmber),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l.studentName,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5)),
                            Text('Kelas ${l.kelas} · NIS ${l.nis}',
                                style: const TextStyle(
                                    color: kMuted, fontSize: 11.5)),
                          ]),
                    ),
                    Pill(l.status,
                        bg: l.approved ? kGreenBg : kYellowBg,
                        fg: l.approved ? kGreen : kAmber),
                  ]),
                ),
            const SizedBox(height: 4),
            Btn('Ajukan tautan anak', () => showAjukanTautanSheet(c),
                outlined: true),
          ]);
        },
      );
}

/// Sheet pengajuan tautan anak (dipakai Beranda wali & Profil).
void showAjukanTautanSheet(BuildContext c) {
  final nis = TextEditingController();
  final nama = TextEditingController();
  String? kelas;
  showModalBottomSheet(
    context: c,
    isScrollControlled: true,
    backgroundColor: kSurface,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, MediaQuery.viewInsetsOf(sheetContext).bottom + 20),
      child: StatefulBuilder(
        builder: (sheetContext, setSheet) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Ajukan tautan anak',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text('Wali kelas akan memverifikasi data ini.',
                style: TextStyle(color: kMuted, fontSize: 12)),
            const SizedBox(height: 12),
            Field('Nama anak', controller: nama),
            Field('NIS anak', controller: nis),
            StreamBuilder<List<SchoolClass>>(
              stream: FirebaseService.i.classesStream(),
              builder: (c2, snap) {
                if (snap.hasError) {
                  return GalatMuatan.dari(snap.error);
                }
                final items = (snap.data ?? [])
                    .map((e) => e.nama)
                    .where((e) => e.isNotEmpty)
                    .toList();
                return DropdownButtonFormField<String>(
                  initialValue: kelas,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Kelas anak',
                    filled: true,
                    fillColor: kField,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: kLine)),
                  ),
                  items: [
                    for (final k in items)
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

// =====================================================================
// PREFERENSI NOTIFIKASI
// =====================================================================

class _NotifPref extends StatefulWidget {
  final AppUser user;
  final String kunci, label, sub;
  const _NotifPref(
      {required this.user,
      required this.kunci,
      required this.label,
      required this.sub});

  @override
  State<_NotifPref> createState() => _NotifPrefState();
}

class _NotifPrefState extends State<_NotifPref> {
  /// Nilai optimistis: switch langsung berubah saat disentuh, tanpa menunggu
  /// Firestore + stream dokumen user selesai. Dulu switch terlihat "tidak
  /// bereaksi" sampai halaman ditinggal dan dibuka lagi.
  ///
  /// Nilai ini sengaja TIDAK di-reset saat dokumen user datang lagi: stream
  /// mengirim objek [AppUser] baru walau isinya sama, jadi membandingkan
  /// identitas objek akan menghapus pilihan user dan switch balik sendiri.
  bool? _lokal;

  bool get _aktif => _lokal ?? (widget.user.notifPrefs[widget.kunci] ?? true);

  @override
  Widget build(BuildContext c) {
    final aktif = _aktif;
    return Card2(
      child: Row(children: [
        IconTile(Icons.notifications_active_outlined,
            size: 42,
            bg: aktif ? kSoft : kField,
            fg: aktif ? kPrimary : kMuted),
        const SizedBox(width: 12),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.label,
                style:
                    const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            const SizedBox(height: 2),
            Text(widget.sub,
                style: const TextStyle(
                    color: kMuted, fontSize: 11.5, height: 1.35)),
          ]),
        ),
        Switch(
          value: aktif,
          activeThumbColor: kPrimary,
          onChanged: (v) async {
            setState(() => _lokal = v); // langsung terlihat
            try {
              await FirebaseService.i.setNotifPref(widget.kunci, v);
              await _refreshMe();
              if (!c.mounted) return;
              toast(
                  c,
                  v
                      ? '${widget.label} diaktifkan'
                      : '${widget.label} dimatikan');
            } catch (e) {
              if (!mounted) return;
              setState(() => _lokal = null); // gagal: balik ke nilai server
              toast(c, 'Gagal menyimpan preferensi');
            }
          },
        ),
      ]),
    );
  }
}

// =====================================================================
// BANTUAN & INFO
// =====================================================================

Widget _dialogShell(BuildContext c,
        {required String title, required List<Widget> body, String? aksi}) =>
    AlertDialog(
      backgroundColor: kSurface,
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRCard)),
      titlePadding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
      contentPadding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
      title: Text(title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
      content: SingleChildScrollView(
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: body)),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text(aksi ?? 'Tutup',
                style: const TextStyle(
                    color: kPrimary, fontWeight: FontWeight.w800))),
      ],
    );

Widget _poin(String judul, String isi) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(judul,
            style:
                const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
        const SizedBox(height: 2),
        Text(isi,
            style: const TextStyle(color: kMuted, fontSize: 12, height: 1.5)),
      ]),
    );

void _panduanDialog(BuildContext c) => showDialog(
      context: c,
      builder: (d) => _dialogShell(d, title: 'Panduan & FAQ', body: [
        _poin('Bagaimana cara melihat nilai?',
            'Buka tab Akademik, lalu pilih sub-tab Nilai. Wali murid bisa berganti anak lewat dropdown di Beranda.'),
        _poin('Kenapa akun wali masih menunggu?',
            'Pendaftaran wali butuh persetujuan wali kelas. Setelah disetujui, tautan anak aktif dan data akademik terbuka.'),
        _poin('Bagaimana cara memesan di koperasi?',
            'Pilih produk lewat tombol +, buka keranjang, lalu buat pesanan. Status pesanan ada di tab Pesanan.'),
        _poin('Lupa kata sandi?',
            'Di halaman masuk, pilih "Lupa kata sandi?" untuk menerima tautan reset lewat email.'),
        _poin('Kenapa foto tidak muncul?',
            'Pastikan koneksi internet stabil. Foto disimpan di penyimpanan awan dan dimuat saat online.'),
      ]),
    );

void _kontakDialog(BuildContext c) => showDialog(
      context: c,
      builder: (d) => _dialogShell(d, title: 'Kontak sekolah', body: [
        _poin('Tata usaha', 'Senin–Jumat, 07.00–15.00 WIB\n0812-0000-0000'),
        _poin('Wali kelas',
            'Bisa dihubungi lewat menu Layanan → Lapor & aspirasi.'),
        _poin('Darurat', 'Hubungi petugas keamanan sekolah di gerbang utama.'),
      ]),
    );

void _privasiDialog(BuildContext c) => showDialog(
      context: c,
      builder: (d) => _dialogShell(d, title: 'Kebijakan privasi', body: [
        _poin('Data yang disimpan',
            'Nama, email, NIS/NIP, kelas, nomor HP, foto profil, nilai, absensi, dan catatan guru.'),
        _poin('Siapa yang bisa melihat',
            'Siswa melihat datanya sendiri. Wali melihat data anak yang sudah tertaut. Guru melihat kelas yang diajar. Admin mengelola akun dan kelas.'),
        _poin('Foto & lampiran',
            'Disimpan di penyimpanan awan (Supabase Storage) dan hanya dibaca melalui tautan publik, tanpa menampilkan data pribadi lain.'),
        _poin('Penghapusan',
            'Akun dan data dapat dihapus atas permintaan melalui tata usaha sekolah.'),
      ]),
    );

void _keluarDialog(BuildContext c) => showDialog(
      context: c,
      builder: (d) => AlertDialog(
        backgroundColor: kSurface,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRCard)),
        title: const Text('Keluar dari aplikasi?',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        content: const Text(
            'Anda perlu memasukkan email dan kata sandi lagi untuk masuk.',
            style: TextStyle(color: kMuted, fontSize: 12.5, height: 1.5)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(d),
              child: const Text('Batal',
                  style:
                      TextStyle(color: kMuted, fontWeight: FontWeight.w700))),
          TextButton(
              onPressed: () async {
                final nav = Navigator.of(c, rootNavigator: true);
                Navigator.pop(d);
                await FirebaseService.i.logout();
                // Kembali ke halaman masuk dengan fade halus (bukan potong).
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  nav.pushAndRemoveUntil(
                    FadeSlideRoute(builder: (_) => const AuthScreen()),
                    (r) => false,
                  );
                });
              },
              child: const Text('Keluar',
                  style: TextStyle(color: kRed, fontWeight: FontWeight.w800))),
        ],
      ),
    );

/// Dialog "Tentang aplikasi" — tanpa halaman lisensi bawaan Flutter.
Future<void> tentangAppDialog(BuildContext c) => showDialog(
      context: c,
      builder: (d) => AlertDialog(
        backgroundColor: kSurface,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRCard)),
        titlePadding: const EdgeInsets.fromLTRB(22, 20, 22, 0),
        contentPadding: const EdgeInsets.fromLTRB(22, 12, 22, 0),
        actionsPadding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
        title: Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(13),
            child: Image.asset('assets/logo.png',
                width: 44, height: 44, fit: BoxFit.cover),
          ),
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
                  style: TextStyle(color: kMuted, fontSize: 12.5, height: 1.5)),
              const SizedBox(height: 14),
              kv('Versi', '1.0'),
              kv('Tahun ajaran', '2025/2026'),
              kv('Sekolah', 'SMP–SMA SekolahKu · Bekasi'),
            ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(d),
              child: const Text('Tutup',
                  style:
                      TextStyle(color: kPrimary, fontWeight: FontWeight.w800))),
        ],
      ),
    );
