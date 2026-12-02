// Transisi masuk aplikasi: logo menutupi layar sebentar, beranda dibuka di
// belakangnya, lalu lapisan navy memudar — supaya perpindahan dari login ke
// beranda terasa satu gerakan, bukan lompatan halaman.
import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// Jalankan transisi. [onPeak] dipanggil saat lapisan sudah menutupi layar —
/// di situ pemanggil melakukan navigasi ke halaman tujuan.
void playLoginReveal(BuildContext c, {required VoidCallback onPeak}) {
  final overlay = Overlay.maybeOf(c, rootOverlay: true);
  if (overlay == null) {
    onPeak();
    return;
  }
  late OverlayEntry entry;
  entry = OverlayEntry(builder: (_) => _LogoReveal(onDone: () {
        if (entry.mounted) entry.remove();
      }));
  overlay.insert(entry);
  // Beri waktu satu frame supaya overlay benar-benar terpasang dulu.
  WidgetsBinding.instance.addPostFrameCallback((_) => onPeak());
}

class _LogoReveal extends StatefulWidget {
  const _LogoReveal({required this.onDone});
  final VoidCallback onDone;

  @override
  State<_LogoReveal> createState() => _LogoRevealState();
}

class _LogoRevealState extends State<_LogoReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1150));

  /// Masuk: 0 → .40 (lapisan menutup) · Jeda: .40 → .62 · Keluar: .62 → 1.
  late final Animation<double> _masuk = CurvedAnimation(
      parent: _c, curve: const Interval(0, .40, curve: Curves.easeOutCubic));
  late final Animation<double> _keluar = CurvedAnimation(
      parent: _c, curve: const Interval(.62, 1, curve: Curves.easeInOutCubic));

  @override
  void initState() {
    super.initState();
    _c.forward().whenComplete(widget.onDone);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return AnimatedBuilder(
      animation: _c,
      builder: (c, _) {
        // Lapisan navy: menutup lalu menghilang.
        final op = (_masuk.value * (1 - _keluar.value)).clamp(0.0, 1.0);
        // Logo: membesar saat masuk, sedikit lebih besar lagi saat keluar.
        final skala = .55 + _masuk.value * .45 + _keluar.value * .35;
        return Stack(children: [
          Positioned.fill(
            child: Opacity(
              opacity: op,
              child: Container(
                decoration: const BoxDecoration(gradient: gradient),
              ),
            ),
          ),
          Center(
            child: Opacity(
              opacity: op,
              child: Transform.scale(
                scale: skala,
                child: Container(
                  width: 96,
                  height: 96,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withValues(alpha: .22),
                          blurRadius: 30,
                          offset: const Offset(0, 14)),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child:
                        Image.asset('assets/logo.png', fit: BoxFit.contain),
                  ),
                ),
              ),
            ),
          ),
          // Nama aplikasi memudar lebih cepat dari lapisannya.
          Positioned(
            left: 0,
            right: 0,
            bottom: size.height * .18,
            child: Opacity(
              opacity: (_masuk.value * (1 - _keluar.value * 1.6)).clamp(0, 1),
              child: const Text('SEKOLAHKU',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      letterSpacing: 3,
                      fontWeight: FontWeight.w800)),
            ),
          ),
        ]);
      },
    );
  }
}