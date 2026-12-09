import 'package:flutter/material.dart';

import 'package:sekolahku/core/theme.dart';
import 'package:sekolahku/models/academic.dart';
import 'package:sekolahku/core/galat.dart';
import 'package:sekolahku/core/koneksi.dart';
import 'package:sekolahku/core/validasi.dart';
import 'package:sekolahku/services/auth_service.dart';
import 'package:sekolahku/services/firebase_service.dart';
import 'package:sekolahku/views/home/logo_reveal.dart';
import 'package:sekolahku/widgets/widgets.dart';

/// Layar Masuk & Daftar Wali Murid.
///
/// Tampilan mengikuti desain Stitch "SekolahKu": latar terang berpola titik,
/// logo sekolah, badge "Portal Resmi Sekolah", form di dalam kartu putih,
/// tombol utama navy, dan catatan akun aktif.
///
/// PRD F12: hanya wali murid yang boleh mendaftar mandiri; akun role lain
/// dibuat oleh admin sekolah.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool login = true;
  bool hide = true;
  bool busy = false;

  final email = TextEditingController();
  final pass = TextEditingController();
  final name = TextEditingController();
  final phone = TextEditingController();
  final nis = TextEditingController();
  final studentName = TextEditingController();
  String? kelas;

  // Validasi per kolom: hanya kolom yang salah yang jadi merah + bergetar.
  final _cEmail = Kolom('Email sekolah');
  final _cSandi = Kolom('Kata sandi');
  final _cNama = Kolom('Nama lengkap');
  final _cHp = Kolom('Nomor HP / WhatsApp');
  final _cNamaAnak = Kolom('Nama anak');
  final _cNis = Kolom('NIS anak');
  final _cKelas = Kolom('Kelas anak');

  /// Galat dari sistem (bukan salah satu kolom), mis. akun belum diverifikasi.
  /// Tampil sebagai panel merah di atas form.
  String? galat;

  /// Pindah antara Masuk dan Daftar sekaligus membersihkan tanda merah.
  void _gantiMode(bool mauLogin) {
    setState(() {
      login = mauLogin;
      galat = null;
      for (final k in [
        _cEmail,
        _cSandi,
        _cNama,
        _cHp,
        _cNamaAnak,
        _cNis,
        _cKelas
      ]) {
        k.bersih();
      }
    });
  }

  @override
  void dispose() {
    for (final c in [email, pass, name, phone, nis, studentName]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> submit() async {
    FocusScope.of(context).unfocus();
    if (galat != null) setState(() => galat = null);

    // Tiap kolom diperiksa sendiri-sendiri: yang salah jadi merah + bergetar,
    // yang sudah benar tidak ikut disalahkan (dulu semua ditolak dengan satu
    // pesan "Lengkapi data pendaftaran wali murid" tanpa menunjuk kolomnya).
    final salah = periksa({
      _cEmail: salahEmail(email.text),
      _cSandi: salahSandi(pass.text),
      if (!login) _cNama: salahWajib(name.text, 'Nama lengkap', min: 3),
      if (!login) _cHp: salahHp(phone.text),
      if (!login)
        _cNamaAnak: salahWajib(studentName.text, 'Nama anak', min: 3),
      if (!login) _cNis: salahWajib(nis.text, 'NIS anak', min: 4),
      if (!login) _cKelas: kelas == null ? 'Pilih kelas anak' : null,
    });
    if (!salah.cocok) {
      toast(context, salah.pesan);
      return;
    }

    setState(() => busy = true);
    try {
      if (login) {
        await AuthService.i
            .login(email: email.text.trim(), password: pass.text);
        if (!mounted) return;
        // Transisi masuk: lapisan logo menutup sebentar, beranda dibuka di
        // belakangnya, lalu lapisannya memudar (lihat logo_reveal.dart).
        final nav = Navigator.of(context, rootNavigator: true);
        playLoginReveal(context, onPeak: () {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (nav.mounted) nav.pushReplacementNamed('/home');
          });
        });
      } else {
        await AuthService.i.registerWali(
          name: name.text.trim(),
          email: email.text.trim(),
          password: pass.text,
          phone: phone.text.trim(),
          nis: nis.text.trim(),
          studentName: studentName.text.trim(),
          kelas: kelas!,
        );
        if (!mounted) return;
        setState(() => login = true);
        toast(context,
            'Pendaftaran terkirim. Wali kelas akan menyetujui akun & tautan anak Anda.');
      }
    } catch (e) {
      if (mounted) _tanganiGalat(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  /// Galat dari Firebase dipetakan ke kolom yang bersangkutan; kalau kolomnya
  /// tidak bisa dipastikan, tampil sebagai panel di atas form.
  void _tanganiGalat(Object e) {
    final m = e.toString();
    if (m.contains('email-already-in-use')) {
      _cEmail.tandai('Email ini sudah terdaftar — coba Masuk memakai email ini');
      return toast(context, _cEmail.pesan!);
    }
    if (m.contains('weak-password')) {
      _cSandi.tandai('Kata sandi minimal $kMinSandi karakter');
      return toast(context, _cSandi.pesan!);
    }
    if (m.contains('invalid-email')) {
      _cEmail.tandai('Format email belum benar');
      return toast(context, _cEmail.pesan!);
    }
    if (m.contains('invalid-credential') ||
        m.contains('wrong-password') ||
        m.contains('user-not-found')) {
      // Firebase sengaja tidak memberi tahu mana yang salah, jadi keduanya
      // ditandai: pengguna tahu pasangan ini yang perlu diperiksa.
      _cEmail.tandai('Email atau kata sandi salah');
      _cSandi.tandai('Email atau kata sandi salah');
      setState(() => galat =
          'Email atau kata sandi salah. Kalau lupa, minta reset ke admin sekolah.');
      return;
    }
    if (m.contains('belum disetujui')) {
      setState(() => galat =
          'Akun ini belum disetujui wali kelas / admin sekolah. Hubungi wali kelas Anda.');
      return;
    }
    if (m.contains('permission-denied')) {
      setState(() => galat =
          'Pendaftaran ditolak server. Coba lagi sebentar lagi atau hubungi admin sekolah.');
      return;
    }
    setState(() => galat = _friendly(e));
  }

  String _friendly(Object e) {
    final m = e.toString();
    if (m.contains('belum disetujui')) {
      return 'Akun belum disetujui wali kelas / admin.';
    }
    if (m.contains('invalid-credential') ||
        m.contains('wrong-password') ||
        m.contains('user-not-found')) {
      return 'Email atau password salah.';
    }
    if (m.contains('email-already-in-use')) return 'Email sudah terdaftar.';
    if (m.contains('weak-password')) {
      return 'Password terlalu lemah (minimal 6 karakter).';
    }
    if (m.contains('invalid-email')) return 'Format email tidak valid.';
    if (m.contains('too-many-requests')) {
      return 'Terlalu banyak percobaan. Coba lagi beberapa menit lagi.';
    }
    if (m.contains('network-request-failed')) {
      return 'Gagal terhubung. Periksa koneksi internet.';
    }
    if (m.contains('permission-denied')) {
      return 'Akses ditolak. Hubungi admin sekolah.';
    }
    return 'Terjadi kesalahan. Coba lagi.';
  }

  Future<void> _lupaSandi() async {
    final ctrl = TextEditingController(text: email.text.trim());
    final kirim = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        backgroundColor: kSurface,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRCard)),
        title: const Text('Lupa kata sandi',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text(
            'Masukkan email akun sekolah Anda. Tautan untuk membuat kata sandi '
            'baru dikirim ke email itu. Kalau kotak masuk email sekolah tidak '
            'aktif, minta admin sekolah atau wali kelas mengganti kata sandi.',
            style: TextStyle(color: kMuted, fontSize: 12.5, height: 1.5),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: ctrl,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(hintText: 'Email akun'),
          ),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(d),
              child: const Text('Tutup', style: TextStyle(color: kMuted))),
          FilledButton(
              onPressed: () => Navigator.pop(d, true),
              child: const Text('Kirim')),
        ],
      ),
    );
    if (kirim != true || !mounted) return;
    final target = ctrl.text.trim();
    final salah = salahEmail(target);
    if (salah != null) {
      toast(context, salah);
      return;
    }
    // Dicatat dulu di antrean admin: akun sekolah umumnya tidak punya kotak
    // masuk nyata, jadi email reset bisa tidak pernah sampai.
    try {
      await FirebaseService.i.mintaResetSandi(target);
    } catch (_) {
      // Antrean best-effort; tautan email tetap dicoba di bawah.
    }
    try {
      await FirebaseService.i.sendResetEmail(target);
      if (!mounted) return;
      toast(
          context,
          'Kalau $target terdaftar, tautan reset sudah dikirim. '
          'Cek kotak masuk dan folder spam.');
    } catch (e) {
      if (!mounted) return;
      toast(context, _friendly(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: Stack(children: [
        const Positioned.fill(child: CustomPaint(painter: _DotGridPainter())),
        SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: login ? _loginBody() : _registerBody(),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  // ---------------------------------------------------------------- LOGIN
  Widget _loginBody() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _LogoMark(),
          const SizedBox(height: 16),
          const Center(
            child: _BadgeVerifikasi(
                icon: Icons.verified_user_outlined,
                text: 'Portal Resmi Sekolah'),
          ),
          const SizedBox(height: 18),
          const Text('Masuk ke SekolahKu',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 25, fontWeight: FontWeight.w800, height: 1.2)),
          const SizedBox(height: 8),
          const Text(
            'Komunikasi dan administrasi sekolah.',
            textAlign: TextAlign.center,
            style: TextStyle(color: kMuted, fontSize: 12.5, height: 1.55),
          ),
          const SizedBox(height: 22),
          Card2(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
            child: Column(children: [
              if (galat != null) PanelGalat(galat!),
              Field(
                // Akun SekolahKu memakai email sekolah, bukan NIS/NIP.
                'Email sekolah',
                controller: email,
                icon: Icons.mail_outline_rounded,
                hint: 'nama@$kDomainSekolah',
                keyboardType: TextInputType.emailAddress,
                kolom: _cEmail,
              ),
              Field(
                'Kata sandi',
                controller: pass,
                icon: Icons.lock_outline_rounded,
                hint: 'Masukkan kata sandi Anda',
                obscure: hide,
                kolom: _cSandi,
                labelAction: GestureDetector(
                  onTap: _lupaSandi,
                  child: const Text('Lupa kata sandi?',
                      style: TextStyle(
                          color: kAccent,
                          fontSize: 11,
                          fontWeight: FontWeight.w700)),
                ),
                suffix: IconButton(
                  icon: Icon(
                      hide
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 18,
                      color: kMuted),
                  onPressed: () => setState(() => hide = !hide),
                ),
              ),
              const SizedBox(height: 4),
              Btn(busy ? 'Memproses...' : 'Masuk', busy ? null : submit,
                  icon: Icons.arrow_forward_rounded),
              const SizedBox(height: 4),
              SizedBox(
                height: 50,
                child: OutlinedButton.icon(
                  onPressed: () => _gantiMode(false),
                  icon: const Icon(Icons.people_outline_rounded, size: 18),
                  label: const Text('Daftar sebagai Wali Murid',
                      style:
                          TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: kLavenderBg,
                    foregroundColor: kPrimary,
                    side: BorderSide.none,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(kRField)),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const _NoteRow(
                  text: 'Hanya akun berstatus Aktif yang dapat masuk.'),
            ]),
          ),
        ],
      );

  // -------------------------------------------------------------- REGISTER
  Widget _registerBody() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Material(
              color: kSurface,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: kLine)),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => _gantiMode(true),
                child: const SizedBox(
                    width: 38,
                    height: 38,
                    child: Icon(Icons.arrow_back_rounded, size: 19)),
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text('Daftar Wali Murid',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
            ),
          ]),
          const SizedBox(height: 18),
          const _BadgeVerifikasi(
              icon: Icons.waving_hand_outlined, text: 'Selamat Datang'),
          const SizedBox(height: 14),
          const Text('SekolahKu — Portal Orang Tua',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          const Text(
            'Lengkapi data diri Anda untuk terhubung dengan kelas putra-putri Anda.',
            style: TextStyle(color: kMuted, fontSize: 12.5, height: 1.5),
          ),
          const SizedBox(height: 20),
          Card2(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
            child: Column(children: [
              if (galat != null) PanelGalat(galat!),
              Field('Nama lengkap',
                  controller: name,
                  icon: Icons.badge_outlined,
                  hint: 'Sesuai akta / kartu keluarga',
                  kolom: _cNama),
              Field('Nomor HP / WhatsApp',
                  controller: phone,
                  icon: Icons.phone_outlined,
                  hint: '08xxxxxxxxxx',
                  keyboardType: TextInputType.phone,
                  kolom: _cHp),
              Field('Email sekolah',
                  controller: email,
                  icon: Icons.mail_outline_rounded,
                  hint: 'nama@$kDomainSekolah',
                  keyboardType: TextInputType.emailAddress,
                  kolom: _cEmail),
              Field('Kata sandi',
                  controller: pass,
                  icon: Icons.lock_outline_rounded,
                  hint: 'Minimal $kMinSandi karakter',
                  obscure: hide,
                  kolom: _cSandi,
                  suffix: IconButton(
                    icon: Icon(
                        hide
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 18,
                        color: kMuted),
                    onPressed: () => setState(() => hide = !hide),
                  )),
              const Padding(
                padding: EdgeInsets.only(top: 4, bottom: 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('DATA ANAK', style: kMicro),
                ),
              ),
              Field('Nama anak',
                  controller: studentName,
                  icon: Icons.school_outlined,
                  hint: 'Sesuai data sekolah',
                  kolom: _cNamaAnak),
              Field('NIS anak',
                  controller: nis,
                  icon: Icons.numbers_rounded,
                  hint: 'Contoh: 2526001',
                  keyboardType: TextInputType.number,
                  kolom: _cNis),
              _KelasPicker(
                value: kelas,
                kolom: _cKelas,
                onChanged: (v) {
                  _cKelas.bersih();
                  setState(() => kelas = v);
                },
              ),
              const SizedBox(height: 6),
              const _NoteRow(
                  text:
                      'Akun wali murid akan diverifikasi oleh Wali Kelas sebelum aktif.'),
              const SizedBox(height: 14),
              Btn(busy ? 'Mengirim...' : 'Daftar Sekarang',
                  busy ? null : submit,
                  icon: Icons.arrow_forward_rounded),
              const SizedBox(height: 2),
              TextButton(
                onPressed: () => _gantiMode(true),
                child: const Text('Sudah punya akun? Masuk',
                    style: TextStyle(
                        color: kPrimary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700)),
              ),
            ]),
          ),
        ],
      );
}

