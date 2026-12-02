import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// =====================================================================
// PALET — mengikuti desain Stitch "SekolahKu School Management App"
//   navy  = brand / header / tombol utama
//   biru  = aksi sekunder, badge kategori
//   amber = status menunggu / terbit
//   merah = bahaya / hapus
// =====================================================================
const kPrimary = Color(0xFF10294A); // navy brand
const kPrimaryDark = Color(0xFF0A1B33); // ujung gradien
const kAccent = Color(0xFF2F6BFF); // biru aksi
const kBg = Color(0xFFF6F7F9); // latar aplikasi
const kSurface = Color(0xFFFFFFFF);
const kInk = Color(0xFF0F172A);
const kMuted = Color(0xFF6B7A90);
const kLine = Color(0xFFE5E9F0); // garis kartu / field
const kField = Color(0xFFEDF2FB); // isian field (biru sangat lembut, ikut Stitch)

const kSoft = Color(0xFFEAF1FB); // biru sangat lembut (chip halus)
const kSkeleton = Color(0xFFE8EDF6); // balok skeleton saat memuat data
const kGreen = Color(0xFF16A34A);
const kGreenBg = Color(0xFFE7F6EC);
const kAmber = Color(0xFFB7791F);
const kAmberBg = Color(0xFFFBEFD3); // badge "Portal Resmi Sekolah"
const kYellowBg = Color(0xFFFDF1DC);
const kRed = Color(0xFFE14B4B);
const kRedBg = Color(0xFFFDE8E8);
const kBlueBg = Color(0xFFEAF1FB);
const kLavenderBg = Color(0xFFEEF0FB); // tombol sekunder / catatan

// Bentuk & jarak
const double kRCard = 18;
const double kRField = 14;
const double kRPill = 999;

// Tipografi
TextTheme appTextTheme() =>
    GoogleFonts.plusJakartaSansTextTheme().apply(
      bodyColor: kInk,
      displayColor: kInk,
    );

ThemeData buildTheme() => ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: kBg,
      textTheme: appTextTheme(),
      // Semua perpindahan halaman (termasuk route bawaan package lain) pakai
      // fade + geser halus, bukan geser penuh ala Android lama.
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: FadeSlideTransitionsBuilder(),
        TargetPlatform.iOS: FadeSlideTransitionsBuilder(),
        TargetPlatform.windows: FadeSlideTransitionsBuilder(),
        TargetPlatform.macOS: FadeSlideTransitionsBuilder(),
        TargetPlatform.linux: FadeSlideTransitionsBuilder(),
        TargetPlatform.fuchsia: FadeSlideTransitionsBuilder(),
      }),
      colorScheme: ColorScheme.fromSeed(
        seedColor: kPrimary,
        primary: kPrimary,
        secondary: kAccent,
        surface: kSurface,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: kSurface,
        surfaceTintColor: Colors.transparent,
        foregroundColor: kInk,
        elevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: kField,
        hintStyle: const TextStyle(color: kMuted, fontSize: 13),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(kRField),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(kRField),
          borderSide: const BorderSide(color: kLine),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(kRField),
          borderSide: const BorderSide(color: kPrimary, width: 1.4),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: kPrimary,
          foregroundColor: Colors.white,
          textStyle:
              const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(kRField)),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: kPrimary,
        contentTextStyle: TextStyle(color: Colors.white, fontSize: 13),
      ),
      splashColor: kSoft,
      highlightColor: kSoft,
    );

String rp(int v) =>
    'Rp ${v.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => '.')}';

Future<T?> go<T>(BuildContext c, Widget w) =>
    Navigator.push<T>(c, FadeSlideRoute<T>(builder: (_) => w));

void toast(BuildContext c, String m) => ScaffoldMessenger.of(c).showSnackBar(
      SnackBar(
        content: Text(m),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        duration: const Duration(milliseconds: 2200),
      ),
    );

/// Rute transisi bersama: halaman baru memudar sambil naik sedikit.
///
/// Dipasang di [go] supaya semua perpindahan halaman punya ritme yang sama
/// (dulu semua pakai MaterialPageRoute: geser penuh, terasa kaku).
class FadeSlideRoute<T> extends PageRouteBuilder<T> {
  FadeSlideRoute({required WidgetBuilder builder, super.settings})
      : super(
          transitionDuration: const Duration(milliseconds: 260),
          reverseTransitionDuration: const Duration(milliseconds: 170),
          pageBuilder: (c, _, __) => builder(c),
          transitionsBuilder: (c, anim, _, child) {
            final t = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
            return FadeTransition(
              opacity: t,
              child: SlideTransition(
                position: Tween<Offset>(
                        begin: const Offset(0, .035), end: Offset.zero)
                    .animate(t),
                child: child,
              ),
            );
          },
        );
}

/// Gradien brand: navy tua (dipakai header, kartu capaian, hero).
const gradient = LinearGradient(
    colors: [Color(0xFF16345C), kPrimaryDark],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight);

/// Gradien navy yang lebih terang, untuk kartu kecil.
const gradientSoft = LinearGradient(
    colors: [Color(0xFF1D3F6B), kPrimary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight);

/// Label mikro kapital (SEMESTER GANJIL, EMAIL / NIS / NIP).
const kMicro = TextStyle(
    fontSize: 10.5,
    letterSpacing: .8,
    fontWeight: FontWeight.w700,
    color: kMuted);
/// Transisi halaman: fade + geser naik tipis. Dipakai sebagai default semua
/// platform lewat `pageTransitionsTheme` supaya perilaku route bawaan seragam
/// dengan [go].
class FadeSlideTransitionsBuilder extends PageTransitionsBuilder {
  const FadeSlideTransitionsBuilder();

  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context,
      Animation<double> animation, Animation<double> secondary, Widget child) {
    final t = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: t,
      child: SlideTransition(
        position:
            Tween<Offset>(begin: const Offset(0, .03), end: Offset.zero)
                .animate(t),
        child: child,
      ),
    );
  }
}
