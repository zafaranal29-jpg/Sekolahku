// Kumpulan animasi bersama supaya seluruh aplikasi bergerak dengan bahasa yang
// sama: masuk bertahap, angka berjalan, dan sentuhan kecil saat ditekan.
//
// Aturan pakai: animasi di sini halus dan cepat (150–450 ms) — tujuannya biar
// aplikasi terasa hidup, bukan pamer efek. Semua memakai kurva easeOut.
import 'package:flutter/material.dart';

/// Durasi standar supaya ritme antar layar konsisten.
class Anim {
  static const cepat = Duration(milliseconds: 160);
  static const sedang = Duration(milliseconds: 260);
  static const lambat = Duration(milliseconds: 420);
}

/// Penanda "putar ulang animasi masuk" untuk semua layar di bawahnya.
///
/// Shell menaikkan [pulse] tiap kali sebuah tab dipilih, jadi animasi masuk
/// (fade/naik, kilau kartu, angka berjalan) main lagi — bukan cuma saat
/// halaman pertama kali dibangun lalu diam selamanya di dalam IndexedStack.
class AnimReplay extends InheritedNotifier<ValueNotifier<int>> {
  const AnimReplay({
    super.key,
    required ValueNotifier<int> pulse,
    required super.child,
  }) : super(notifier: pulse);

  /// Nilai pulse saat ini; 0 kalau tidak ada shell di atasnya.
  static int of(BuildContext c) =>
      c.dependOnInheritedWidgetOfExactType<AnimReplay>()?.notifier?.value ?? 0;
}

/// Anak list yang muncul bertahap (fade + naik), urutannya berdasar [index].
/// Dipakai untuk kartu beranda, mading, nilai, dan produk.
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.index = 0,
    this.delayStep = 45,
    this.offset = .06,
  });

  final Widget child;
  final int index;

  /// Jeda antar item (ms) — makin kecil makin rapat.
  final int delayStep;

  /// Seberapa jauh item naik saat muncul (fraksi tinggi dirinya).
  final double offset;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: Anim.lambat)..forward();

  int _pulse = -1;

  @override
  void initState() {
    super.initState();
    // Selesai animasi → build ulang tanpa lapisan opacity (lihat build()).
    _c.addStatusListener((st) {
      if (st == AnimationStatus.completed && mounted) setState(() {});
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Tab dipilih lagi → animasi masuk diputar dari awal.
    final p = AnimReplay.of(context);
    if (_pulse != -1 && p != _pulse) _c.forward(from: 0);
    _pulse = p;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Sesudah selesai, lapisan opacity/geser DILEPAS: di Flutter Web lapisan
    // opacity yang tetap terpasang di atas konten yang di-scroll bisa
    // meninggalkan area abu-abu (layer bounds basi). Animasi tetap sama.
    if (_c.isCompleted) return widget.child;
    final t = CurvedAnimation(
      parent: _c,
      curve: Interval(
        (widget.index * widget.delayStep / 1000).clamp(0, .5),
        1,
        curve: Curves.easeOutCubic,
      ),
    );
    return FadeTransition(
      opacity: t,
      child: SlideTransition(
        position:
            Tween<Offset>(begin: Offset(0, widget.offset), end: Offset.zero)
                .animate(t),
        child: widget.child,
      ),
    );
  }
}

/// Angka yang berjalan dari 0 ke [value] — dipakai untuk rata-rata nilai,
/// kehadiran, dan rekap koperasi supaya angkanya tidak "muncul mendadak".
class AnimatedCount extends StatefulWidget {
  const AnimatedCount(
    this.value, {
    super.key,
    this.decimals = 0,
    this.style,
    this.prefix = '',
    this.suffix = '',
    this.duration = Anim.lambat,
    this.textAlign,
  });

  final double value;
  final int decimals;
  final TextStyle? style;
  final String prefix, suffix;
  final Duration duration;
  final TextAlign? textAlign;

  @override
  State<AnimatedCount> createState() => _AnimatedCountState();
}

class _AnimatedCountState extends State<AnimatedCount>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: widget.duration)..forward();

  int _pulse = -1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final p = AnimReplay.of(context);
    if (_pulse != -1 && p != _pulse) _c.forward(from: 0);
    _pulse = p;
  }

  @override
  void didUpdateWidget(AnimatedCount old) {
    super.didUpdateWidget(old);
    // Nilai berubah (mis. ganti anak/mapel) → mainkan lagi dari nilai lama.
    if (old.value != widget.value) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (c, _) {
          final t = Curves.easeOutCubic.transform(_c.value);
          final v = widget.value * t;
          return Text(
            '${widget.prefix}${v.toStringAsFixed(widget.decimals)}${widget.suffix}',
            style: widget.style,
            textAlign: widget.textAlign,
          );
        },
      );
}

