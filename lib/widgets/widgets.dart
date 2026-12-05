import 'dart:async';
import 'dart:math';
import 'package:sekolahku/widgets/skeleton.dart';

import 'package:flutter/material.dart' hide Page;

import 'package:sekolahku/core/galat.dart';
import 'package:sekolahku/core/koneksi.dart';
import 'package:sekolahku/core/theme.dart';
import 'package:sekolahku/core/validasi.dart';
import 'package:sekolahku/widgets/animations.dart';

class GCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  const GCard(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.all(18),
      this.onTap});
  @override
  Widget build(BuildContext c) => Container(
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: onTap == null ? Clip.none : Clip.antiAlias,
      decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
                color: kPrimary.withValues(alpha: .18),
                blurRadius: 18,
                offset: const Offset(0, 8))
          ]),
      child: onTap == null
          ? Padding(padding: padding, child: child)
          // Ripple tetap terlihat di atas gradien karena Material-nya transparan.
          : Material(
              type: MaterialType.transparency,
              child: InkWell(
                  borderRadius: BorderRadius.circular(22),
                  onTap: onTap,
                  child: Padding(padding: padding, child: child))));
}

class Card2 extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color color;
  final VoidCallback? onTap;
  final Color? border;
  const Card2(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.all(16),
      this.color = kSurface,
      this.onTap,
      this.border});
  @override
  Widget build(BuildContext c) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
          color: color,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(kRCard),
              side: BorderSide(
                  color: border ?? kLine, width: border == null ? 1 : 1.6)),
          child: InkWell(
              borderRadius: BorderRadius.circular(kRCard),
              onTap: onTap,
              child: Padding(padding: padding, child: child))));
}

/// Peta emoji → ikon garis Material.
///
/// Data lama (mading, agenda, fasilitas, produk) menyimpan emoji di Firestore.
/// Daripada mengubah semua dokumen, emoji dipetakan ke ikon di lapisan UI —
/// tampilan tetap memakai ikon garis seperti desain Stitch.
IconData? iconForEmoji(String e) {
  final raw = e.trim();
  final base = raw.replaceAll('\uFE0F', '');
  return _emojiIcons[raw] ?? _emojiIcons[base] ?? _emojiIcons['$base\uFE0F'];
}

const _emojiIcons = <String, IconData>{
  '📊': Icons.insights_rounded,
  '📈': Icons.trending_up_rounded,
  '📉': Icons.trending_down_rounded,
  '🗓️': Icons.event_note_rounded,
  '📅': Icons.calendar_month_rounded,
  '📆': Icons.calendar_today_rounded,
  '📝': Icons.edit_note_rounded,
  '📓': Icons.menu_book_rounded,
  '📒': Icons.menu_book_outlined,
  '✏️': Icons.edit_rounded,
  '🎒': Icons.backpack_outlined,
  '📣': Icons.campaign_rounded,
  '📢': Icons.campaign_outlined,
  '📌': Icons.push_pin_rounded,
  '📎': Icons.attach_file_rounded,
  '✅': Icons.verified_rounded,
  '✔️': Icons.check_circle_outline_rounded,
  '⚠️': Icons.warning_amber_rounded,
  '💬': Icons.forum_outlined,
  '🧾': Icons.receipt_long_rounded,
  '📦': Icons.inventory_2_outlined,
  '🛍️': Icons.shopping_bag_outlined,
  '🛠️': Icons.handyman_outlined,
  '🏫': Icons.school_rounded,
  '🏢': Icons.apartment_rounded,
  '🏟️': Icons.stadium_outlined,
  '🏖️': Icons.beach_access_outlined,
  '👥': Icons.groups_rounded,
  '🧑‍🎓': Icons.school_outlined,
  '👨‍👩‍👧': Icons.family_restroom_rounded,
  '👋': Icons.waving_hand_rounded,
  '🔗': Icons.link_rounded,
  '🍱': Icons.rice_bowl_rounded,
  '🍚': Icons.rice_bowl_outlined,
  '🍙': Icons.lunch_dining_rounded,
  '🥪': Icons.lunch_dining_outlined,
  '🧃': Icons.local_drink_rounded,
  '💧': Icons.water_drop_outlined,
  '☕': Icons.coffee_rounded,
  '📚': Icons.auto_stories_rounded,
  '🗂️': Icons.folder_copy_outlined,
  '🔔': Icons.notifications_none_rounded,
  '⚙️': Icons.settings_outlined,
  '🕒': Icons.schedule_rounded,
  '📍': Icons.place_outlined,
  '🧹': Icons.cleaning_services_outlined,
  '🚻': Icons.wc_rounded,
  '💡': Icons.lightbulb_outline_rounded,
  '🌐': Icons.public_rounded,
  '🏆': Icons.emoji_events_outlined,
  '🎯': Icons.gps_fixed_rounded,
  '📤': Icons.upload_file_outlined,
  '📥': Icons.download_outlined,
};

