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
        // Kalau sudah login (termasuk login otomatis saat build uji),
        // langsung ke shell supaya tidak melewati splash lagi.
        home: Session.user != null ? const RoleGate() : const Splash(),
        routes: {
          '/auth': (_) => const AuthScreen(),
          '/home': (_) => const RoleGate(),
        },
      );
}

class Splash extends StatefulWidget {
  const Splash({super.key});
  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> {
  @override
  void initState() {
    super.initState();
    _boot();
  }

  /// `true` kalau Splash masih jadi halaman teratas.
  ///
  /// Kalau aplikasi dibuka langsung lewat tautan dalam (mis. `/#/auth`), Flutter
  /// sudah menumpuk route tujuan di atas Splash. Navigasi otomatis di sini harus
  /// berhenti, kalau tidak route tujuan ikut diganti saat masih dipakai — dan
  /// Flutter melempar assert `_dependents.isEmpty` (layar merah).
  bool get _stillOnTop => mounted && (ModalRoute.of(context)?.isCurrent ?? true);

  Future<void> _boot() async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!_stillOnTop) return;
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final appUser = await FirebaseService.i.userOnce(user.uid);
        if (appUser != null && appUser.active) {
          Session.user = appUser;
          if (_stillOnTop) {
            Navigator.pushReplacementNamed(context, '/home');
            return;
          }
        }
      }
    } catch (e) {
      debugPrint('auto-login dilewati: $e');
    }
    if (_stillOnTop) Navigator.pushReplacementNamed(context, '/auth');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: kPrimary,
        body: Container(
            decoration: const BoxDecoration(gradient: gradient),
            width: double.infinity,
            child: SafeArea(
              child: Column(children: [
                const Spacer(flex: 3),
                Container(
                    width: 92,
                    height: 92,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(26)),
                    child: const Icon(Icons.school_rounded,
                        size: 46, color: kPrimary)),
                const SizedBox(height: 22),
                const Text('SEKOLAHKU',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        letterSpacing: 3,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                const Text('Semua urusan sekolah,\nsatu aplikasi.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        height: 1.35,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                const Text('TA 2025/2026 · Semester Ganjil',
                    style: TextStyle(color: Colors.white70, fontSize: 11.5)),
                const Spacer(flex: 4),
                const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white70),
                ),
                const SizedBox(height: 10),
                const Text('Memuat…',
                    style: TextStyle(color: Colors.white54, fontSize: 11)),
                const SizedBox(height: 26),
              ]),
            )),
      );
}
