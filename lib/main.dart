import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart' hide FirebaseService;
import 'package:flutter/material.dart';
// `hide Session`: Supabase (gotrue) juga punya kelas `Session`, bentrok
// dengan Session milik aplikasi.
import 'package:supabase_flutter/supabase_flutter.dart' hide Session;

import 'package:sekolahku/core/supabase_config.dart';
import 'package:sekolahku/core/theme.dart';
import 'package:sekolahku/models/session.dart';
import 'package:sekolahku/services/auth_service.dart';
import 'package:sekolahku/services/firebase_service.dart';
import 'package:sekolahku/views/auth/auth_screen.dart';
import 'package:sekolahku/views/home/role_gate.dart';
import 'package:sekolahku/views/home/logo_reveal.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // init() menginisialisasi Firebase SEKALIGUS menyalakan flag `_ready` di
  // FirebaseService. Tanpa ini semua stream data mengembalikan list kosong.
  try {
    await FirebaseService.i.init();
  } catch (e) {
    debugPrint('Firebase init error: $e');
  }

  // Login otomatis untuk build verifikasi (nilai hanya masuk lewat
  // --dart-define; tidak pernah dipakai di build rilis).
  const devEmail = String.fromEnvironment('DEV_EMAIL');
  const devPass = String.fromEnvironment('DEV_PASS');

  if (Firebase.apps.isNotEmpty && devEmail.isEmpty) {
    // Bootstrap dijalankan SETELAH UI tampil supaya layar tidak blank kalau
    // jaringan lambat (jangan pernah memblokir runApp dengan request jaringan).
    // bootstrapAdmin memakai sign-in admin lalu signOut, jadi TIDAK boleh
    // berjalan bersamaan dengan sesi pengguna.
    FirebaseService.i.bootstrapAdmin().then((_) {}, onError: (Object e) {
      debugPrint('bootstrapAdmin error: $e');
    });
  }

  // Supabase hanya dipakai untuk menyimpan gambar (bucket `foto`).
  // Kalau key belum diisi, aplikasi tetap jalan dan fitur foto jatuh ke
  // Firebase Storage / menampilkan toast "Gagal mengunggah foto".
  if (SupabaseConfig.configured) {
    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        anonKey: SupabaseConfig.anonKey,
      );
    } catch (e) {
      debugPrint('Supabase init error: $e');
    }
  } else {
    debugPrint('Supabase belum dikonfigurasi (isi lib/core/supabase_config.dart)');
  }

  if (devEmail.isNotEmpty &&
      devPass.isNotEmpty &&
      Firebase.apps.isNotEmpty &&
      FirebaseAuth.instance.currentUser == null) {
    try {
      await AuthService.i.login(email: devEmail, password: devPass);
      debugPrint('DEV login: $devEmail');
    } catch (e) {
      debugPrint('DEV login gagal: $e');
    }
  }

  runApp(const SekolahKuApp());
}

class SekolahKuApp extends StatelessWidget {
  const SekolahKuApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'SekolahKu',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        builder: (c, child) => Container(
            color: kBg,
            alignment: Alignment.center,
            child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460), child: child)),
        // BootGate yang memutuskan: sesi tersimpan -> langsung shell,
        // kalau tidak -> halaman login. Lapisan logo tetap dimainkan dulu.
        home: const BootGate(),
        routes: {
          '/auth': (_) => const AuthScreen(),
          '/home': (_) => const RoleGate(),
        },
      );
}

/// Gerbang aplikasi: halaman login (atau shell kalau sesi masih tersimpan)
/// sudah disiapkan di belakang lapisan logo, lalu lapisannya memudar.
///
/// Visualnya sengaja memakai [LogoReveal] yang sama dengan transisi sesudah
/// login, jadi dari splash -> login -> beranda terasa satu alur.
class BootGate extends StatefulWidget {
  const BootGate({super.key});
  @override
  State<BootGate> createState() => _BootGateState();
}

class _BootGateState extends State<BootGate> {
  /// Lama logo diam minimal sebelum memudar. Bisa diperpanjang saat uji
  /// tampilan lewat `--dart-define=SPLASH_MS=8000`.
  static const _tahan = int.fromEnvironment('SPLASH_MS', defaultValue: 1700);

  /// Cek sesi berjalan bersamaan dengan animasi: lapisan tidak dilepas
  /// sebelum hasilnya keluar, jadi tidak ada kedipan halaman yang salah.
  late final Future<void> _cekSesi = _muatSesi();
  bool _selesai = false;

  Future<void> _muatSesi() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final appUser = await FirebaseService.i.userOnce(user.uid);
        if (appUser != null && appUser.active) Session.user = appUser;
      }
    } catch (e) {
      debugPrint('auto-login dilewati: $e');
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext c) {
    final tujuan = Session.user != null ? const RoleGate() : const AuthScreen();
    return Stack(children: [
      Positioned.fill(child: tujuan),
      if (!_selesai)
        Positioned.fill(
          child: LogoReveal(
            mulaiPenuh: true,
            hold: const Duration(milliseconds: _tahan),
            tunggu: _cekSesi,
            onDone: () {
              if (mounted) setState(() => _selesai = true);
            },
          ),
        ),
    ]);
  }
}