/// Ikon pengganti emoji; kalau tak ada padanan, tampilkan inisial ikon netral.
class Emoji extends StatelessWidget {
  final String e;
  final Color bg;
  final double size;
  final Color? fg;
  const Emoji(this.e, {super.key, this.bg = kSoft, this.size = 46, this.fg});

  @override
  Widget build(BuildContext c) {
    final icon = iconForEmoji(e);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
          color: bg, borderRadius: BorderRadius.circular(size * .32)),
      child: icon != null
          ? Icon(icon, size: size * .46, color: fg ?? kPrimary)
          : Text(e, style: TextStyle(fontSize: size * .5)),
    );
  }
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
      'Selesai' ||
      'Disetujui' ||
      'Terbit' ||
      'Aktif' ||
      'Hadir' ||
      'Dikonfirmasi' ||
      'Siap Diambil' ||
      'Diverifikasi' ||
      'Ditemukan' =>
        (kGreenBg, kGreen),
      'Ditolak' || 'Dibatalkan' || 'Alpa' || 'Penuh' => (kRedBg, kRed),
      'Diterima' ||
      'Diklaim' ||
      'Diproses' ||
      'Ditanggapi' ||
      'Sakit' ||
      'Izin' =>
        (kBlueBg, Color(0xFF2563EB)),
      'Menunggu' ||
      'Menunggu Verifikasi' ||
      'Menunggu Persetujuan' ||
      'Terkirim' ||
      'Draf' =>
        (kYellowBg, kAmber),
      _ => (kSoft, kPrimary),
    };
    return Pill(s, bg: bg, fg: fg);
  }
  @override
  Widget build(BuildContext c) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(kRPill)),
      child: Text(t,
          style: TextStyle(
              color: fg, fontSize: 11.5, fontWeight: FontWeight.w700)));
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
        child: TekanSkala(
            enabled: onTap != null,
            child: SizedBox(
                width: double.infinity,
                height: 52,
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
                        child: child))));
  }
}

/// Efek "tombol turun" ala [PressScale], tapi memakai [Listener] alih-alih
/// [GestureDetector].
///
/// Alasannya penting: tombol sudah punya InkWell sendiri. GestureDetector yang
/// dibungkuskan di dalam tombol akan memenangkan arena gesture (ripple mati,
/// onPressed tak pernah dipanggil), dan yang dibungkuskan di luar tetap merebut
/// tap setelah 100 ms (deadline kPressTimeout → accepted). [Listener] hanya
/// mengintip pointer tanpa bertanding, jadi ripple & onTap tetap utuh.
class TekanSkala extends StatefulWidget {
  const TekanSkala({
    super.key,
    required this.child,
    this.enabled = true,
    this.scale = .97,
  });

  final Widget child;
  final bool enabled;
  final double scale;

  @override
  State<TekanSkala> createState() => _TekanSkalaState();
}

class _TekanSkalaState extends State<TekanSkala> {
  bool _turun = false;

