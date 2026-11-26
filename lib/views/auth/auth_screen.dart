import 'package:flutter/material.dart';

import 'package:sekolahku/core/theme.dart';
import 'package:sekolahku/models/academic.dart';
import 'package:sekolahku/services/auth_service.dart';
import 'package:sekolahku/services/firebase_service.dart';
import 'package:sekolahku/widgets/widgets.dart';

/// Layar Masuk & Daftar.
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

  static const _fallbackKelas = ['VII A', 'VIII B', 'IX C'];

  @override
  void dispose() {
    for (final c in [email, pass, name, phone, nis, studentName]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> submit() async {
    FocusScope.of(context).unfocus();
    if (email.text.trim().isEmpty || pass.text.isEmpty) {
      toast(context, 'Email dan password wajib diisi');
      return;
    }
    if (!login &&
        (name.text.trim().isEmpty ||
            nis.text.trim().isEmpty ||
            studentName.text.trim().isEmpty ||
            (kelas ?? '').isEmpty)) {
      toast(context, 'Lengkapi data pendaftaran wali murid');
      return;
    }
    setState(() => busy = true);
    try {
      if (login) {
        await AuthService.i.login(
            email: email.text.trim(), password: pass.text);
        if (!mounted) return;
        Navigator.pushReplacementNamed(context, '/home');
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
      if (mounted) toast(context, _friendly(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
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
    if (m.contains('network-request-failed')) {
      return 'Gagal terhubung. Periksa koneksi internet.';
    }
    if (m.contains('permission-denied')) {
      return 'Akses ditolak. Hubungi admin sekolah.';
    }
    return 'Terjadi kesalahan. Coba lagi.';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            children: [
              Row(children: [
                const Emoji('🏫', size: 54),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text('SekolahKu',
                            style: TextStyle(
                                fontSize: 22, fontWeight: FontWeight.w700)),
                        Text('Satu aplikasi untuk sekolah negeri',
                            style: TextStyle(color: kMuted, fontSize: 12)),
                      ]),
                ),
              ]),
              const SizedBox(height: 20),

              // Kartu sambutan
              GCard(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Pill('Tahun ajaran 2026/2027',
                          bg: Colors.white24, fg: Colors.white),
                      SizedBox(height: 10),
                      Text('Belajar tetap offline,\nadministrasi jadi rapi.',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              height: 1.3,
                              fontWeight: FontWeight.w700)),
                      SizedBox(height: 6),
                      Text(
                          'Mading, kalender, nilai, absen, catatan guru, layanan sekolah, dan koperasi.',
                          style: TextStyle(color: Colors.white70, fontSize: 12)),
                    ]),
              ),
              const SizedBox(height: 6),

              Card2(
                padding: const EdgeInsets.all(16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                            color: kBg, borderRadius: BorderRadius.circular(16)),
                        child: Row(children: [
                          for (final (i, t) in ['Masuk', 'Daftar Wali'].indexed)
                            Expanded(
                              child: GestureDetector(
                                onTap: () => setState(() => login = i == 0),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 10),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                      color: (i == 0) == login
                                          ? kPrimary
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(12)),
                                  child: Text(t,
                                      style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: (i == 0) == login
                                              ? Colors.white
                                              : kMuted)),
                                ),
                              ),
                            ),
                        ]),
                      ),
                      const SizedBox(height: 14),

                      if (!login) ...[
                        const Text('Data wali murid',
                            style: TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 13)),
                        const SizedBox(height: 8),
                        Field('Nama lengkap', controller: name),
                        Field('Nomor HP', controller: phone),
                        const SizedBox(height: 8),
                        const Text('Data anak',
                            style: TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 13)),
                        const SizedBox(height: 8),
                        Field('Nama anak', controller: studentName),
                        Field('NIS anak', controller: nis),
                        _KelasPicker(
                          value: kelas,
                          fallback: _fallbackKelas,
                          onChanged: (v) => setState(() => kelas = v),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Akun & tautan anak akan diverifikasi wali kelas sebelum aktif.',
                          style: TextStyle(color: kMuted, fontSize: 11),
                        ),
                        const SizedBox(height: 10),
                      ],

                      Field('Email', controller: email),
                      Field(
                        'Password',
                        controller: pass,
                        obscure: hide,
                        suffix: IconButton(
                          icon: Icon(
                              hide ? Icons.visibility_off : Icons.visibility,
                              size: 20),
                          onPressed: () => setState(() => hide = !hide),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Btn(
                        busy
                            ? 'Memproses...'
                            : (login ? 'Masuk' : 'Kirim pendaftaran'),
                        busy ? null : submit,
                      ),
                      if (login)
                        const Padding(
                          padding: EdgeInsets.only(top: 6),
                          child: Text(
                            'Akun siswa, guru, dan koperasi dibuat oleh admin sekolah.',
                            style: TextStyle(color: kMuted, fontSize: 11),
                          ),
                        ),
                    ]),
              ),

              const SizedBox(height: 8),
              const Center(
                child: Text('Versi 1.0 · PRD 27 November 2026',
                    style: TextStyle(color: kMuted, fontSize: 11)),
              ),
            ],
          ),
        ),
      );
}

class _KelasPicker extends StatelessWidget {
  final String? value;
  final List<String> fallback;
  final ValueChanged<String?> onChanged;
  const _KelasPicker({
    required this.value,
    required this.fallback,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext c) => StreamBuilder<List<SchoolClass>>(
        stream: FirebaseService.i.classesStream(),
        builder: (c, snap) {
          final names = (snap.data ?? [])
              .map((e) => e.nama)
              .where((e) => e.isNotEmpty)
              .toList();
          final items = names.isEmpty ? fallback : names;
          final current = items.contains(value) ? value : null;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: DropdownButtonFormField<String>(
              initialValue: current,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Kelas anak',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: const BorderSide(color: Color(0xFFE6E3F5))),
              ),
              items: [
                for (final k in items)
                  DropdownMenuItem(value: k, child: Text(k)),
              ],
              onChanged: onChanged,
            ),
          );
        },
      );
}
