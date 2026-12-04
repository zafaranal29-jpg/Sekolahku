// Skeleton loader bergaya shimmer/pulse — dipakai saat data masih dimuat
// supaya bentuk halaman sudah kelihatan sebelum isinya datang.
import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Membungkus widget apa pun dengan efek kilau (shimmer) yang bergerak.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child, this.enabled = true});

  final Widget child;
  final bool enabled;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1300))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    return AnimatedBuilder(
      animation: _c,
      builder: (c, child) => ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (bounds) => LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: const [kSkeleton, Color(0xFFF7F9FD), kSkeleton],
          stops: const [.25, .5, .75],
          transform: _SlideGradient(_c.value),
        ).createShader(bounds),
        child: child,
      ),
      child: widget.child,
    );
  }
}

class _SlideGradient extends GradientTransform {
  const _SlideGradient(this.t);
  final double t;

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(bounds.width * (t * 2 - 1), 0, 0);
}

/// Balok abu-abu dasar untuk semua skeleton.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.width,
    this.height = 14,
    this.radius = 8,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: kSkeleton,
          borderRadius: BorderRadius.circular(radius),
        ),
      );
}

/// Lingkaran skeleton (foto profil / avatar).
class SkeletonCircle extends StatelessWidget {
  const SkeletonCircle({super.key, this.size = 44});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration:
            const BoxDecoration(color: kSkeleton, shape: BoxShape.circle),
      );
}

/// Kartu isi feed (mading / pengumuman): gambar 16:9 + judul + 2 baris teks.
class SkeletonFeedCard extends StatelessWidget {
  const SkeletonFeedCard({super.key, this.imageHeight = 132});
  final double imageHeight;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: kSurface,
          borderRadius: BorderRadius.circular(kRCard),
          border: Border.all(color: kLine),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonBox(height: imageHeight, radius: 14),
            const SizedBox(height: 12),
            const SkeletonBox(height: 13, width: 210),
            const SizedBox(height: 8),
            const SkeletonBox(height: 11, width: 260),
            const SizedBox(height: 6),
            const SkeletonBox(height: 11, width: 150),
          ],
        ),
      );
}

/// Grid produk koperasi 2 kolom.
class SkeletonProductGrid extends StatelessWidget {
  const SkeletonProductGrid({super.key, this.count = 6});
  final int count;

  @override
  Widget build(BuildContext context) => GridView.builder(
        padding: EdgeInsets.zero,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: count,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: .72,
        ),
        itemBuilder: (c, i) => Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: kSurface,
            borderRadius: BorderRadius.circular(kRCard),
            border: Border.all(color: kLine),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                  child: SkeletonBox(height: double.infinity, radius: 14)),
              const SizedBox(height: 10),
              const SkeletonBox(height: 12, width: 90),
              const SizedBox(height: 6),
              const SkeletonBox(height: 11, width: 60),
            ],
          ),
        ),
      );
}

/// Daftar baris (nilai, pesanan, riwayat) — ikon + 2 baris teks.
class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.count = 5, this.hasLeading = true});
  final int count;
  final bool hasLeading;

  @override
  Widget build(BuildContext context) => Column(
        children: List.generate(
          count,
          (i) => Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: kSurface,
              borderRadius: BorderRadius.circular(kRCard),
              border: Border.all(color: kLine),
            ),
            child: Row(
              children: [
                if (hasLeading) ...[
                  const SkeletonBox(width: 42, height: 42, radius: 12),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonBox(height: 12, width: 120 + (i % 3) * 30),
                      const SizedBox(height: 8),
                      const SkeletonBox(height: 10, width: 200),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                const SkeletonBox(width: 38, height: 16, radius: 8),
              ],
            ),
          ),
        ),
      );
}

/// Kartu grafik: batang-batang dengan tinggi acak tetap (pulse).
class SkeletonChart extends StatelessWidget {
  const SkeletonChart({super.key, this.bars = 5, this.height = 96});
  final int bars;
  final double height;

  @override
  Widget build(BuildContext context) {
    const ratios = [.55, .8, .4, .95, .65, .75, .5];
    return Container(
      height: height,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      decoration: BoxDecoration(
        color: kSurface,
        borderRadius: BorderRadius.circular(kRCard),
        border: Border.all(color: kLine),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(bars, (i) {
          final r = ratios[i % ratios.length];
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: SkeletonBox(height: (height - 34) * r, radius: 6),
            ),
          );
        }),
      ),
    );
  }
}

/// Kerangka kartu statistik berjajar.
class SkeletonStatRow extends StatelessWidget {
  const SkeletonStatRow({super.key, this.count = 3});
  final int count;

  @override
  Widget build(BuildContext context) => Row(
        children: List.generate(count, (i) {
          return Expanded(
            child: Container(
              margin: EdgeInsets.only(right: i == count - 1 ? 0 : 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: kSurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: kLine),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(height: 16, width: 34),
                  SizedBox(height: 8),
                  SkeletonBox(height: 9, width: 54),
                ],
              ),
            ),
          );
        }),
      );
}

/// Kerangka halaman profil: avatar besar + nama + beberapa baris menu.
class SkeletonProfile extends StatelessWidget {
  const SkeletonProfile({super.key});

  @override
  Widget build(BuildContext context) => Column(
        children: [
          const SizedBox(height: 8),
          const SkeletonCircle(size: 84),
          const SizedBox(height: 14),
          const SkeletonBox(height: 16, width: 160),
          const SizedBox(height: 8),
          const SkeletonBox(height: 11, width: 110),
          const SizedBox(height: 22),
          const SkeletonList(count: 4),
        ],
      );
}