  void _set(bool v) {
    if (_turun == v) return;
    setState(() => _turun = v);
  }

  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: widget.enabled ? (_) => _set(true) : null,
        onPointerUp: (_) => _set(false),
        onPointerCancel: (_) => _set(false),
        child: AnimatedScale(
          scale: _turun ? widget.scale : 1,
          duration: Anim.cepat,
          curve: Curves.easeOut,
          child: widget.child,
        ),
      );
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

  /// Kolom validasi. Kalau diisi, kolom ini bisa ditandai merah + bergetar
  /// (lihat `core/validasi.dart`) tanpa membuat kolom lain ikut merah.
  final Kolom? kolom;

  /// Dijalankan tiap isi berubah — dipakai layar yang perlu menghitung ulang
  /// sesuatu saat pengguna mengetik.
  final VoidCallback? onKetik;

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
      this.keyboardType,
      this.kolom,
      this.onKetik});

  @override
  Widget build(BuildContext c) {
    final k = kolom;
    if (k == null) return _isi(c, false);
    return ListenableBuilder(
      listenable: k,
      builder: (c, _) => KolomGetar(kolom: k, child: _isi(c, k.salah)),
    );
  }

  Widget _isi(BuildContext c, bool salah) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
              child: Text(label.toUpperCase(),
                  style: salah ? kMicro.copyWith(color: kRed) : kMicro)),
          if (labelAction != null) labelAction!,
        ]),
        const SizedBox(height: 6),
        TextField(
            controller: controller,
            obscureText: obscure,
            maxLines: maxLines,
            keyboardType: keyboardType,
            onChanged: (v) {
              // Kolom yang sudah merah langsung bersih begitu isinya diperbaiki.
              if (salah) kolom?.bersih();
              onChanged?.call(v);
              onKetik?.call();
            },
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
            decoration: InputDecoration(
                hintText: hint,
                fillColor: salah ? kRedBg : kField,
                prefixIcon: icon == null
                    ? null
                    : Icon(icon, size: 18, color: salah ? kRed : kMuted),
                suffixIcon: suffix,
                isDense: true,
                errorText: salah ? kolom?.pesan : null,
                errorStyle: const TextStyle(
                    color: kRed, fontSize: 11.5, fontWeight: FontWeight.w600),
                errorMaxLines: 2,
                errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(kRField),
                    borderSide: const BorderSide(color: kRed, width: 1.4)),
                focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(kRField),
                    borderSide: const BorderSide(color: kRed, width: 1.6)),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 15))),
      ]));
}

/// Membungkus satu kolom form supaya bergetar saat ditandai salah.
///
/// Getaran cuma isyarat sesaat: begitu animasinya selesai, lapisan Transform
/// dilepas. Kalau dibiarkan terpasang di atas konten yang digulir, Flutter Web
/// suka meninggalkan area abu-abu.
class KolomGetar extends StatefulWidget {
  const KolomGetar({super.key, required this.kolom, required this.child});

  final Kolom kolom;
  final Widget child;

  @override
  State<KolomGetar> createState() => _KolomGetarState();
}

class _KolomGetarState extends State<KolomGetar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 380));

  /// Getaran kiri-kanan yang mereda.
  late final Animation<double> _g = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 0, end: -9), weight: 1),
    TweenSequenceItem(tween: Tween(begin: -9, end: 8), weight: 2),
    TweenSequenceItem(tween: Tween(begin: 8, end: -5), weight: 2),
    TweenSequenceItem(tween: Tween(begin: -5, end: 3), weight: 2),
    TweenSequenceItem(tween: Tween(begin: 3, end: 0), weight: 1),
  ]).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut));

  int _goyang = 0;

  @override
  void initState() {
    super.initState();
    _goyang = widget.kolom.goyang;
    widget.kolom.addListener(_cek);
  }

  @override
  void dispose() {
    widget.kolom.removeListener(_cek);
    _c.dispose();
    super.dispose();
  }

  void _cek() {
    if (!mounted || widget.kolom.goyang == _goyang) return;
    _goyang = widget.kolom.goyang;
    _c.forward(from: 0);
  }

  @override
  Widget build(BuildContext c) => AnimatedBuilder(
        animation: _c,
        builder: (c, child) => _c.value == 0
            ? child!
            : Transform.translate(offset: Offset(_g.value, 0), child: child),
        child: widget.child,
      );
}

/// Penanda salah untuk pilihan (dropdown, chip, kartu pilih): bergetar dan
/// menampilkan pesan merah di bawahnya tanpa mengubah bentuk pilihannya.
class TandaKolom extends StatelessWidget {
  final Kolom kolom;
  final Widget child;
  const TandaKolom({super.key, required this.kolom, required this.child});

  @override
  Widget build(BuildContext c) => ListenableBuilder(
        listenable: kolom,
        builder: (c, _) => KolomGetar(
          kolom: kolom,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            child,
            if (kolom.salah)
              Padding(
                padding: const EdgeInsets.only(left: 2, top: 2, bottom: 6),
                child: Row(children: [
                  const Icon(Icons.error_outline_rounded,
                      size: 13, color: kRed),
                  const SizedBox(width: 5),
                  Expanded(
                      child: Text(kolom.pesan!,
                          style: const TextStyle(
                              color: kRed,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600))),
                ]),
              ),
          ]),
        ),
      );
}

/// Panel galat tingkat formulir (bukan per kolom). Dipakai saat sistem yang
/// menolak — mis. akun belum diverifikasi wali kelas atau jaringan putus.
class PanelGalat extends StatelessWidget {
  final String pesan;
  const PanelGalat(this.pesan, {super.key});

