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
  entry = OverlayEntry(
      builder: (_) => LogoReveal(onDone: () {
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
    this.hold = const Duration(milliseconds: 420),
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
  static const _msMasuk = 620;
  static const _msKeluar = 460;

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

  /// Cincin yang mengelilingi logo: satu putaran 2,2 detik, mengulang terus
  /// selama lapisan masih menutup layar. Dimatikan tepat sebelum lapisan
  /// memudar supaya tidak ada frame yang terus dijadwalkan sesudahnya
  /// (`pumpAndSettle()` di test jadi tidak menggantung).
  late final AnimationController _cincin = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2200))
    ..repeat();

  late final Animation<double> _masuk =
      CurvedAnimation(parent: _in, curve: Curves.easeOutCubic);
  late final Animation<double> _keluar =
      CurvedAnimation(parent: _out, curve: Curves.easeInOutCubic);

  @override
  void initState() {
    super.initState();
    _jalan();
  }

  /// Denyut titik ke-[i] (0..2): bergantian terang, lalu kembali redup.
  double _denyut(double t, int i) {
    final geser = (t + i / 3) % 1.0;
    final naik = geser < .5 ? geser * 2 : (1 - geser) * 2;
    return (.25 + naik * .75).clamp(0.0, 1.0);
  }

  /// Masuk -> (tunggu selesai + diam [hold]) -> keluar.
  Future<void> _jalan() async {
    try {
      if (!widget.mulaiPenuh) await _in.forward().orCancel;
      final tunggu = widget.tunggu;
      if (tunggu != null) await tunggu;
      await _tahan.forward(from: 0).orCancel;
      _cincin.stop();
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
    _cincin.dispose();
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
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Transform.scale(
                  scale: skala,
                  child: SizedBox(
                    width: 188,
                    height: 188,
                    child: Stack(alignment: Alignment.center, children: [
                    // Cincin: garis tipis penuh + busur terang yang berputar.
                    AnimatedBuilder(
                      animation: _cincin,
                      builder: (c, _) => CustomPaint(
                        size: const Size.square(188),
                        painter: _CincinLogo(_cincin.value),
                      ),
                    ),
                      Container(
                        // Lambang diperbesar + berkas logo sudah bening.
                        width: 126,
                        height: 126,
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(34),
                          boxShadow: [
                            BoxShadow(
                                color: Colors.black.withValues(alpha: .22),
                                blurRadius: 30,
                                offset: const Offset(0, 14)),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(22),
                          child: Image.asset('assets/logo.png',
                              fit: BoxFit.contain),
                        ),
                      ),
                    ]),
                  ),
                ),
                const SizedBox(height: 26),
                // Nama aplikasi: tepat di bawah logo, ukurannya besar supaya
                // kebaca jelas -- dulu kecil dan terpisah jauh di bawah layar.
                Opacity(
                  // Memudar lebih cepat dari lapisannya.
                  opacity:
                      (_masuk.value * (1 - _keluar.value * 1.6)).clamp(0, 1),
                  child: const Text('SekolahKu',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          letterSpacing: 1.4,
                          fontWeight: FontWeight.w800)),
                ),
                const SizedBox(height: 10),
                // Indikator memuat: tiga titik yang berdenyut bergantian,
                // memakai ulang pengatur cincin supaya tidak ada animasi
                // berulang tambahan (menjaga `pumpAndSettle` di test).
                Opacity(
                  opacity:
                      (_masuk.value * (1 - _keluar.value * 1.6)).clamp(0, 1),
                  child: AnimatedBuilder(
                    animation: _cincin,
                    builder: (c, _) => Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < 3; i++)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: Opacity(
                              opacity: _denyut(_cincin.value, i),
                              child: Container(
                                width: 7,
                                height: 7,
                                decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ]);
      },
    );
  }
}

/// Garis lingkaran tipis mengelilingi logo + busur terang yang berputar
/// pelan. Busur pendek di belakangnya bikin gerakan terasa punya ekor.
class _CincinLogo extends CustomPainter {
  _CincinLogo(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final tengah = size.center(Offset.zero);
    final r = size.width / 2 - 1.5;

    final tipis = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withValues(alpha: .18);
    canvas.drawCircle(tengah, r, tipis);

    final busur = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: .92);

    final mulai = t * 2 * 3.14159265 - 1.5707963; // mulai dari atas
    canvas.drawArc(
        Rect.fromCircle(center: tengah, radius: r), mulai, 1.15, false, busur);

    // Ekor pudar di belakang busur utama.
    final ekor = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: .30);
    canvas.drawArc(Rect.fromCircle(center: tengah, radius: r), mulai - .34, .26,
        false, ekor);
  }

  @override
  bool shouldRepaint(_CincinLogo lama) => lama.t != t;
}
