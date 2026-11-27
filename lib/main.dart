import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart' hide FirebaseService;
import 'package:flutter/material.dart';
// `hide Session`: Supabase (gotrue) juga punya kelas `Session`, bentrok
// dengan Session milik aplikasi.
import 'package:supabase_flutter/supabase_flutter.dart' hide Session;

import 'package:sekolahku/core/supabase_config.dart';
import 'package:sekolahku/core/theme.dart';
import 'package:sekolahku/models/session.dart';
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

  if (Firebase.apps.isNotEmpty) {
    // Bootstrap dijalankan SETELAH UI tampil supaya layar tidak blank kalau
    // jaringan lambat (jangan pernah memblokir runApp dengan request jaringan).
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
            color: const Color(0xFFEBE8F8),
            alignment: Alignment.center,
            child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460), child: child)),
        home: const Splash(),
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

  Future<void> _boot() async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final appUser = await FirebaseService.i.userOnce(user.uid);
        if (appUser != null && appUser.active) {
          Session.user = appUser;
          if (mounted) {
            Navigator.pushReplacementNamed(context, '/home');
            return;
          }
        }
      }
    } catch (e) {
      debugPrint('auto-login dilewati: $e');
    }
    if (mounted) Navigator.pushReplacementNamed(context, '/auth');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Container(
            decoration: const BoxDecoration(gradient: gradient),
            width: double.infinity,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(
                  width: 96,
                  height: 96,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: Colors.white, borderRadius: BorderRadius.circular(30)),
                  child: const Text('🏫', style: TextStyle(fontSize: 52))),
              const SizedBox(height: 20),
              const Text('SekolahKu',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              const Text('Semua urusan sekolah, satu aplikasi.',
                  style: TextStyle(color: Colors.white70)),
              const SizedBox(height: 40),
              const Text('Memuat...', style: TextStyle(color: Colors.white54)),
            ])),
      );
}