  @override
  Widget build(BuildContext c) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: kRedBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: kRed.withValues(alpha: .35)),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.error_outline_rounded, size: 16, color: kRed),
          const SizedBox(width: 8),
          Expanded(
              child: Text(pesan,
                  style: const TextStyle(
                      color: kRed,
                      fontSize: 12,
                      height: 1.45,
                      fontWeight: FontWeight.w600))),
        ]),
      );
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
          GestureDetector(
              onTap: onMore,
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
      // Fade di tepi kanan: chip yang terpotong jadi terbaca sebagai
      // "masih bisa digeser", bukan sebagai layout yang rusak.
      child: ShaderMask(
          shaderCallback: (r) => const LinearGradient(
                colors: [Colors.black, Colors.black, Colors.transparent],
                // Fade lebih lebar: chip yang terpotong harus terbaca
                // "masih bisa digeser", bukan "layout rusak".
                stops: [0, .82, 1],
              ).createShader(r),
          blendMode: BlendMode.dstIn,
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
                      onSelected: (_) => onSelect(i))),
            // Ruang ekstra: tanpa ini chip terakhir selalu terpotong di tepi.
            const SizedBox(width: 24),
          ])));
}

/// Pita tipis di atas isi halaman saat Firestore hanya memberi data cache.
///
/// Firestore diam saat jaringan mati, jadi tanpa pita ini layar terlihat
/// normal padahal isinya bisa basi. Hilang otomatis begitu snapshot server
/// masuk (lihat [Koneksi]).
class KoneksiBanner extends StatelessWidget {
  const KoneksiBanner({super.key});

  @override
  Widget build(BuildContext c) => ValueListenableBuilder<bool>(
      valueListenable: Koneksi.offline,
      builder: (c, offline, _) {
        if (!offline) return const SizedBox.shrink();
        return Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
            child: Semantics(
                liveRegion: true,
                label: 'Mode offline, data mungkin belum terbaru',
                child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                        color: const Color(0xFFFFF4D6),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFEBD08A))),
                    child: const Row(children: [
                      Icon(Icons.cloud_off_rounded,
                          size: 15, color: Color(0xFF7A5B00)),
                      SizedBox(width: 8),
                      Expanded(
                          child: Text(
                              'Mode offline — data mungkin belum terbaru',
                              style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF7A5B00)))),
                    ]))));
      });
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
                                child: const Tooltip(
                                    message: 'Kembali',
                                    child: SizedBox(
                                        width: 40,
                                        height: 40,
                                        child: Icon(Icons.arrow_back_rounded,
                                            size: 20)))))),
                  if (action != null)
                    Align(alignment: Alignment.centerRight, child: action),
                ]))),
        const KoneksiBanner(),
        Expanded(
            child: ValueListenableBuilder<int>(
                valueListenable: Segarkan.versi,
                builder: (cc, v, _) => RefreshIndicator(
                    color: kPrimary,
                    backgroundColor: kSurface,
                    onRefresh: () async {
                      Segarkan.mulai();
                      await Future<void>.delayed(
                          const Duration(milliseconds: 650));
                    },
                    child: ListView(
                        key: PageStorageKey<String>('app-page-$v'),
                        physics: const AlwaysScrollableScrollPhysics(),
                        // FAB menutupi ~72 px terakhir; tanpa ruang ini tombol
                        // pada kartu terakhir tidak bisa ditekan.
                        padding: EdgeInsets.fromLTRB(
                            20, 8, 20, fab == null ? 24 : 96),
                        // Anak halaman dibuat sekali lalu DIPERTAHANKAN.
                        //
                        // Tanpa ini, ListView membuang elemen yang jauh dari
                        // layar lalu membangunnya lagi saat digulir balik — dan
                        // StreamBuilder yang dibangun ulang berlangganan ke
                        // stream yang sama, padahal stream Firestore sekali
                        // pakai: "Stream has already been listened to" → isi
                        // halaman jadi kotak galat abu-abu (bug kalender).
                        children: [
                          for (final w in children) Pertahankan(child: w),
                        ])))),
        if (bottom != null)
          Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16), child: bottom),
      ])));
}

/// Menjaga satu anak daftar tetap hidup walau digulir jauh dari layar.
///
/// Kenapa perlu: `ListView` membuang elemen yang jauh dari layar lalu
/// membangunnya lagi saat digulir balik. `StreamBuilder` yang dibangun ulang
/// akan berlangganan ke stream yang sama, padahal stream Firestore sekali
/// pakai — muncul "Stream has already been listened to" dan seluruh isi
/// halaman berubah jadi kotak galat abu-abu (bug kalender setelah gulir).
///
/// Notifikasi keep-alive dipakai (bukan `KeepAlive` langsung) karena sliver
/// membungkus anak dengan RepaintBoundary: menaruh `KeepAlive` di situ
/// melempar error tipe saat layout.
class Pertahankan extends StatefulWidget {
  const Pertahankan({super.key, required this.child});
  final Widget child;

