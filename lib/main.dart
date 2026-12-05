import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart' hide FirebaseService;
import 'package:flutter/foundation.dart';
import 'package:sekolahku/core/galat.dart';
import 'package:sekolahku/core/koneksi.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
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
    if (kDebugMode) debugPrint('Firebase init error: $e');
  }

  // Login otomatis untuk build verifikasi (nilai hanya masuk lewat
  // --dart-define; tidak pernah dipakai di build rilis).
  const devEmail = String.fromEnvironment('DEV_EMAIL');
  const devPass = String.fromEnvironment('DEV_PASS');

  // Bootstrap akun admin HANYA kalau build memang diberi kredensial lewat
  // --dart-define (dipakai sekali saat menyiapkan project Firebase baru).
  // Dulu ini jalan di setiap boot dengan password default yang ikut
  // ter-compile ke main.dart.js, sehingga siapa pun bisa membacanya dan
  // sign-in/signOut-nya bisa menendang sesi pengguna yang sedang aktif.
  const bootEmail = String.fromEnvironment('BOOTSTRAP_ADMIN_EMAIL');
  const bootPass = String.fromEnvironment('BOOTSTRAP_ADMIN_PASS');
  if (Firebase.apps.isNotEmpty &&
      devEmail.isEmpty &&
      bootEmail.isNotEmpty &&
      bootPass.isNotEmpty &&
      FirebaseAuth.instance.currentUser == null) {
    FirebaseService.i
        .bootstrapAdmin(email: bootEmail, password: bootPass)
        .then((_) {}, onError: (Object e) {
      if (kDebugMode) debugPrint('bootstrapAdmin error: $e');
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
      if (kDebugMode) debugPrint('Supabase init error: $e');
    }
  } else {
    if (kDebugMode) {
      debugPrint(
          'Supabase belum dikonfigurasi (isi lib/core/supabase_config.dart)');
    }
  }

  if (devEmail.isNotEmpty &&
      devPass.isNotEmpty &&
      Firebase.apps.isNotEmpty &&
      FirebaseAuth.instance.currentUser == null) {
    try {
      await AuthService.i.login(email: devEmail, password: devPass);
      if (kDebugMode) debugPrint('DEV login: $devEmail');
    } catch (e) {
      if (kDebugMode) debugPrint('DEV login gagal: $e');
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
        // Efek balon saat gulir melewati ujung (stretch/glow bawaan Material)
        // dimatikan: di Flutter Web efek ber-shader itu meninggalkan area abu
        // abu-abu di atas konten — gulir jauh ke bawah lalu balik ke atas,
        // isi halaman jadi blok abu-abu kosong.
        scrollBehavior: const _GulirTanpaBalon(),
        // Tanpa ini, date picker & menu pilih-teks bawaan Material tampil
        // dalam bahasa Inggris di tengah aplikasi berbahasa Indonesia.
        locale: const Locale('id'),
        supportedLocales: const [Locale('id'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: buildTheme(),
        builder: (c, child) => Container(
            color: kBg,
            alignment: Alignment.center,
            child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: child)),
        // BootGate yang memutuskan: sesi tersimpan -> langsung shell,
        // kalau tidak -> halaman login. Lapisan logo tetap dimainkan dulu.
        // Nilai AplikasiUlang.versi dipakai tombol "Coba lagi" untuk
        // membangun ulang seluruh tree (semua stream Firestore disegarkan).
        home: ValueListenableBuilder<int>(
          valueListenable: AplikasiUlang.versi,
          builder: (c, v, _) =>
              KeyedSubtree(key: ValueKey('boot-$v'), child: const BootGate()),
        ),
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

  @override
  void initState() {
    super.initState();
    // Denyut pemeriksaan koneksi: memastikan pita "Mode offline" muncul
    // walau jaringan putus di tengah pemakaian (saat Firestore diam).
    Koneksi.mulaiPantau();
  }

  @override
  void dispose() {
    Koneksi.hentikanPantau();
    super.dispose();
  }

  Future<void> _muatSesi() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        // Batas waktu WAJIB: kalau Firestore tidak menjawab (offline / diblokir),
        // pembacaan dokumen user bisa menggantung selamanya dan lapisan logo
        // tidak pernah dilepas -> aplikasi terlihat macet di splash.
        final appUser = await FirebaseService.i
            .userOnce(user.uid)
            .timeout(const Duration(seconds: 6), onTimeout: () => null);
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

/// Perilaku gulir aplikasi: sama seperti bawaan Material, tapi tanpa efek
/// balon di ujung daftar.
///
/// Kenapa: `StretchOverscrollIndicator` bawaan (Material 3) menggambar konten
/// lewat shader saat melewati ujung. Di Flutter Web, lapisan itu meninggalkan
/// area abu-abu yang tidak pernah digambar ulang — persis keluhan "kalender
/// jadi abu-abu setelah digulir jauh ke bawah lalu ke atas".
class _GulirTanpaBalon extends MaterialScrollBehavior {
  const _GulirTanpaBalon();

  @override
  Widget buildOverscrollIndicator(
          BuildContext context, Widget child, ScrollableDetails details) =>
      child;
}