/// Logo sekolah: kartu putih membulat berisi lambang sekolah.
///
/// Lambang diperbesar (permintaan pengguna: "logonya kurang besar dan kurang
/// kelihatan") dan berkas `assets/logo.png` sudah dibersihkan dari bingkai
/// mockup-nya (latar transparan), jadi lambang mengisi penuh kartu.
class _LogoMark extends StatelessWidget {
  const _LogoMark();
  @override
  Widget build(BuildContext c) => Center(
        child: Column(children: [
          Container(
            width: 168,
            height: 168,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
                color: kSurface,
                borderRadius: BorderRadius.circular(44),
                border: Border.all(color: kLine, width: 1.4),
                boxShadow: [
                  BoxShadow(
                      color: kPrimary.withValues(alpha: .20),
                      blurRadius: 30,
                      offset: const Offset(0, 14))
                ]),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(30),
              child: Image.asset('assets/logo.png', fit: BoxFit.contain),
            ),
          ),
          const SizedBox(height: 12),
          const Text('SEKOLAHKU',
              style: TextStyle(
                  fontSize: 14,
                  letterSpacing: 3.6,
                  fontWeight: FontWeight.w800,
                  color: kPrimary)),
        ]),
      );
}

/// Badge pill amber (Portal Resmi Sekolah / Selamat Datang).
class _BadgeVerifikasi extends StatelessWidget {
  final IconData icon;
  final String text;
  const _BadgeVerifikasi({required this.icon, required this.text});
  @override
  Widget build(BuildContext c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
            color: kAmberBg, borderRadius: BorderRadius.circular(kRPill)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 14, color: kAmber),
          const SizedBox(width: 6),
          Text(text,
              style: const TextStyle(
                  color: kAmber, fontSize: 11, fontWeight: FontWeight.w700)),
        ]),
      );
}

