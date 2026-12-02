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
import 'package:sekolahku/widgets/animations.dart';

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
  /// Urutan masuk: logo → wordmark huruf per huruf → tagline → loader.
  /// Total ±1,8 detik, lalu memudar ke halaman berikutnya.
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1800));

  /// Denyut cincin di belakang logo.
  late final AnimationController _pulse = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1600))
    ..repeat(reverse: true);

  /// Cahaya lembut yang bergerak pelan di latar (biar tidak terasa datar).
  late final AnimationController _glow = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 4200))
    ..repeat(reverse: true);

  late final Animation<double> _logoMasuk = CurvedAnimation(
      parent: _c, curve: const Interval(0, .38, curve: Curves.easeOutBack));
  late final Animation<double> _logoFade = CurvedAnimation(
      parent: _c, curve: const Interval(0, .22, curve: Curves.easeOut));
  late final Animation<double> _putar = Tween<double>(begin: -.16, end: 0)
      .animate(CurvedAnimation(
          parent: _c, curve: const Interval(0, .5, curve: Curves.easeOutCubic)));
  late final Animation<double> _teks = CurvedAnimation(
      parent: _c, curve: const Interval(.2, .72, curve: Curves.easeOutCubic));
  late final Animation<double> _kaki = CurvedAnimation(
      parent: _c, curve: const Interval(.5, .95, curve: Curves.easeOut));

  /// `true` saat splash memudar sebelum pindah halaman.
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _c.forward();
    _boot();
  }

  @override
  void dispose() {
    _c.dispose();
    _pulse.dispose();
    _glow.dispose();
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
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, route);
  }

  /// Lama splash ditahan. Bisa diperpanjang saat uji tampilan lewat
  /// `--dart-define=SPLASH_MS=8000`; default 1,8 detik.
  static const _tahan = int.fromEnvironment('SPLASH_MS', defaultValue: 1800);

  Future<void> _boot() async {
    // Beri waktu animasi logo selesai dulu, baru cek sesi.
    await Future<void>.delayed(const Duration(milliseconds: _tahan));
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
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
          child: Container(
            decoration: const BoxDecoration(gradient: gradient),
            width: double.infinity,
            child: Stack(children: [
              // ---- cahaya lembut yang bergerak (bukan latar datar) ----
              AnimatedBuilder(
                animation: _glow,
                builder: (c, _) => Stack(children: [
                  Positioned(
                    top: -90 + _glow.value * 26,
                    right: -70 + _glow.value * 20,
                    child: _bulat(200, Colors.white.withValues(alpha: .06)),
                  ),
                  Positioned(
                    bottom: 40 - _glow.value * 30,
                    left: -90 + _glow.value * 24,
                    child: _bulat(240, kAccent.withValues(alpha: .10)),
                  ),
                ]),
              ),
              SafeArea(
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (c, _) => Column(children: [
                    const Spacer(flex: 3),
                    // ---------------------------------------------- logo
                    Opacity(
                      opacity: _logoFade.value,
                      child: Transform.rotate(
                        angle: _putar.value,
                        child: Transform.scale(
                          scale: .58 + _logoMasuk.value * .42,
                          child: PulseRing(
                            size: 132,
                            maxAlpha: .10,
                            child: SheenSweep(
                              delay: const Duration(milliseconds: 420),
                              child: Container(
                                width: 96,
                                height: 96,
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(28),
                                  boxShadow: [
                                    BoxShadow(
                                        color:
                                            Colors.black.withValues(alpha: .2),
                                        blurRadius: 28,
                                        offset: const Offset(0, 14)),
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
                      ),
                    ),
                    const SizedBox(height: 22),
                    // --------------------------- wordmark huruf per huruf
                    LetterRise('SEKOLAHKU',
                        progress: _teks,
                        stepMs: 60,
                        durationMs: 430,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13.5,
                            letterSpacing: 6,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 16),
                    // -------------------------------------------- tagline
                    Opacity(
                      opacity: _teks.value,
                      child: Transform.translate(
                        offset: Offset(0, 16 * (1 - _teks.value)),
                        child: const Column(children: [
                          Text('Semua urusan sekolah,\nsatu aplikasi.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 21,
                                  height: 1.35,
                                  fontWeight: FontWeight.w800)),
                          SizedBox(height: 8),
                          Text('TA 2025/2026 · Semester Ganjil',
                              style: TextStyle(
                                  color: Colors.white70, fontSize: 11.5)),
                        ]),
                      ),
                    ),
                    const Spacer(flex: 4),
                    // --------------------------------------------- loader
                    Opacity(
                      opacity: _kaki.value,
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
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 3),
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white
                                        .withValues(alpha: o.clamp(.25, 1.0))),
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
