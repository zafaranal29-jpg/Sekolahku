import 'dart:math';

import 'package:flutter/material.dart' hide Page;

import 'package:sekolahku/core/theme.dart';

class GCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const GCard({super.key, required this.child, this.padding = const EdgeInsets.all(18)});
  @override
  Widget build(BuildContext c) => Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: padding,
      decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
                color: kPrimary.withValues(alpha: .18),
                blurRadius: 18,
                offset: const Offset(0, 8))
          ]),
      child: child);
}

class Card2 extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color color;
  final VoidCallback? onTap;
  final Color? border;
  const Card2({super.key, required this.child, this.padding = const EdgeInsets.all(16),
    this.color = kSurface, this.onTap, this.border});
  @override
  Widget build(BuildContext c) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
          color: color,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(kRCard),
              side: BorderSide(color: border ?? kLine, width: border == null ? 1 : 1.6)),
          child: InkWell(
              borderRadius: BorderRadius.circular(kRCard),
              onTap: onTap,
              child: Padding(padding: padding, child: child))));
}

class Emoji extends StatelessWidget {
  final String e;
  final Color bg;
  final double size;
  const Emoji(this.e, {super.key, this.bg = kSoft, this.size = 46});
  @override
  Widget build(BuildContext c) => Container(
      width: size, height: size, alignment: Alignment.center,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(size * .32)),
      child: Text(e, style: TextStyle(fontSize: size * .5)));
}

/// Tile ikon Material berlatar lembut — varian resmi design system baru.
class IconTile extends StatelessWidget {
  final IconData icon;
  final double size;
  final Color bg;
  final Color fg;
  const IconTile(this.icon,
      {super.key, this.size = 44, this.bg = kSoft, this.fg = kPrimary});
  @override
  Widget build(BuildContext c) => Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
          color: bg, borderRadius: BorderRadius.circular(size * .32)),
      child: Icon(icon, size: size * .46, color: fg));
}

class Pill extends StatelessWidget {
  final String t;
  final Color bg, fg;
  const Pill(this.t, {super.key, this.bg = kSoft, this.fg = kPrimary});
  factory Pill.status(String s) {
    final (bg, fg) = switch (s) {
      'Selesai' || 'Disetujui' || 'Terbit' || 'Aktif' || 'Hadir' || 'Dikonfirmasi' ||
      'Siap Diambil' || 'Diverifikasi' || 'Ditemukan' =>
        (kGreenBg, kGreen),
      'Ditolak' || 'Dibatalkan' || 'Alpa' || 'Penuh' => (kRedBg, kRed),
      'Diterima' || 'Diklaim' || 'Diproses' || 'Ditanggapi' || 'Sakit' || 'Izin' =>
        (kBlueBg, Color(0xFF2563EB)),
      'Menunggu' || 'Menunggu Verifikasi' || 'Menunggu Persetujuan' || 'Terkirim' ||
      'Draf' =>
        (kYellowBg, kAmber),
      _ => (kSoft, kPrimary),
    };
    return Pill(s, bg: bg, fg: fg);
  }
  @override
  Widget build(BuildContext c) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(kRPill)),
      child: Text(t,
          style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700)));
}

class Btn extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool outlined;
  final IconData? icon;
  const Btn(this.label, this.onTap,
      {super.key, this.outlined = false, this.icon});
  @override
  Widget build(BuildContext c) {
    final shape =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRField));
    final child = Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      Text(label,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
      if (icon != null) ...[
        const SizedBox(width: 8),
        Icon(icon, size: 18),
      ],
    ]);
    return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: SizedBox(
            width: double.infinity, height: 52,
            child: outlined
                ? OutlinedButton(
                    style: OutlinedButton.styleFrom(
                        shape: shape,
                        backgroundColor: kSurface,
                        foregroundColor: kPrimary,
                        side: const BorderSide(color: kLine, width: 1.4)),
                    onPressed: onTap,
                    child: child)
                : FilledButton(
                    style: FilledButton.styleFrom(
                        backgroundColor: onTap == null ? kMuted : kPrimary,
                        shape: shape),
                    onPressed: onTap,
                    child: child)));
  }
}

class Field extends StatelessWidget {
  final String label;
  final TextEditingController? controller;
  final bool obscure;
  final int maxLines;
  final Widget? suffix;
  final IconData? icon;
  final String? hint;
  final Widget? labelAction;
  final void Function(String)? onChanged;
  final TextInputType? keyboardType;
  const Field(this.label,
      {super.key,
      this.controller,
      this.obscure = false,
      this.maxLines = 1,
      this.suffix,
      this.icon,
      this.hint,
      this.labelAction,
      this.onChanged,
      this.keyboardType});
  @override
  Widget build(BuildContext c) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(label.toUpperCase(), style: kMicro)),
          if (labelAction != null) labelAction!,
        ]),
        const SizedBox(height: 6),
        TextField(
            controller: controller,
            obscureText: obscure,
            maxLines: maxLines,
            onChanged: onChanged,
            keyboardType: keyboardType,
            style:
                const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
            decoration: InputDecoration(
                hintText: hint,
                fillColor: kField,
                prefixIcon:
                    icon == null ? null : Icon(icon, size: 18, color: kMuted),
                suffixIcon: suffix,
                isDense: true,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 15))),
      ]));
}