  @override
  State<Pertahankan> createState() => _PertahankanState();
}

class _PertahankanState extends State<Pertahankan> {
  /// Pegangan notifikasi: selama ia hidup, sliver menahan elemen ini.
  final ChangeNotifier _tanda = ChangeNotifier();

  @override
  void initState() {
    super.initState();
    KeepAliveNotification(_tanda).dispatch(context);
  }

  @override
  void dispose() {
    _tanda.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => widget.child;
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
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(steps[i].$1,
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: steps[i].$3 ? kInk : kMuted)),
                  Text(steps[i].$2,
                      style: const TextStyle(color: kMuted, fontSize: 12)),
                ])),
          ])
      ]);
}

/// QR dummy untuk mockup (ganti dengan package qr_flutter di produksi).
class QrBox extends StatelessWidget {
  final int seed;
  const QrBox(this.seed, {super.key});
  @override
  Widget build(BuildContext c) =>
      CustomPaint(size: const Size(200, 200), painter: _QrPainter(seed));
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
        (r < 7 && col < 7) ||
        (r < 7 && col >= n - 7) ||
        (r >= n - 7 && col < 7);
    for (var r = 0; r < n; r++) {
      for (var col = 0; col < n; col++) {
        if (!finder(r, col) && rnd.nextBool()) {
          canvas.drawRect(
              Rect.fromLTWH(col * cell, r * cell, cell, cell), dark);
        }
      }
    }
    for (final o in [
      const Offset(0, 0),
      Offset((n - 7) * cell, 0),
      Offset(0, (n - 7) * cell)
    ]) {
      canvas.drawRect(Rect.fromLTWH(o.dx, o.dy, 7 * cell, 7 * cell), dark);
      canvas.drawRect(
          Rect.fromLTWH(o.dx + cell, o.dy + cell, 5 * cell, 5 * cell), white);
      canvas.drawRect(
          Rect.fromLTWH(o.dx + 2 * cell, o.dy + 2 * cell, 3 * cell, 3 * cell),
          dark);
    }
  }

  @override
  bool shouldRepaint(_) => false;
}

/// Baris kartu: emoji + judul + subjudul + trailing (dipakai banyak layar).
Widget infoRow(String e, Color bg, String title, String sub,
        {Widget? trailing, VoidCallback? onTap}) =>
    Card2(
        onTap: onTap,
        child: Row(children: [
          Emoji(e, bg: bg),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(title,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 2),
                Text(sub, style: const TextStyle(color: kMuted, fontSize: 12)),
              ])),
          if (trailing != null) trailing,
        ]));

class MiniBars extends StatelessWidget {
  final String title;
  final List<double> v;
  final List<String> l;

  /// Tampilkan angka di atas tiap batang (dipakai grafik rata-rata nilai,
  /// karena beda 79 vs 88 px-nya cuma beberapa piksel).
  final bool showValue;
  const MiniBars(this.title, this.v, this.l,
      {super.key, this.showValue = false});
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
                    child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                      if (showValue)
                        Text('${(v[i] * 100).round()}',
                            style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: kPrimary)),
                      Container(
                          height: v[i] <= 0 ? 6 : 85 * v[i],
                          margin: const EdgeInsets.symmetric(horizontal: 5),
                          decoration: BoxDecoration(
                              color: v[i] <= 0
                                  ? kSoft
                                  : kPrimary.withValues(alpha: .4 + .6 * v[i]),
                              borderRadius: BorderRadius.circular(8))),
                      const SizedBox(height: 4),
                      Text(l[i],
                          style: const TextStyle(fontSize: 10, color: kMuted)),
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
              style:
                  const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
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
  Widget build(BuildContext c) {
    // Token emoji dari pemanggil lama dipetakan ke ikon garis supaya seluruh
    // empty state konsisten (tidak ada glyph emoji di UI).
    final ic = iconForEmoji(emoji);
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 16),
        child: Column(children: [
          // Ikon mengapung pelan supaya layar kosong tidak terasa "mati".
          FloatBox(
            child: Container(
                width: 66,
                height: 66,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: kSoft, borderRadius: BorderRadius.circular(22)),
                child: ic != null
                    ? Icon(ic, size: 28, color: kPrimary)
                    : Text(emoji, style: const TextStyle(fontSize: 30))),
          ),
          const SizedBox(height: 12),
          FadeSlideIn(
            index: 1,
            child: Text(title,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          ),
          if (sub != null) ...[
            const SizedBox(height: 4),
            FadeSlideIn(
              index: 2,
              child: Text(sub!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: kMuted, fontSize: 12)),
            ),
          ],
        ]));
  }
}