/// Micro-interaction: isi mengecil sedikit saat ditekan (tombol/kartu terasa
/// "kena"). Dipasang di komponen bersama supaya konsisten di semua layar.
class PressScale extends StatefulWidget {
  const PressScale({
    super.key,
    required this.child,
    this.onTap,
    this.scale = .97,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scale;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _turun = false;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTapDown: (_) => setState(() => _turun = true),
        onTapUp: (_) => setState(() => _turun = false),
        onTapCancel: () => setState(() => _turun = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _turun ? widget.scale : 1,
          duration: Anim.cepat,
          curve: Curves.easeOut,
          child: widget.child,
        ),
      );
}

/// Kilau lembut yang menyapu sekali dari kiri ke kanan. Dipakai pada kartu hero
/// (beranda/login) supaya terasa premium tanpa bikin ramai.
class SheenSweep extends StatefulWidget {
  const SheenSweep({
    super.key,
    required this.child,
    this.repeat = false,
    this.delay = Duration.zero,
  });

  final Widget child;
  final bool repeat;
  final Duration delay;

  @override
  State<SheenSweep> createState() => _SheenSweepState();
}

class _SheenSweepState extends State<SheenSweep>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100));

  int _pulse = -1;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(widget.delay, () {
      if (!mounted) return;
      widget.repeat ? _c.repeat() : _c.forward();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final p = AnimReplay.of(context);
    // Kilau sekali-jalan ikut disapu ulang saat tabnya dibuka lagi.
    if (_pulse != -1 && p != _pulse && !widget.repeat) _c.forward(from: 0);
    _pulse = p;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (c, child) => ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (r) => LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: const [
              Colors.transparent,
              Color(0x33FFFFFF),
              Color(0x66FFFFFF),
              Color(0x33FFFFFF),
              Colors.transparent,
            ],
            stops: const [.35, .44, .5, .56, .65],
            transform: _Geser(_c.value),
          ).createShader(r),
          child: child,
        ),
        child: widget.child,
      );
}

class _Geser extends GradientTransform {
  const _Geser(this.t);
  final double t;
  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(bounds.width * (t * 2.6 - 1.3), 0, 0);
}

/// Teks yang muncul huruf per huruf (dipakai di splash: "SEKOLAHKU").
class LetterRise extends StatelessWidget {
  const LetterRise(
    this.text, {
    super.key,
    required this.progress,
    this.style,
    this.stepMs = 70,
    this.durationMs = 420,
  });

  final String text;
  final Animation<double> progress;
  final TextStyle? style;
  final int stepMs, durationMs;

  @override
  Widget build(BuildContext context) {
    final total = (text.length - 1) * stepMs + durationMs;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < text.length; i++)
          AnimatedBuilder(
            animation: progress,
            builder: (c, _) {
              final start = (i * stepMs) / total;
              final end = ((i * stepMs) + durationMs) / total;
              final t =
                  ((progress.value - start) / (end - start)).clamp(0.0, 1.0);
              final e = Curves.easeOutBack.transform(t);
              return Opacity(
                opacity: t.clamp(0.0, 1.0),
                child: Transform.translate(
                  offset: Offset(0, 14 * (1 - e)),
                  child: Text(text[i], style: style),
                ),
              );
            },
          ),
      ],
    );
  }
}

/// Cincin berdenyut — dipakai di sekitar logo splash dan ikon status kosong.
class PulseRing extends StatefulWidget {
  const PulseRing({
    super.key,
    required this.child,
    this.size = 124,
    this.color = Colors.white,
    this.maxAlpha = .10,
  });

  final Widget child;
  final double size;
  final Color color;
  final double maxAlpha;

  @override
  State<PulseRing> createState() => _PulseRingState();
}

class _PulseRingState extends State<PulseRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1600))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (c, child) => Stack(alignment: Alignment.center, children: [
          Transform.scale(
            scale: 1 + _c.value * .12,
            child: Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.color
                    .withValues(alpha: .04 + _c.value * widget.maxAlpha),
              ),
            ),
          ),
          child!,
        ]),
        child: widget.child,
      );
}

/// Ikon/ilustrasi status kosong yang mengapung pelan (biar tidak terlihat kaku).
class FloatBox extends StatefulWidget {
  const FloatBox({super.key, required this.child});
  final Widget child;

  @override
  State<FloatBox> createState() => _FloatBoxState();
}

class _FloatBoxState extends State<FloatBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2200))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (c, child) =>
            Transform.translate(offset: Offset(0, -4 * _c.value), child: child),
        child: widget.child,
      );
}

/// Transisi antar isi di dalam satu halaman (chip/sub-tab): berubah dengan
/// fade + geser halus, bukan ganti mendadak.
class SoftSwitcher extends StatelessWidget {
  const SoftSwitcher({super.key, required this.index, required this.child});
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: Anim.sedang,
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeIn,
        transitionBuilder: (c, anim) => FadeTransition(
          opacity: anim,
          child: SlideTransition(
            position:
                Tween<Offset>(begin: const Offset(.03, 0), end: Offset.zero)
                    .animate(anim),
            child: c,
          ),
        ),
        child: KeyedSubtree(key: ValueKey(index), child: child),
      );
}

/// Kartu hero dengan kilau sekali jalan saat pertama tampil.
class HeroSheen extends StatelessWidget {
  const HeroSheen({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      SheenSweep(delay: const Duration(milliseconds: 350), child: child);
}