class H extends StatelessWidget {
  final String t;
  final String? more;
  final VoidCallback? onMore;
  const H(this.t, {super.key, this.more, this.onMore});
  @override
  Widget build(BuildContext c) => Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 10),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(t,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        if (more != null)
          GestureDetector(onTap: onMore,
              child: Text(more!,
                  style: const TextStyle(
                      color: kAccent,
                      fontWeight: FontWeight.w600,
                      fontSize: 12))),
      ]));
}

class Chips extends StatelessWidget {
  final List<String> items;
  final int selected;
  final void Function(int) onSelect;
  const Chips(this.items, this.selected, this.onSelect, {super.key});
  @override
  Widget build(BuildContext c) => SizedBox(
      height: 46,
      child: ListView(scrollDirection: Axis.horizontal, children: [
        for (var i = 0; i < items.length; i++)
          Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                  label: Text(items[i]),
                  selected: i == selected,
                  showCheckmark: false,
                  backgroundColor: kSurface,
                  selectedColor: kPrimary,
                  side: const BorderSide(color: kLine),
                  labelStyle: TextStyle(
                      color: i == selected ? Colors.white : kMuted,
                      fontWeight: FontWeight.w600,
                      fontSize: 12),
                  shape: const StadiumBorder(),
                  onSelected: (_) => onSelect(i)))
      ]));
}

class AppPage extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final Widget? bottom, action, fab;
  final bool back;
  const AppPage(this.title, this.children,
      {super.key, this.bottom, this.action, this.fab, this.back = true});

  /// Varian dengan argumen bernama (dipakai layar yang punya banyak parameter).
  const AppPage.named(this.title,
      {super.key,
      required this.children,
      this.bottom,
      this.action,
      this.fab,
      this.back = true});
  @override
  Widget build(BuildContext c) => Scaffold(
      backgroundColor: kBg,
      floatingActionButton: fab,
      body: SafeArea(
          child: Column(children: [
        Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
            child: SizedBox(
                height: 52,
                child: Stack(alignment: Alignment.center, children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 19, fontWeight: FontWeight.w800)),
                  if (back && Navigator.canPop(c))
                    Align(
                        alignment: Alignment.centerLeft,
                        child: Material(
                            color: kSurface,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                                side: const BorderSide(color: kLine)),
                            child: InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () => Navigator.maybePop(c),
                                child: const SizedBox(
                                    width: 40,
                                    height: 40,
                                    child: Icon(Icons.arrow_back_rounded,
                                        size: 20))))),
                  if (action != null)
                    Align(alignment: Alignment.centerRight, child: action),
                ]))),
        Expanded(
            child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: children)),
        if (bottom != null)
          Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: bottom),
      ])));
}

/// FAB standar aplikasi. `heroTag: null` WAJIB: shell memakai IndexedStack
/// sehingga beberapa FAB bisa hidup bersamaan dalam satu route — dengan tag
/// bawaan, Flutter melempar "multiple heroes share the same tag" saat transisi.
Widget fabAdd(VoidCallback f) => FloatingActionButton(
    heroTag: null,
    backgroundColor: kPrimary,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    onPressed: f,
    child: const Icon(Icons.add_rounded, color: Colors.white));

class Timeline extends StatelessWidget {
  final List<(String, String, bool)> steps;
  const Timeline(this.steps, {super.key});
  @override
  Widget build(BuildContext c) => Column(children: [
        for (var i = 0; i < steps.length; i++)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Column(children: [
              CircleAvatar(
                  radius: 13,
                  backgroundColor: steps[i].$3 ? kPrimary : kSoft,
                  child: steps[i].$3
                      ? const Icon(Icons.check_rounded,
                          size: 15, color: Colors.white)
                      : null),
              if (i < steps.length - 1)
                Container(
                    width: 2,
                    height: 34,
                    color: steps[i].$3 ? kPrimary : kLine),
            ]),
            const SizedBox(width: 12),
            Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(steps[i].$1,
                  style: TextStyle(fontWeight: FontWeight.w700, color: steps[i].$3 ? kInk : kMuted)),
              Text(steps[i].$2, style: const TextStyle(color: kMuted, fontSize: 12)),
            ])),
          ])
      ]);
}

/// QR dummy untuk mockup (ganti dengan package qr_flutter di produksi).
class QrBox extends StatelessWidget {
  final int seed;
  const QrBox(this.seed, {super.key});
  @override
  Widget build(BuildContext c) => CustomPaint(size: const Size(200, 200), painter: _QrPainter(seed));
}