/// Skeleton yang tidak dibiarkan berputar selamanya.
///
/// Stream Firestore yang tidak bisa dihubungi tidak melempar error — ia
/// diam saja, sehingga `Snapshot.hasError` tidak pernah terisi dan pengguna
/// melihat tulang-tulang kartu selamanya. [TundaGalat] membungkus tampilan
/// loading: kalau setelah [batas] data belum juga datang, yang tampil adalah
/// pesan gagal + tombol coba lagi (yang membangun ulang aplikasi sehingga
/// langganan Firestore disegarkan).
class TundaGalat extends StatefulWidget {
  final Widget child;
  final String pesan;
  final Duration batas;
  const TundaGalat({
    super.key,
    required this.child,
    this.pesan = 'Data gagal dimuat',
    this.batas = const Duration(seconds: 8),
  });

  @override
  State<TundaGalat> createState() => _TundaGalatState();
}

class _TundaGalatState extends State<TundaGalat> {
  bool _telat = false;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer(widget.batas, () {
      if (mounted) setState(() => _telat = true);
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) =>
      _telat ? GalatMuatan(pesan: widget.pesan) : widget.child;
}

/// Tampilan seragam saat data gagal dimuat.
///
/// Dulu stream yang gagal (izin ditolak, jaringan putus) membiarkan skeleton
/// berputar selamanya — pengguna tidak tahu aplikasinya gagal, bukan lambat.
class GalatMuatan extends StatelessWidget {
  final String pesan;

  /// Saran tindakan; kalau kosong memakai saran umum.
  final String? saran;
  final VoidCallback? onRetry;

  /// `false` untuk galat yang tidak akan berubah walau diulang (akses ditolak).
  final bool bisaDiulang;

  const GalatMuatan({
    super.key,
    required this.pesan,
    this.saran,
    this.onRetry,
    this.bisaDiulang = true,
  });

  /// Panel galat yang menyimpulkan sendiri judul, saran, dan bisa/tidaknya
  /// diulang dari objek galatnya.
  factory GalatMuatan.dari(Object? galat, {VoidCallback? onRetry}) =>
      GalatMuatan(
        pesan: judulGalat(galat),
        saran: saranGalat(galat),
        onRetry: onRetry,
        bisaDiulang: !galatPermanen(galat),
      );

  @override
  Widget build(BuildContext c) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 16),
        child: Column(children: [
          Container(
              width: 62,
              height: 62,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  // Penolakan akses bukan gangguan jaringan: ikonnya gembok,
                  // warnanya netral, bukan merah "error".
                  color: bisaDiulang ? kRedBg : kSoft,
                  borderRadius: BorderRadius.circular(20)),
              child: Icon(
                  bisaDiulang
                      ? Icons.cloud_off_rounded
                      : Icons.lock_outline_rounded,
                  size: 26,
                  color: bisaDiulang ? kRed : kPrimary)),
          const SizedBox(height: 12),
          Text(pesan,
              textAlign: TextAlign.center,
              style:
                  const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
          const SizedBox(height: 4),
          Text(saran ?? 'Silakan coba lagi sebentar lagi.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: kMuted, fontSize: 12)),
          const SizedBox(height: 10),
          if (bisaDiulang)
            SizedBox(
              height: 40,
              child: Semantics(
                button: true,
                label: 'Coba lagi memuat data',
                child: OutlinedButton.icon(
                  onPressed: onRetry ?? Segarkan.mulai,
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('Coba lagi',
                      style: TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 12.5)),
                  style: OutlinedButton.styleFrom(
                      shape: const StadiumBorder(),
                      side: const BorderSide(color: kLine)),
                ),
              ),
            ),
        ]),
      );
}

/// Loader generik: skeleton yang mengikuti bentuk kartu, bukan spinner.
/// Spinner bikin layar terasa "menunggu"; skeleton bikin terasa "hampir siap".
class LoadingBox extends StatelessWidget {
  const LoadingBox({super.key});
  @override
  Widget build(BuildContext c) => const Padding(
        padding: EdgeInsets.only(top: 8),
        child: Shimmer(
          child: Column(children: [
            SkeletonList(count: 3, hasLeading: true),
            SizedBox(height: 10),
            SkeletonBox(height: 84, radius: 18),
          ]),
        ),
      );
}

