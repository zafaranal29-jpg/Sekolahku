// Overlay logo navy -- dipakai DUA tempat supaya transisinya persis sama:
//   1. sesudah login, sebelum beranda tampil (playLoginReveal);
//   2. saat aplikasi pertama dibuka, sebelum halaman login tampil (BootGate).
// Idenya: layar ditutup lapisan navy berlogo, halaman tujuan sudah siap di
// belakangnya, lalu lapisan memudar -- jadi terasa satu gerakan, bukan lompatan.
import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// Jalankan transisi lalu pindah halaman. [onPeak] dipanggil saat lapisan
/// sudah menutupi layar.
void playLoginReveal(BuildContext c, {required VoidCallback onPeak}) {
  final overlay = Overlay.maybeOf(c, rootOverlay: true);
  if (overlay == null) {
    onPeak();
    return;
  }
  late OverlayEntry entry;
  entry = OverlayEntry(builder: (_) => LogoReveal(onDone: () {
        if (entry.mounted) entry.remove();
      }));
  overlay.insert(entry);
  // Beri waktu satu frame supaya overlay benar-benar terpasang dulu.
  WidgetsBinding.instance.addPostFrameCallback((_) => onPeak());
}

/// Lapisan navy + logo yang menutup layar lalu memudar.
///
/// - [hold]      : lama logo diam sebelum mulai memudar.
/// - [tunggu]    : pekerjaan yang harus selesai dulu (mis. cek sesi). Kalau
///                 belum selesai, logo tetap diam -- tidak ada halaman kosong.
/// - [mulaiPenuh]: `true` kalau lapisan sudah tampil sejak frame pertama
///                 (kasus boot: layar sudah navy dari `index.html`), jadi
///                 logonya tidak "tumbuh" lagi.
class LogoReveal extends StatefulWidget {
  const LogoReveal({
    super.key,
    required this.onDone,
    this.hold = const Duration(milliseconds: 260),
    this.tunggu,
    this.mulaiPenuh = false,
  });

  final VoidCallback onDone;
  final Duration hold;
  final Future<void>? tunggu;
  final bool mulaiPenuh;

  @override
  State<LogoReveal> createState() => _LogoRevealState();
}

class _LogoRevealState extends State<LogoReveal> with TickerProviderStateMixin {
  static const _msMasuk = 460;
  static const _msKeluar = 380;

  late final AnimationController _in = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: _msMasuk),
    value: widget.mulaiPenuh ? 1 : 0,
  );
  late final AnimationController _out = AnimationController(
      vsync: this, duration: const Duration(milliseconds: _msKeluar));

  /// Jeda ditahan dengan controller (bukan `Future.delayed`) supaya frame tetap
  /// dijadwalkan selama logo diam — kalau tidak, `pumpAndSettle()` di test
  /// berhenti sebelum jeda selesai dan overlay tidak pernah dilepas.
  late final AnimationController _tahan =
      AnimationController(vsync: this, duration: widget.hold);

  late final Animation<double> _masuk =
      CurvedAnimation(parent: _in, curve: Curves.easeOutCubic);
  late final Animation<double> _keluar =
      CurvedAnimation(parent: _out, curve: Curves.easeInOutCubic);

  @override
  void initState() {
    super.initState();
    _jalan();
  }

  /// Masuk -> (tunggu selesai + diam [hold]) -> keluar.
  Future<void> _jalan() async {
    try {
      if (!widget.mulaiPenuh) await _in.forward().orCancel;
      final tunggu = widget.tunggu;
      if (tunggu != null) await tunggu;
      await _tahan.forward(from: 0).orCancel;
      await _out.forward().orCancel;
    } catch (_) {
      return; // widget dilepas di tengah jalan
    }
    widget.onDone();
  }

  @override
  void dispose() {
    _in.dispose();
    _out.dispose();
    _tahan.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return AnimatedBuilder(
      animation: Listenable.merge([_in, _out]),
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