class _QrPainter extends CustomPainter {
  final int seed;
  _QrPainter(this.seed);
  @override
  void paint(Canvas canvas, Size s) {
    const n = 21;
    final cell = s.width / n;
    final dark = Paint()..color = kInk;
    final white = Paint()..color = Colors.white;
    final rnd = Random(seed);
    bool finder(int r, int col) =>
        (r < 7 && col < 7) || (r < 7 && col >= n - 7) || (r >= n - 7 && col < 7);
    for (var r = 0; r < n; r++) {
      for (var col = 0; col < n; col++) {
        if (!finder(r, col) && rnd.nextBool()) {
          canvas.drawRect(Rect.fromLTWH(col * cell, r * cell, cell, cell), dark);
        }
      }
    }
    for (final o in [const Offset(0, 0), Offset((n - 7) * cell, 0), Offset(0, (n - 7) * cell)]) {
      canvas.drawRect(Rect.fromLTWH(o.dx, o.dy, 7 * cell, 7 * cell), dark);
      canvas.drawRect(Rect.fromLTWH(o.dx + cell, o.dy + cell, 5 * cell, 5 * cell), white);
      canvas.drawRect(Rect.fromLTWH(o.dx + 2 * cell, o.dy + 2 * cell, 3 * cell, 3 * cell), dark);
    }
  }

  @override
  bool shouldRepaint(_) => false;
}

/// Baris kartu: emoji + judul + subjudul + trailing (dipakai banyak layar).
Widget infoRow(String e, Color bg, String title, String sub, {Widget? trailing, VoidCallback? onTap}) => Card2(
    onTap: onTap,
    child: Row(children: [
      Emoji(e, bg: bg),
      const SizedBox(width: 12),
      Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
        const SizedBox(height: 2),
        Text(sub, style: const TextStyle(color: kMuted, fontSize: 12)),
      ])),
      if (trailing != null) trailing,
    ]));

class MiniBars extends StatelessWidget {
  final String title;
  final List<double> v;
  final List<String> l;
  const MiniBars(this.title, this.v, this.l, {super.key});
  @override
  Widget build(BuildContext c) => Card2(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        SizedBox(
            height: 110,
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (var i = 0; i < v.length; i++)
                Expanded(
                    child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                  Container(
                      height: v[i] <= 0 ? 6 : 85 * v[i],
                      margin: const EdgeInsets.symmetric(horizontal: 5),
                      decoration: BoxDecoration(color: v[i] <= 0 ? kSoft : kPrimary.withValues(alpha: .4 + .6 * v[i]), borderRadius: BorderRadius.circular(8))),
                  const SizedBox(height: 4),
                  Text(l[i], style: const TextStyle(fontSize: 10, color: kMuted)),
                ]))
            ])),
      ]));
}

Widget statBox(String n, String label, Color bg) => Expanded(
    child: Container(
        margin: const EdgeInsets.all(4),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: kSurface,
            borderRadius: BorderRadius.circular(kRCard),
            border: Border.all(color: kLine)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(n,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: kMuted, fontSize: 11.5)),
        ])));

/// Keadaan kosong yang ramah.
class EmptyState extends StatelessWidget {
  final String emoji;
  final String title;
  final String? sub;
  const EmptyState(this.emoji, this.title, {super.key, this.sub});
  @override
  Widget build(BuildContext c) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 16),
        child: Column(children: [
          Container(
              width: 66,
              height: 66,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: kSoft, borderRadius: BorderRadius.circular(22)),
              child: Text(emoji, style: const TextStyle(fontSize: 30))),
          const SizedBox(height: 12),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          if (sub != null) ...[
            const SizedBox(height: 4),
            Text(sub!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: kMuted, fontSize: 12)),
          ],
        ]),
      );
}

class LoadingBox extends StatelessWidget {
  const LoadingBox({super.key});
  @override
  Widget build(BuildContext c) => const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(child: CircularProgressIndicator()),
      );
}

/// Baris info ringkas: label di kiri, nilai di kanan.
Widget kv(String k, String v) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
            width: 120,
            child: Text(k, style: const TextStyle(color: kMuted, fontSize: 12))),
        Expanded(
            child: Text(v,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
      ]),
    );

/// Kartu ringkasan dengan aksi opsional.
Widget actionCard({
  required String emoji,
  required String title,
  required String sub,
  VoidCallback? onTap,
  Widget? trailing,
  Color bg = kSoft,
}) =>
    Card2(
      onTap: onTap,
      child: Row(children: [
        Emoji(emoji, bg: bg),
        const SizedBox(width: 12),
        Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          const SizedBox(height: 2),
          Text(sub,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: kMuted, fontSize: 12)),
        ])),
        trailing ??
            const Icon(Icons.chevron_right_rounded, size: 20, color: kMuted),
      ]),
    );