/// Baris info ringkas: label di kiri, nilai di kanan.
Widget kv(String k, String v) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
            width: 120,
            child:
                Text(k, style: const TextStyle(color: kMuted, fontSize: 12))),
        Expanded(
            child: Text(v,
                style: const TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w600))),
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
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style:
                  const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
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

// =====================================================================
// KOMPONEN DESIGN SYSTEM (palet navy — mengikuti desain Stitch)
// =====================================================================

/// Foto jaringan dengan latar placeholder & fallback ikon.
/// Dipakai kartu produk, thumbnail mading, foto pengaduan, dan foto barang.
class FotoBox extends StatelessWidget {
  final String? url;
  final double? width, height;
  final double radius;
  final BoxFit fit;
  final IconData fallback;
  const FotoBox(this.url,
      {super.key,
      this.width,
      this.height,
      this.radius = kRCard,
      this.fit = BoxFit.cover,
      this.fallback = Icons.image_outlined});

  @override
  Widget build(BuildContext c) {
    Widget ph() => Container(
          width: width,
          height: height,
          alignment: Alignment.center,
          color: kField,
          child: Icon(fallback, color: kMuted, size: 20),
        );
    final u = (url ?? '').trim();
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: u.isEmpty
          ? ph()
          : Image.network(
              u,
              width: width,
              height: height,
              fit: fit,
              errorBuilder: (_, __, ___) => ph(),
              loadingBuilder: (c2, child, p) => p == null ? child : ph(),
              // Foto "menetas": fade + sedikit zoom setelah frame pertama siap.
              // Selama belum ada frame, placeholder dari loadingBuilder yang
              // tampil (jangan dibungkus Opacity 0, nanti placeholder ikut hilang).
              frameBuilder: (c2, child, frame, wasSync) {
                if (frame == null || wasSync) return child;
                return TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: Anim.lambat,
                  curve: Curves.easeOutCubic,
                  child: child,
                  builder: (c3, t, ch) => Opacity(
                    opacity: t,
                    child: Transform.scale(scale: .94 + .06 * t, child: ch),
                  ),
                );
              },
            ),
    );
  }
}

/// Cincin progres (persentase kehadiran dsb.) untuk kartu hero navy.
class ProgressRing extends StatefulWidget {
  final double value; // 0..1
  final double size;
  final String label, sub;
  final Color color, track, textColor;
  const ProgressRing({
    super.key,
    required this.value,
    required this.label,
    required this.sub,
    this.size = 72,
    this.color = Colors.white,
    this.track = const Color(0x33FFFFFF),
    this.textColor = Colors.white,
  });

  @override
  State<ProgressRing> createState() => _ProgressRingState();
}

class _ProgressRingState extends State<ProgressRing>
    with SingleTickerProviderStateMixin {
  /// Busur digambar dari 0 ke target sekali saat tampil / saat target berubah.
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 560))
    ..forward();

  late final Animation<double> _busur =
      CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);

  @override
  void didUpdateWidget(ProgressRing old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    final size = widget.size;
    final angka = _angkaDariLabel(widget.label);
    final gayaLabel = TextStyle(
        color: widget.textColor,
        fontSize: size * .24,
        fontWeight: FontWeight.w800,
        height: 1);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(alignment: Alignment.center, children: [
        AnimatedBuilder(
          animation: _busur,
          builder: (c2, _) => CustomPaint(
              size: Size.square(size),
              painter: _RingPainter(
                  (widget.value.clamp(0.0, 1.0) * _busur.value),
                  widget.color,
                  widget.track)),
        ),
        Column(mainAxisSize: MainAxisSize.min, children: [
          // "87%" dihitung naik; label non-angka (mis. "-") tampil apa adanya.
          angka == null
              ? Text(widget.label, style: gayaLabel)
              : AnimatedCount(angka.$1,
                  decimals: angka.$3,
                  suffix: angka.$2,
                  style: gayaLabel,
                  duration: Anim.sedang),
          const SizedBox(height: 1),
          Text(widget.sub,
              style: TextStyle(
                  color: widget.textColor.withValues(alpha: .7),
                  fontSize: size * .115)),
        ]),
      ]),
    );
  }
}

