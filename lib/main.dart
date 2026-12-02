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

class _SplashState extends State<Splash> with TickerProviderStateMixin {
  /// Animasi masuk: logo membesar + wordmark muncul, total ±1,5 detik.
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1500))
    ..forward();

  /// Denyut pelan untuk cincin di belakang logo + titik "memuat".
  late final AnimationController _pulse = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1400))
    ..repeat(reverse: true);

  late final Animation<double> _logoScale = Tween<double>(begin: .82, end: 1)
      .animate(CurvedAnimation(
          parent: _c,
          curve: const Interval(0, .45, curve: Curves.easeOutBack)));
  late final Animation<double> _logoFade = CurvedAnimation(
      parent: _c, curve: const Interval(0, .35, curve: Curves.easeOut));
  late final Animation<double> _teks = CurvedAnimation(
      parent: _c, curve: const Interval(.18, .62, curve: Curves.easeOutCubic));
  late final Animation<double> _kaki = CurvedAnimation(
      parent: _c, curve: const Interval(.42, .9, curve: Curves.easeOut));
  late final Animation<double> _spasi = Tween<double>(begin: 9, end: 3)
      .animate(CurvedAnimation(
          parent: _c,
          curve: const Interval(.18, .6, curve: Curves.easeOutCubic)));

  /// `true` saat splash memudar sebelum pindah halaman.
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  @override
  void dispose() {
    _c.dispose();
    _pulse.dispose();
    super.dispose();
  }

  /// `true` kalau Splash masih jadi halaman teratas.
  ///
  /// Kalau aplikasi dibuka langsung lewat tautan dalam (mis. `/#/auth`), Flutter
  /// sudah menumpuk route tujuan di atas Splash. Navigasi otomatis di sini harus
  /// berhenti, kalau tidak route tujuan ikut diganti saat masih dipakai — dan
  /// Flutter melempar assert `_dependents.isEmpty` (layar merah).
  bool get _stillOnTop => mounted && (ModalRoute.of(context)?.isCurrent ?? true);

  Future<void> _pindah(String route) async {
    if (!_stillOnTop) return;
    setState(() => _leaving = true);
    await Future<void>.delayed(const Duration(milliseconds: 280));
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, route);
  }

  Future<void> _boot() async {
    // Beri waktu animasi logo selesai dulu, baru cek sesi.
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    if (!_stillOnTop) return;
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final appUser = await FirebaseService.i.userOnce(user.uid);
        if (appUser != null && appUser.active) {
          Session.user = appUser;
          await _pindah('/home');
          return;
        }
      }
    } catch (e) {
      debugPrint('auto-login dilewati: $e');
    }
    await _pindah('/auth');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: kPrimary,
        body: AnimatedOpacity(
          opacity: _leaving ? 0 : 1,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOut,
          child: Container(
            decoration: const BoxDecoration(gradient: gradient),
            width: double.infinity,
            child: Stack(children: [
              // Aksen lingkaran lembut di latar (nyambung ke gaya Stitch).
              Positioned(
                  top: -70,
                  right: -60,
                  child: _bulat(190, Colors.white.withValues(alpha: .05))),
              Positioned(
                  bottom: 60,
                  left: -80,
                  child: _bulat(220, Colors.white.withValues(alpha: .04))),
              SafeArea(
                child: Column(children: [
                  const Spacer(flex: 3),
                  // -------------------------------------------------- logo
                  AnimatedBuilder(
                    animation: _pulse,
                    builder: (c, child) => Stack(alignment: Alignment.center, children: [
                      Transform.scale(
                        scale: 1 + _pulse.value * .12,
                        child: Container(
                          width: 124,
                          height: 124,
                          decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white
                                  .withValues(alpha: .06 + _pulse.value * .04)),
                        ),
                      ),
                      child!,
                    ]),
                    child: FadeTransition(
                      opacity: _logoFade,
                      child: ScaleTransition(
                        scale: _logoScale,
                        child: Container(
                          width: 92,
                          height: 92,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(26),
                            boxShadow: [
                              BoxShadow(
                                  color: Colors.black.withValues(alpha: .18),
                                  blurRadius: 26,
                                  offset: const Offset(0, 12)),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.asset('assets/logo.png',
                                fit: BoxFit.contain),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  // ---------------------------------------------- wordmark
                  FadeTransition(
                    opacity: _teks,
                    child: AnimatedBuilder(
                      animation: _spasi,
                      builder: (c, _) => Text('SEKOLAHKU',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              letterSpacing: _spasi.value,
                              fontWeight: FontWeight.w800)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  FadeTransition(
                    opacity: _teks,
                    child: SlideTransition(
                      position: Tween<Offset>(
                              begin: const Offset(0, .18), end: Offset.zero)
                          .animate(_teks),
                      child: const Text('Semua urusan sekolah,\nsatu aplikasi.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 21,
                              height: 1.35,
                              fontWeight: FontWeight.w800)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  FadeTransition(
                    opacity: _teks,
                    child: const Text('TA 2025/2026 · Semester Ganjil',
                        style:
                            TextStyle(color: Colors.white70, fontSize: 11.5)),
                  ),
                  const Spacer(flex: 4),
                  // ----------------------------------------------- loader
                  FadeTransition(
                    opacity: _kaki,
                    child: Column(children: [
                      AnimatedBuilder(
                        animation: _pulse,
                        builder: (c, _) => Row(
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(3, (i) {
                            // Tiap titik menyala bergiliran.
                            final t = (_pulse.value + i * .22) % 1;
                            final o = .25 + (t < .5 ? t : 1 - t) * 1.2;
                            return Container(
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white.withValues(
                                      alpha: o.clamp(.25, 1.0))),
                            );
                          }),
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text('Menyiapkan data sekolah…',
                          style: TextStyle(
                              color: Colors.white54, fontSize: 11)),
                    ]),
                  ),
                  const SizedBox(height: 26),
                ]),
              ),
            ]),
          ),
        ),
      );

  Widget _bulat(double size, Color warna) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: warna));
}