/// Baris catatan berlatar lavender.
class _NoteRow extends StatelessWidget {
  final String text;
  const _NoteRow({required this.text});
  @override
  Widget build(BuildContext c) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
            color: kLavenderBg, borderRadius: BorderRadius.circular(12)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.info_outline_rounded, size: 15, color: kMuted),
          const SizedBox(width: 8),
          Expanded(
              child: Text(text,
                  style: const TextStyle(
                      color: kMuted, fontSize: 11, height: 1.45))),
        ]),
      );
}

class _KelasPicker extends StatelessWidget {
  final String? value;
  final ValueChanged<String?> onChanged;

  /// Kolom validasi: kelas yang belum dipilih ikut merah + bergetar.
  final Kolom? kolom;

  const _KelasPicker(
      {required this.value, required this.onChanged, this.kolom});

  @override
  Widget build(BuildContext c) => StreamBuilder<List<SchoolClass>>(
        stream: FirebaseService.i.classesStream(),
        builder: (c, snap) {
          final items = (snap.data ?? [])
              .map((e) => e.nama)
              .where((e) => e.isNotEmpty)
              .toList();
          // Tanpa kelas di Firestore, dropdown dibiarkan kosong + petunjuk
          // (jangan pakai daftar kelas karangan).
          final current = items.contains(value) ? value : null;
          if (snap.hasError) {
            // Form pendaftaran dibuka tanpa login: kalau daftar kelas ditolak
            // server, pengguna diberi tahu di sini — bukan panel gembok besar
            // yang menutupi seluruh formulir.
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('KELAS ANAK', style: kMicro),
                    const SizedBox(height: 6),
                    Text(pesanGalat(snap.error),
                        style: const TextStyle(
                            color: kRed, fontSize: 11.5, height: 1.4)),
                    const SizedBox(height: 6),
                    TextButton.icon(
                      onPressed: Segarkan.mulai,
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: const Text('Coba muat ulang daftar kelas',
                          style: TextStyle(fontSize: 12)),
                      style: TextButton.styleFrom(
                          foregroundColor: kPrimary,
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(0, 32),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                    ),
                  ]),
            );
          }
          final salah = kolom?.salah ?? false;
          final isi = Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('KELAS ANAK', style: salah ? kMicro.copyWith(color: kRed) : kMicro),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: current,
                isExpanded: true,
                style: const TextStyle(
                    fontSize: 13.5, fontWeight: FontWeight.w500, color: kInk),
                decoration: InputDecoration(
                  hintText: 'Pilih kelas',
                  isDense: true,
                  fillColor: salah ? kRedBg : kField,
                  errorText: salah ? kolom?.pesan : null,
                  errorStyle: const TextStyle(
                      color: kRed, fontSize: 11.5, fontWeight: FontWeight.w600),
                  errorMaxLines: 2,
                  errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(kRField),
                      borderSide: const BorderSide(color: kRed, width: 1.4)),
                  focusedErrorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(kRField),
                      borderSide: const BorderSide(color: kRed, width: 1.6)),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
                ),
                items: [
                  for (final k in items)
                    DropdownMenuItem(value: k, child: Text(k)),
                ],
                onChanged: onChanged,
              ),
            ]),
          );
          final k = kolom;
          if (k == null) return isi;
          return ListenableBuilder(
            listenable: k,
            builder: (c, _) => KolomGetar(kolom: k, child: isi),
          );
        },
      );
}

/// Pola titik halus di latar, mengikuti kanvas desain.
class _DotGridPainter extends CustomPainter {
  const _DotGridPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = const Color(0xFFE3E8F0);
    const gap = 22.0;
    for (double y = 12; y < size.height; y += gap) {
      for (double x = 12; x < size.width; x += gap) {
        canvas.drawCircle(Offset(x, y), 1, p);
      }
    }
  }

  @override
  bool shouldRepaint(_) => false;
}