/// Pisahkan angka di awal label supaya bisa dianimasikan: "87%" → (87, "%", 0).
/// Kembalikan `null` kalau label bukan angka polos (mis. "—", "Rp 1.250.000",
/// atau "1.250" yang titiknya pemisah ribuan, bukan desimal).
(double, String, int)? _angkaDariLabel(String s) {
  final m = RegExp(r'^\s*(\d{1,9})(?:[.,](\d))?\s*(.*)$').firstMatch(s);
  if (m == null) return null;
  final v = double.tryParse(
      m.group(2) == null ? m.group(1)! : '${m.group(1)}.${m.group(2)}');
  if (v == null) return null;
  return (v, m.group(3) ?? '', m.group(2) == null ? 0 : 1);
}

class _RingPainter extends CustomPainter {
  final double v;
  final Color color, track;
  _RingPainter(this.v, this.color, this.track);

  @override
  void paint(Canvas canvas, Size s) {
    const stroke = 6.0;
    final rect = Rect.fromLTWH(
        stroke / 2, stroke / 2, s.width - stroke, s.height - stroke);
    final bg = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawArc(rect, 0, 6.2832, false, bg);
    final fg = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, -1.5708, 6.2832 * v, false, fg);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.v != v || old.color != color;
}

/// Kotak tanggal (angka + bulan) untuk kartu agenda.
class DateBadge extends StatelessWidget {
  final DateTime date;
  final Color bg, fg;
  const DateBadge(this.date, {super.key, this.bg = kSoft, this.fg = kPrimary});

  static const _bulan = [
    'JAN',
    'FEB',
    'MAR',
    'APR',
    'MEI',
    'JUN',
    'JUL',
    'AGU',
    'SEP',
    'OKT',
    'NOV',
    'DES'
  ];

  @override
  Widget build(BuildContext c) => Container(
        width: 46,
        height: 52,
        alignment: Alignment.center,
        decoration:
            BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('${date.day}',
              style: TextStyle(
                  color: fg,
                  fontSize: 17,
                  height: 1.05,
                  fontWeight: FontWeight.w800)),
          Text(_bulan[date.month - 1],
              style: TextStyle(
                  color: fg,
                  fontSize: 9,
                  letterSpacing: .6,
                  fontWeight: FontWeight.w700)),
        ]),
      );
}

/// Kartu aksi berikon Material (pengganti kartu beremoji).
Widget tileCard({
  required IconData icon,
  required String title,
  String? sub,
  VoidCallback? onTap,
  Color bg = kSoft,
  Color fg = kPrimary,
  Widget? trailing,
}) =>
    Card2(
      onTap: onTap,
      child: Row(children: [
        IconTile(icon, size: 44, bg: bg, fg: fg),
        const SizedBox(width: 12),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style:
                  const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
          if (sub != null) ...[
            const SizedBox(height: 2),
            Text(sub,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: kMuted, fontSize: 11.5, height: 1.35)),
          ],
        ])),
        trailing ??
            const Icon(Icons.chevron_right_rounded, size: 20, color: kMuted),
      ]),
    );

/// Kartu statistik ringkas: ikon kecil, angka besar, label.
Widget statTile({
  required IconData icon,
  required String value,
  required String label,
  Color bg = kSoft,
  Color fg = kPrimary,
}) {
  const gaya =
      TextStyle(fontSize: 19, height: 1.1, fontWeight: FontWeight.w800);
  final angka = _angkaDariLabel(value);
  return Expanded(
      child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: kSurface,
              borderRadius: BorderRadius.circular(kRCard),
              border: Border.all(color: kLine)),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: bg, borderRadius: BorderRadius.circular(8)),
                child: Icon(icon, size: 15, color: fg)),
            const SizedBox(height: 8),
            // Angka berjalan kalau nilainya numerik ("24" → 0..24); teks lain
            // seperti "Rp 120.000" atau "-" tampil apa adanya.
            angka == null
                ? Text(value, style: gaya)
                : AnimatedCount(angka.$1,
                    decimals: angka.$3, suffix: angka.$2, style: gaya),
            const SizedBox(height: 2),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: kMuted, fontSize: 10.5)),
          ])));
}

/// Header bagian dengan tautan "Lihat semua".
class SectionHead extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  const SectionHead(this.title, {super.key, this.action, this.onAction});

  @override
  Widget build(BuildContext c) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 8),
        child:
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(title,
              style:
                  const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
          if (action != null)
            GestureDetector(
                onTap: onAction,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(action!,
                      style: const TextStyle(
                          color: kAccent,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700)),
                  const Icon(Icons.chevron_right_rounded,
                      size: 16, color: kAccent),
                ])),
        ]),
      );
}
