import 'dart:async';

import 'package:flutter/material.dart';

import 'package:sekolahku/core/galat.dart';
import 'package:sekolahku/core/assets.dart';
import 'package:sekolahku/core/theme.dart';
import 'package:sekolahku/core/validasi.dart';
import 'package:sekolahku/models/koperasi.dart';
import 'package:sekolahku/models/session.dart';
import 'package:sekolahku/services/firebase_service.dart';
import 'package:sekolahku/widgets/photo_picker.dart';
import 'package:sekolahku/widgets/confirm.dart';
import 'package:sekolahku/widgets/skeleton.dart';
import 'package:sekolahku/widgets/widgets.dart';
import 'package:sekolahku/models/role.dart';

/// Koperasi (PRD F7 & F8).
///
/// Pembeli: siswa, guru, wali kelas. Pengelola: role koperasi (dan admin).
/// Tampilan mengikuti bahasa desain Stitch SekolahKu: latar kBg, kartu kSurface
/// bergaris kLine, aksen navy kPrimary, ikon garis Material (bukan emoji mentah).
class KoperasiScreen extends StatefulWidget {
  final int initialTab;

  /// Opsional: sumber produk pengganti (dipakai widget test / pratinjau).
  /// Bila null, layar memakai [FirebaseService.productsStream].
  final Stream<List<Product>>? produkStream;
  const KoperasiScreen({super.key, this.initialTab = 0, this.produkStream});
  @override
  State<KoperasiScreen> createState() => _KoperasiScreenState();
}

class _KoperasiScreenState extends State<KoperasiScreen> {
  late int tab = widget.initialTab;
  String _kategori = 'Semua';
  final Map<String, int> cart = {};

  /// Satu langganan produk untuk seluruh umur layar.
  ///
  /// Dulu `productsStream()` dipanggil langsung di dalam `build`, jadi setiap
  /// tap '+' membuat instance stream baru → StreamBuilder berlangganan ulang
  /// dan menjalankan `get()` lagi ke Firestore. Sekarang stream dibuat sekali.
  late final Stream<List<Product>> _products =
      widget.produkStream ?? FirebaseService.i.productsStream();

  /// Salinan produk terakhir dari stream — dipakai untuk menghitung total
  /// keranjang di popup (tanpa perlu menunggu rebuild berikutnya).
  List<Product> _produkCache = const [];

  /// Satu-satunya popup "ditambahkan ke keranjang". Selalu diganti, tidak
  /// pernah menumpuk antrean.
  OverlayEntry? _cartToast;

  /// Kunci bar keranjang sticky, dipakai untuk mengukur posisinya supaya
  /// popup melayang tepat di atasnya.
  final GlobalKey _cartBarKey = GlobalKey();

  /// Opsi ikon kategori produk di form.
  /// Nilainya tetap emoji supaya cocok dengan `iconForEmoji(...)` & data lama,
  /// tapi di UI ditampilkan sebagai ikon Material — tak ada emoji mentah.
  static const List<String> _ikonProduk = [
    '🍱',
    '🍚',
    '🥪',
    '🧃',
    '💧',
    '📓',
    '✏️',
    '🍙',
  ];

  bool get _isStaff => Session.isKoperasi || Session.isAdmin;

  @override
  void dispose() {
    // Popup hidup di overlay global — wajib dilepas saat layar ditinggalkan,
    // kalau tidak ia "hantu" di atas tab lain.
    _removeCartToast();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    final tabs = _isStaff
        ? ['Belanja', 'Pesanan', 'Kelola', 'Rekap']
        : ['Belanja', 'Pesanan'];
    if (tab >= tabs.length) tab = 0;
    // Produk dibaca sekali di level layar: grid Belanja dan bar keranjang
    // memakai data yang sama, jadi tak ada dua langganan Firestore.
    return StreamBuilder<List<Product>>(
      stream: _products,
      builder: (c, snap) {
        if (snap.hasError) {
          return GalatMuatan.dari(snap.error);
        }
        final produk =
            (snap.data ?? const <Product>[]).where((p) => p.active).toList();
        _produkCache = produk;
        return AppPage(
          'Koperasi',
          [
            Chips(tabs, tab, (i) {
              _removeCartToast();
              setState(() => tab = i);
            }),
            const SizedBox(height: 4),
            if (tab == 0) _belanja(c, produk: produk, siap: snap.hasData),
            if (tab == 1) _pesanan(c),
            if (tab == 2 && _isStaff) _kelola(c),
            if (tab == 3 && _isStaff) _rekap(c),
          ],
          // Bar keranjang sticky: DI LUAR ListView (slot `bottom` AppPage),
          // supaya menambah item tidak mengubah tinggi isi yang sedang
          // di-scroll — inilah yang dulu membuat layar melompat.
          bottom: (tab == 0 && cart.isNotEmpty) ? _cartBar(c) : null,
          fab: (tab == 2 && _isStaff)
              ? fabAdd(() => _editProduk(c, null))
              : null,
        );
      },
    );
  }

  // ---------------- Belanja ----------------
  Widget _belanja(BuildContext c,
      {required List<Product> produk, required bool siap}) {
    // Selagi produk pertama belum datang: kerangka grid 2 kolom + shimmer.
    if (!siap) {
      return const Shimmer(child: SkeletonProductGrid());
    }
    if (produk.isEmpty) {
      return const EmptyState('🛍️', 'Belum ada produk',
          sub: 'Koperasi belum menambahkan produk.');
    }
    final cats = <String>{'Semua', ...produk.map((p) => p.cat)};
    final shown = _kategori == 'Semua'
        ? produk
        : produk.where((p) => p.cat == _kategori).toList();
    final width = (MediaQuery.sizeOf(c).width - 50) / 2;
    return Column(children: [
      Chips(cats.toList(), cats.toList().indexOf(_kategori),
          (i) => setState(() => _kategori = cats.toList()[i])),
      const SizedBox(height: 4),
      // Grid rapi 2 kolom; tiap sel pakai FotoBox (foto produk atau
      // placeholder ikon) supaya seragam dengan kartu lain.
      Wrap(spacing: 10, runSpacing: 10, children: [
        for (final p in shown)
          SizedBox(width: width, child: _productCard(c, p)),
      ]),
    ]);
  }

  /// Bar keranjang ringkas yang menempel di bawah layar (di atas bottom nav),
  /// bukan ikut tergulung bersama daftar produk.
  Widget _cartBar(BuildContext c) {
    final total = _total();
    final item = cart.values.fold(0, (a, b) => a + b);
    // Tanpa kartu latar: dulu panel biru muda selebar layar menutupi produk
    // di kiri-kanan tombol. Sekarang hanya teks + tombol yang terlihat.
    return Column(
      key: _cartBarKey,
      children: [
        InkWell(
          onTap: () => _keranjangSheet(c),
          borderRadius: BorderRadius.circular(12),
          child: Row(children: [
            const IconTile(Icons.shopping_cart_outlined, size: 38),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Keranjang',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    Text('$item item · ${rp(total)}',
                        style: const TextStyle(color: kMuted, fontSize: 11.5)),
                  ]),
            ),
            // Petunjuk bahwa daftar bisa dibuka untuk mengubah jumlah.
            const Row(mainAxisSize: MainAxisSize.min, children: [
              Text('Ubah',
                  style: TextStyle(
                      color: kPrimary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700)),
              Icon(Icons.chevron_right_rounded, size: 16, color: kPrimary),
            ]),
          ]),
        ),
        const SizedBox(height: 6),
        Btn('Checkout · ${rp(total)}', () => _checkout(c)),
      ],
    );
  }

  /// Total harga keranjang dari cache produk terakhir. Item yang produknya
  /// hilang/nonaktif dilewati (dulu `firstWhere` bisa melempar StateError).
  int _total() {
    var sum = 0;
    for (final e in cart.entries) {
      final p = _cariProduk(e.key);
      if (p != null) sum += p.price * e.value;
    }
    return sum;
  }

  Product? _cariProduk(String id) {
    for (final p in _produkCache) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Tambah satu item + popup melayang. Tidak menyentuh scroll sama sekali:
  /// posisi item yang berubah hanya di dalam sel grid, dan bar keranjang ada
  /// di luar area gulir.
  void _tambahKeKeranjang(Product p) {
    final qty = cart[p.id] ?? 0;
    if (p.habis || qty >= p.stock) return;
    setState(() => cart[p.id] = qty + 1);
    _showCartToast();
  }

  /// Pasang (atau ganti) popup kecil di atas bar keranjang.
  ///
  /// Popup hidup di overlay, jadi tidak ikut layout halaman: menambah item
  /// tidak menggeser apa pun. Entry lama langsung dibuang supaya tap beruntun
  /// hanya menyisakan satu popup (tanpa antrean).
  void _showCartToast() {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    // Buang popup lama SEKARANG (bukan ditunda): tap cepat beruntun hanya
    // menyisakan satu popup, tanpa antrean.
    _removeCartToast();
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _CartToast(
        items: cart.values.fold(0, (a, b) => a + b),
        total: _total(),
        barKey: _cartBarKey,
        onDismissed: () {
          if (!identical(_cartToast, entry)) return;
          _cartToast = null;
          if (entry.mounted) entry.remove();
        },
      ),
    );
    _cartToast = entry;
    overlay.insert(entry);
  }

  void _removeCartToast() {
    final e = _cartToast;
    _cartToast = null;
    if (e == null) return;
    // `mounted` belum true untuk entry yang di-insert di frame yang sama,
    // jadi jangan dipakai sebagai penjaga — remove() sendiri idempoten di sini
    // karena `_cartToast` selalu di-null-kan lebih dulu.
    e.remove();
  }

  /// Thumbnail produk: foto asli kalau ada, kalau imageUrl kosong placeholder
  /// `fastfood_outlined` (PRD F8). Selalu lewat `FotoBox` supaya seragam.
  Widget _thumb(Product p, {double size = 46}) => SizedBox(
        width: size,
        height: size,
        child: FotoBox(p.imageUrl,
            width: size,
            height: size,
            radius: 12,
            fallback: Icons.fastfood_outlined),
      );

  Widget _productCard(BuildContext c, Product p) {
    final qty = cart[p.id] ?? 0;
    return Container(
      decoration: BoxDecoration(
          color: kSurface,
          borderRadius: BorderRadius.circular(kRCard),
          border: Border.all(color: kLine)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Stack(children: [
          GestureDetector(
            onTap: () => _detailProduk(p),
            child: FotoBox(p.imageUrl,
                width: double.infinity,
                height: 104,
                radius: kRCard,
                fallback: Icons.fastfood_outlined),
          ),
          // Label kategori kecil menempel di sudut foto.
          Positioned(
            top: 6,
            left: 6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                  color: kSurface.withValues(alpha: .92),
                  borderRadius: BorderRadius.circular(kRPill),
                  border: Border.all(color: kLine)),
              child: Text(p.cat,
                  style: const TextStyle(
                      color: kMuted,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700)),
            ),
          ),
          if (qty > 0)
            Positioned(
              top: 6,
              right: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                    color: kPrimary,
                    borderRadius: BorderRadius.circular(kRPill)),
                child: Text('$qty×',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w800)),
              ),
            ),
        ]),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            const SizedBox(height: 2),
            Text('Stok ${p.stock}',
                style: const TextStyle(color: kMuted, fontSize: 10.5)),
            const SizedBox(height: 6),
            // Tinggi baris aksi dikunci 28 px: tombol '+' (28), pil "Habis",
            // dan baris −/qty/+ (22) jadi tidak mengubah tinggi kartu. Dulu
            // tinggi kartu ikut berubah tiap tap, grid ikut reflow, dan
            // posisi scroll tampak melompat.
            SizedBox(
              height: 28,
              child: Row(children: [
                Expanded(
                    child: Text(rp(p.price),
                        style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                            color: kPrimary))),
                if (p.habis)
                  const Pill('Habis', bg: kRedBg, fg: kRed)
                else if (qty == 0)
                  Semantics(
                    button: true,
                    label: 'Tambah ${p.name} ke keranjang',
                    child: GestureDetector(
                      onTap: () => _tambahKeKeranjang(p),
                      child: Container(
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                            color: kPrimary,
                            borderRadius: BorderRadius.circular(9)),
                        child: const Icon(Icons.add_rounded,
                            size: 17, color: Colors.white)),
                    ),
                  )
                else
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    GestureDetector(
                      onTap: () => setState(() {
                        if (qty - 1 == 0) {
                          cart.remove(p.id);
                        } else {
                          cart[p.id] = qty - 1;
                        }
                      }),
                      child: const Icon(Icons.remove_circle_outline,
                          size: 22, color: kMuted),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text('$qty',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                    GestureDetector(
                      onTap:
                          qty >= p.stock ? null : () => _tambahKeKeranjang(p),
                      child: Icon(Icons.add_circle,
                          size: 22, color: qty >= p.stock ? kLine : kPrimary),
                    ),
                  ]),
              ]),
            ),
          ]),
        ),
      ]),
    );
  }

  /// Satu baris pesanan dengan tombol −/+. Dipakai di sheet keranjang dan di
  /// layar konfirmasi, supaya jumlah bisa diubah tanpa kembali ke grid.
  Widget _barisPesanan(String produkId, void Function(VoidCallback) setSheet) {
    final p = _cariProduk(produkId);
    final qty = cart[produkId] ?? 0;
    final harga = p == null ? 0 : p.price * qty;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(children: [
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p?.name ?? 'Produk',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 12.5, fontWeight: FontWeight.w600)),
            Text(rp(harga),
                style: const TextStyle(color: kMuted, fontSize: 11)),
          ]),
        ),
        _stepper(produkId, setSheet),
      ]),
    );
  }

  Widget _stepper(String produkId, void Function(VoidCallback) setSheet) {
    final p = _cariProduk(produkId);
    final qty = cart[produkId] ?? 0;
    final maks = p?.stock ?? 99;

    void ubah(int delta) {
      setState(() {
        final q = qty + delta;
        if (q <= 0) {
          cart.remove(produkId);
        } else if (q <= maks) {
          cart[produkId] = q;
        }
      });
      setSheet(() {}); // sheet ikut segar tanpa ditutup
    }

    Widget tombol(IconData ikon, VoidCallback? onTap) => Semantics(
          button: true,
          enabled: onTap != null,
          label: ikon == Icons.add_rounded ? 'Tambah jumlah' : 'Kurangi jumlah',
          child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(99),
          child: Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: onTap == null ? kField : kSoft,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: kLine),
            ),
            child:
                Icon(ikon, size: 16, color: onTap == null ? kLine : kPrimary),
          ),
        ));

    return Row(mainAxisSize: MainAxisSize.min, children: [
      tombol(Icons.remove_rounded, qty > 0 ? () => ubah(-1) : null),
      SizedBox(
        width: 26,
        child: Text('$qty',
            textAlign: TextAlign.center,
            style:
                const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
      ),
      tombol(Icons.add_rounded, qty < maks ? () => ubah(1) : null),
    ]);
  }

  /// Sheet keranjang: ubah jumlah / buang item tanpa menggulir halaman.
  Future<void> _keranjangSheet(BuildContext c) async {
    await showModalBottomSheet(
      context: c,
      isScrollControlled: true,
      backgroundColor: kSurface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheet) => StatefulBuilder(
        builder: (sheet, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
              18, 14, 18, MediaQuery.viewInsetsOf(sheet).bottom + 18),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                    color: kLine, borderRadius: BorderRadius.circular(99))),
            const SizedBox(height: 12),
            Row(children: [
              const Expanded(
                child: Text('Keranjang',
                    style:
                        TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
              ),
              Text('${cart.values.fold(0, (a, b) => a + b)} item',
                  style: const TextStyle(color: kMuted, fontSize: 11.5)),
            ]),
            const SizedBox(height: 6),
            if (cart.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 18),
                child: Text('Keranjang kosong',
                    style: TextStyle(color: kMuted, fontSize: 12.5)),
              )
            else
              for (final id in cart.keys.toList()) _barisPesanan(id, setSheet),
            const Divider(height: 18),
            kv('Total', rp(_total())),
            const SizedBox(height: 10),
            Btn(
                cart.isEmpty ? 'Keranjang kosong' : 'Lanjut checkout',
                cart.isEmpty
                    ? null
                    : () {
                        Navigator.pop(sheet);
                        _checkout(c);
                      }),
          ]),
        ),
      ),
    );
  }

  /// Detail produk di tengah layar dengan latar gelap transparan: gambar,
  /// harga, stok, dan tombol −/+ — tanpa perlu menyentuh grid di belakangnya.
  Future<void> _detailProduk(Product p) async {
    final awal = cart[p.id] ?? 0; // sudah ada di keranjang sebelum dialog?
    var qty = awal;
    await showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: .68),
      builder: (d) => StatefulBuilder(
        builder: (d, setD) {
          void ubah(int delta) => setD(() {
                final q = qty + delta;
                if (q < 0 || q > p.stock) return;
                qty = q;
              });
          return Dialog(
            backgroundColor: Colors.transparent,
            insetPadding:
                const EdgeInsets.symmetric(horizontal: 26, vertical: 40),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 380),
              decoration: BoxDecoration(
                  color: kSurface, borderRadius: BorderRadius.circular(22)),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Stack(children: [
                  ClipRRect(
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(22)),
                    child: FotoBox(p.imageUrl,
                        width: double.infinity,
                        height: 168,
                        radius: 0,
                        fallback: Icons.fastfood_outlined),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: InkWell(
                      onTap: () => Navigator.pop(d),
                      borderRadius: BorderRadius.circular(99),
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                            color: kSurface.withValues(alpha: .92),
                            shape: BoxShape.circle),
                        child: const Icon(Icons.close_rounded,
                            size: 17, color: kPrimary),
                      ),
                    ),
                  ),
                ]),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Pill(p.cat, bg: kSoft, fg: kPrimary),
                          const SizedBox(width: 6),
                          Text('Stok ${p.stock}',
                              style: const TextStyle(
                                  color: kMuted, fontSize: 10.5)),
                        ]),
                        const SizedBox(height: 8),
                        Text(p.name,
                            style: const TextStyle(
                                fontSize: 15.5, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 4),
                        Text(rp(p.price),
                            style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: kPrimary)),
                        const SizedBox(height: 14),
                        Row(children: [
                          const Text('Jumlah',
                              style: TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w700)),
                          const Spacer(),
                          InkWell(
                            onTap: qty > 0 ? () => ubah(-1) : null,
                            borderRadius: BorderRadius.circular(99),
                            child: Container(
                              width: 34,
                              height: 34,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                  color: kField,
                                  borderRadius: BorderRadius.circular(99)),
                              child: Icon(Icons.remove_rounded,
                                  size: 18, color: qty > 0 ? kPrimary : kLine),
                            ),
                          ),
                          SizedBox(
                            width: 40,
                            child: Text('$qty',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    fontSize: 15, fontWeight: FontWeight.w800)),
                          ),
                          InkWell(
                            onTap: qty < p.stock ? () => ubah(1) : null,
                            borderRadius: BorderRadius.circular(99),
                            child: Container(
                              width: 34,
                              height: 34,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                  color: kPrimary,
                                  borderRadius: BorderRadius.circular(99)),
                              child: Icon(Icons.add_rounded,
                                  size: 18,
                                  color: qty < p.stock ? Colors.white : kMuted),
                            ),
                          ),
                        ]),
                        const SizedBox(height: 14),
                        Btn(
                          p.habis
                              ? 'Stok habis'
                              : qty == 0
                                  ? (awal > 0
                                      ? 'Buang dari keranjang'
                                      : 'Tambah ke keranjang')
                                  : 'Simpan · ${rp(p.price * qty)}',
                          p.habis
                              ? null
                              : () {
                                  setState(() {
                                    if (qty == 0) {
                                      cart.remove(p.id);
                                    } else {
                                      cart[p.id] = qty;
                                    }
                                  });
                                  Navigator.pop(d);
                                },
                        ),
                      ]),
                ),
              ]),
            ),
          );
        },
      ),
    );
  }

  Future<void> _checkout(BuildContext c) async {
    String method = 'QRIS';
    String? proof;
    var busy = false;
    // Galat ditulis DI DALAM sheet: snackbar selalu tampil di belakang sheet,
    // jadi "Unggah bukti pembayaran QRIS dulu" dulu tidak pernah terbaca.
    String? galat;
    // Baris dihitung ulang tiap frame: jumlah bisa diubah langsung di sheet
    // ini, jadi daftarnya tidak boleh dibekukan di awal.
    List<OrderLine> lines() {
      final out = <OrderLine>[];
      for (final e in cart.entries) {
        // Lewati item yang produknya sudah hilang/nonaktif.
        final p = _cariProduk(e.key);
        if (p == null) continue;
        out.add(OrderLine(
            productId: p.id, name: p.name, price: p.price, qty: e.value));
      }
      return out;
    }

    await showModalBottomSheet(
      context: c,
      isScrollControlled: true,
      builder: (sheet) => StatefulBuilder(
        builder: (sheet, setSheet) {
          final linesNow = lines();
          final total = linesNow.fold(0, (s, e) => s + e.total);
          return Padding(
            padding: EdgeInsets.fromLTRB(
                20, 20, 20, MediaQuery.viewInsetsOf(sheet).bottom + 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Expanded(
                      child: Text('Konfirmasi pesanan',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700)),
                    ),
                    Text('${linesNow.fold(0, (a, b) => a + b.qty)} item',
                        style: const TextStyle(color: kMuted, fontSize: 11.5)),
                  ]),
                  const SizedBox(height: 4),
                  for (final l in linesNow)
                    _barisPesanan(l.productId, setSheet),
                  const Divider(),
                  kv('Total', rp(total)),
                  const SizedBox(height: 8),
                  const Text('METODE PEMBAYARAN', style: kMicro),
                  const SizedBox(height: 6),
                  Row(children: [
                    for (final m in ['QRIS', 'Tunai'])
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(m),
                          selected: method == m,
                          showCheckmark: false,
                          backgroundColor: kSurface,
                          side: const BorderSide(color: kLine),
                          selectedColor: kPrimary,
                          labelStyle: TextStyle(
                              color: method == m ? Colors.white : kMuted,
                              fontWeight: FontWeight.w600,
                              fontSize: 12),
                          onSelected: (_) => setSheet(() => method = m),
                        ),
                      ),
                  ]),
                  if (method == 'QRIS') ...[
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(kRField),
                      child: Image.network(
                        AppAssets.qrisKoperasi,
                        height: 200,
                        width: double.infinity,
                        fit: BoxFit.contain,
                        errorBuilder: (c, e, s) => Container(
                          height: 200,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: kLine.withValues(alpha: .18),
                            borderRadius: BorderRadius.circular(kRField),
                            border: Border.all(color: kLine),
                          ),
                          child: const Padding(
                            padding: EdgeInsets.all(16),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.qr_code_2_rounded,
                                    size: 40, color: kMuted),
                                SizedBox(height: 8),
                                Text(
                                  'Gambar QRIS gagal dimuat.\n'
                                  'Bayar tunai ke koperasi atau minta '
                                  'poster QRIS terbaru ke petugas.',
                                  textAlign: TextAlign.center,
                                  style:
                                      TextStyle(color: kMuted, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                        'Scan QRIS statis koperasi, lalu unggah bukti pembayaran.',
                        style: TextStyle(color: kMuted, fontSize: 11)),
                    const SizedBox(height: 8),
                    const Text('BUKTI PEMBAYARAN', style: kMicro),
                    const SizedBox(height: 6),
                    // Unggah bukti → lewat PhotoPicker (Supabase bucket 'foto').
                    PhotoPicker(
                      folder: 'bukti-bayar',
                      onChanged: (url) => setSheet(() => proof = url),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Btn(
                      busy ? 'Memproses...' : 'Kirim pesanan',
                      busy || linesNow.isEmpty
                          ? null
                          : () async {
                              if (lines().isEmpty) {
                                setSheet(() => galat = 'Keranjang kosong');
                                return;
                              }
                              if (method == 'QRIS' && proof == null) {
                                setSheet(() => galat =
                                    'Unggah bukti pembayaran QRIS dulu');
                                return;
                              }
                              setSheet(() {
                                busy = true;
                                galat = null;
                              });
                              try {
                                await FirebaseService.i.createOrder(Order(
                                  id: '',
                                  buyerUid: Session.uid ?? '',
                                  buyerName: Session.name,
                                  items: lines(),
                                  total: total,
                                  method: method,
                                  proofUrl: proof,
                                  createdAt: DateTime.now(),
                                ));
                                if (sheet.mounted) {
                                  Navigator.pop(sheet);
                                  setState(() => cart.clear());
                                  toast(c,
                                      'Pesanan dikirim, menunggu verifikasi koperasi');
                                }
                              } catch (e) {
                                setSheet(() => busy = false);
                                if (sheet.mounted) {
                                  setSheet(() => galat = pesanGalat(e));
                                }
                              }
                            }),
                  if (galat != null) ...[
                    const SizedBox(height: 8),
                    Text(galat!,
                        style: const TextStyle(color: kRed, fontSize: 12)),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ---------------- Pesanan ----------------
  Widget _pesanan(BuildContext c) => StreamBuilder<List<Order>>(
        stream: FirebaseService.i
            .ordersStream(buyerUid: _isStaff ? null : Session.uid),
        builder: (c, snap) {
          if (snap.hasError) {
            return GalatMuatan.dari(snap.error);
          }
          if (!snap.hasData) return const TundaGalat(child: LoadingBox());
          final orders = snap.data ?? const <Order>[];
          if (orders.isEmpty) {
            return const EmptyState('🧾', 'Belum ada pesanan');
          }
          return Column(children: [
            for (final o in orders) _orderCard(c, o),
          ]);
        },
      );

  Widget _orderCard(BuildContext c, Order o) => Card2(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const IconTile(Icons.receipt_long_rounded, size: 42),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(o.buyerName,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text('${o.method} · ${fmtRelative(o.createdAt)}',
                        style: const TextStyle(color: kMuted, fontSize: 11)),
                  ]),
            ),
            Pill.status(o.status),
          ]),
          const SizedBox(height: 10),
          // Rincian barang dalam kotak isian lembut.
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: kField, borderRadius: BorderRadius.circular(12)),
            child: Text(o.ringkas,
                style: const TextStyle(fontSize: 12, height: 1.4)),
          ),
          const SizedBox(height: 8),
          kv('Total bayar', rp(o.total)),
          if (o.proofUrl != null) ...[
            const SizedBox(height: 6),
            const Text('BUKTI PEMBAYARAN', style: kMicro),
            const SizedBox(height: 6),
            FotoBox(o.proofUrl,
                width: double.infinity,
                height: 140,
                radius: kRField,
                fallback: Icons.image_outlined),
          ],
          if (_isStaff) ...[
            const SizedBox(height: 8),
            const Text('UBAH STATUS', style: kMicro),
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final st in [
                'Dikonfirmasi',
                'Siap Diambil',
                'Selesai',
                'Ditolak',
              ])
                if (st != o.status)
                  ActionChip(
                    label: Text(st),
                    backgroundColor: kSurface,
                    side: const BorderSide(color: kLine),
                    shape: const StadiumBorder(),
                    labelStyle: const TextStyle(
                        color: kPrimary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600),
                    onPressed: () async {
                      try {
                        await FirebaseService.i
                            .setOrderStatus(o: o, status: st);
                        if (c.mounted) toast(c, 'Status: $st');
                      } catch (e) {
                        if (c.mounted) toast(c, pesanGalat(e));
                      }
                    },
                  ),
            ]),
          ],
        ]),
      );

  // ---------------- Kelola ----------------
  Widget _kelola(BuildContext c) => Column(children: [
        StreamBuilder<List<Order>>(
          stream: FirebaseService.i.ordersStream(),
          builder: (c, snap) {
            if (snap.hasError) {
              return GalatMuatan.dari(snap.error);
            }
            final orders = snap.data ?? const <Order>[];
            final selesai = orders.where((o) => o.status == 'Selesai').toList();
            final revenue = selesai.fold<int>(0, (s, o) => s + o.total);
            return Row(children: [
              statTile(
                  icon: Icons.receipt_long_outlined,
                  value: '${orders.length}',
                  label: 'Total pesanan',
                  bg: kSoft),
              statTile(
                  icon: Icons.check_circle_outline_rounded,
                  value: '${selesai.length}',
                  label: 'Selesai',
                  bg: kGreenBg,
                  fg: kGreen),
              statTile(
                  icon: Icons.payments_outlined,
                  value: rp(revenue),
                  label: 'Pendapatan',
                  bg: kAmberBg,
                  fg: kAmber),
            ]);
          },
        ),
        const SizedBox(height: 4),
        const H('Produk'),
        StreamBuilder<List<Product>>(
          stream: FirebaseService.i.productsStream(all: true),
          builder: (c, snap) {
            if (snap.hasError) {
              return GalatMuatan.dari(snap.error);
            }
            if (!snap.hasData) return const TundaGalat(child: LoadingBox());
            final products = snap.data ?? const <Product>[];
            if (products.isEmpty) {
              return const EmptyState('📦', 'Belum ada produk',
                  sub: 'Tekan tombol + untuk menambah produk.');
            }
            return Column(children: [
              for (final p in products)
                Card2(
                  onTap: () => _editProduk(c, p),
                  child: Row(children: [
                    _thumb(p, size: 46),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5)),
                            const SizedBox(height: 2),
                            Text('${rp(p.price)} · stok ${p.stock} · ${p.cat}',
                                style: const TextStyle(
                                    color: kMuted, fontSize: 11)),
                          ]),
                    ),
                    if (p.habis)
                      const Pill('Habis', bg: kRedBg, fg: kRed)
                    else if (!p.active)
                      const Pill('Nonaktif', bg: kField, fg: kMuted)
                    else
                      const Icon(Icons.chevron_right_rounded,
                          size: 20, color: kMuted),
                  ]),
                ),
            ]);
          },
        ),
      ]);

  // ---------------- Rekap penjualan (PRD F8) ----------------
  String periode = '7 hari';

  Widget _rekap(BuildContext c) => StreamBuilder<List<Order>>(
        stream: FirebaseService.i.ordersStream(),
        builder: (c, snap) {
          if (snap.hasError) {
            return GalatMuatan.dari(snap.error);
          }
          if (!snap.hasData) return const TundaGalat(child: LoadingBox());
          final all = snap.data ?? const <Order>[];
          final days = periode == '30 hari' ? 30 : 7;
          final now = DateTime.now();
          final start = DateTime(now.year, now.month, now.day)
              .subtract(Duration(days: days - 1));
          bool dihitung(Order o) =>
              o.status != 'Ditolak' && o.status != 'Dibatalkan';
          final valid = all
              .where((o) => dihitung(o) && !o.createdAt.isBefore(start))
              .toList();
          final omzet = valid.fold<int>(0, (s, o) => s + o.total);
          final item = valid.fold<int>(0, (s, o) => s + o.totalQty);

          // Grafik omzet 7 hari terakhir.
          final awal7 = DateTime(now.year, now.month, now.day)
              .subtract(const Duration(days: 6));
          final perHari = List<int>.filled(7, 0);
          for (final o in all.where(dihitung)) {
            final d =
                DateTime(o.createdAt.year, o.createdAt.month, o.createdAt.day);
            final i = d.difference(awal7).inDays;
            if (i >= 0 && i < 7) perHari[i] += o.total;
          }
          final maxHari = perHari.fold<int>(1, (a, b) => b > a ? b : a);
          const namaHari = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

          final qty = <String, int>{};
          final nama = <String, String>{};
          final rupiah = <String, int>{};
          for (final o in valid) {
            for (final l in o.items) {
              qty[l.productId] = (qty[l.productId] ?? 0) + l.qty;
              nama[l.productId] = l.name;
              rupiah[l.productId] = (rupiah[l.productId] ?? 0) + l.total;
            }
          }
          final top = qty.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));

          final statusCount = <String, int>{};
          for (final o in all) {
            statusCount[o.status] = (statusCount[o.status] ?? 0) + 1;
          }

          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Chips(
                    const ['7 hari', '30 hari'],
                    ['7 hari', '30 hari'].indexOf(periode),
                    (i) => setState(() => periode = ['7 hari', '30 hari'][i])),
                const SizedBox(height: 4),
                Row(children: [
                  statTile(
                      icon: Icons.trending_up_rounded,
                      value: rp(omzet),
                      label: 'Omzet',
                      bg: kAmberBg,
                      fg: kAmber),
                  statTile(
                      icon: Icons.receipt_long_outlined,
                      value: '${valid.length}',
                      label: 'Pesanan',
                      bg: kSoft),
                ]),
                Row(children: [
                  statTile(
                      icon: Icons.inventory_2_outlined,
                      value: '$item',
                      label: 'Item terjual',
                      bg: kGreenBg,
                      fg: kGreen),
                  statTile(
                      icon: Icons.payments_outlined,
                      value: rp(
                          valid.isEmpty ? 0 : (omzet / valid.length).round()),
                      label: 'Rata-rata / pesanan',
                      bg: kSoft),
                ]),
                const SizedBox(height: 8),
                // Grafik batang omzet, dibungkus kartu agar seragam.
                Card2(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          const IconTile(Icons.bar_chart_rounded, size: 34),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                                'Omzet $periode terakhir · total ${rp(perHari.fold(0, (a, b) => a + b))}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5)),
                          ),
                        ]),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 120,
                          child: Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                for (var i = 0; i < perHari.length; i++)
                                  Expanded(
                                    child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.end,
                                        children: [
                                          Container(
                                            height: perHari[i] <= 0
                                                ? 6
                                                : 90 * (perHari[i] / maxHari),
                                            margin: const EdgeInsets.symmetric(
                                                horizontal: 5),
                                            decoration: BoxDecoration(
                                                color: perHari[i] <= 0
                                                    ? kSoft
                                                    : kPrimary.withValues(
                                                        alpha: .45 +
                                                            .55 *
                                                                (perHari[i] /
                                                                    maxHari)),
                                                borderRadius:
                                                    BorderRadius.circular(8)),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                              namaHari[awal7
                                                      .add(Duration(days: i))
                                                      .weekday -
                                                  1],
                                              style: const TextStyle(
                                                  fontSize: 10, color: kMuted)),
                                        ]),
                                  ),
                              ]),
                        ),
                      ]),
                ),
                const H('Produk terlaris'),
                if (top.isEmpty)
                  const EmptyState('📊', 'Belum ada penjualan',
                      sub: 'Rekap muncul setelah pesanan masuk.')
                else
                  for (var i = 0; i < top.length; i++)
                    Card2(
                      padding: const EdgeInsets.all(12),
                      child: Row(children: [
                        Container(
                          width: 28,
                          height: 28,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                              color: kSoft,
                              borderRadius: BorderRadius.circular(9)),
                          child: Text('${i + 1}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                  color: kPrimary)),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(nama[top[i].key] ?? top[i].key,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600)),
                                Text(
                                    '${top[i].value} terjual · ${rp(rupiah[top[i].key] ?? 0)}',
                                    style: const TextStyle(
                                        color: kMuted, fontSize: 11)),
                              ]),
                        ),
                        Pill('${top[i].value}×'),
                      ]),
                    ),
                const H('Status pesanan'),
                Card2(
                  child: Wrap(spacing: 6, runSpacing: 6, children: [
                    if (statusCount.isEmpty)
                      const Text('Belum ada pesanan',
                          style: TextStyle(color: kMuted, fontSize: 12))
                    else
                      for (final e in statusCount.entries)
                        Pill('${e.key}: ${e.value}'),
                  ]),
                ),
              ]);
        },
      );

  // ---------------- Form produk (tambah / edit) ----------------
  Future<void> _editProduk(BuildContext c, Product? p) async {
    final name = TextEditingController(text: p?.name ?? '');
    final price = TextEditingController(text: p == null ? '' : '${p.price}');
    final stock = TextEditingController(text: p == null ? '' : '${p.stock}');
    final cat = TextEditingController(text: p?.cat ?? 'Makanan');
    // Kolom yang salah saja yang ditandai merah saat "Simpan" ditekan.
    final cNama = Kolom('Nama produk');
    final cHarga = Kolom('Harga');
    String ikon = p?.emoji ?? '🍱';
    String? imageUrl = p?.imageUrl;

    await showModalBottomSheet(
      context: c,
      isScrollControlled: true,
      builder: (sheet) => StatefulBuilder(
        builder: (sheet, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
              20, 20, 20, MediaQuery.viewInsetsOf(sheet).bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p == null ? 'Produk baru' : 'Edit produk',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                Field('Nama produk', controller: name, kolom: cNama),
                Field('Harga',
                    controller: price,
                    keyboardType: TextInputType.number,
                    kolom: cHarga),
                Field('Stok',
                    controller: stock, keyboardType: TextInputType.number),
                Field('Kategori', controller: cat),

                // Alur foto: pilih dari galeri → diunggah ke Supabase
                // (bucket 'foto') → preview muncul → URL ditulis ke imageUrl.
                const Text('FOTO PRODUK (OPSIONAL)', style: kMicro),
                const SizedBox(height: 6),
                PhotoPicker(
                  folder: 'produk',
                  initialUrl: imageUrl,
                  onChanged: (u) => setSheet(() => imageUrl = u),
                ),

                const SizedBox(height: 12),
                const Text('IKON KATEGORI', style: kMicro),
                const SizedBox(height: 6),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final e in _ikonProduk)
                    GestureDetector(
                      onTap: () => setSheet(() => ikon = e),
                      child: Container(
                        width: 44,
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                            color: ikon == e ? kSoft : kField,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: ikon == e ? kPrimary : kLine,
                                width: ikon == e ? 1.6 : 1)),
                        child: Icon(iconForEmoji(e) ?? Icons.fastfood_outlined,
                            size: 20, color: ikon == e ? kPrimary : kMuted),
                      ),
                    ),
                ]),

                const SizedBox(height: 14),
                Btn('Simpan', () async {
                  final harga = int.tryParse(price.text.trim()) ?? 0;
                  final stok = int.tryParse(stock.text.trim()) ?? 0;
                  final salah = periksa({
                    cNama: salahWajib(name.text, 'Nama produk', min: 3),
                    cHarga: harga <= 0
                        ? 'Harga harus angka lebih dari 0'
                        : null,
                  });
                  if (!salah.cocok) {
                    toast(sheet, salah.pesan);
                    return;
                  }
                  await FirebaseService.i.upsertProduct(Product(
                    id: p?.id ?? '',
                    name: name.text.trim(),
                    price: harga,
                    stock: stok,
                    cat: cat.text.trim(),
                    emoji: ikon,
                    imageUrl: imageUrl,
                  ));
                  if (sheet.mounted) Navigator.pop(sheet);
                }),
                if (p != null)
                  Btn('Hapus produk', () async {
                    final ya = await konfirmasiHapus(sheet,
                        judul: 'Hapus produk?',
                        pesan:
                            '${p.name} akan dihapus dari katalog koperasi. Riwayat pesanan lama tidak berubah.');
                    if (!ya) return;
                    await FirebaseService.i.deleteProduct(p.id);
                    if (sheet.mounted) Navigator.pop(sheet);
                  }, outlined: true),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Popup kecil yang melayang di atas bar keranjang: slide-up + fade-in,
/// diam ±2 detik, lalu slide-down + fade-out. Hidup di dalam [OverlayEntry]
/// sehingga tidak ikut layout, tidak menggeser apa pun di belakangnya.
///
/// [IgnorePointer] dipakai supaya popup tidak pernah "mencuri" tap dari
/// tombol '+' di grid yang kebetulan berada di bawahnya.
class _CartToast extends StatefulWidget {
  const _CartToast({
    required this.items,
    required this.total,
    required this.barKey,
    required this.onDismissed,
  });

  final int items;
  final int total;

  /// Kunci bar keranjang sticky — dipakai untuk menaruh popup 12 px di atasnya.
  final GlobalKey barKey;
  final VoidCallback onDismissed;

  @override
  State<_CartToast> createState() => _CartToastState();
}

class _CartToastState extends State<_CartToast>
    with SingleTickerProviderStateMixin {
  static const _dur = Duration(milliseconds: 270);

  late final AnimationController _c =
      AnimationController(vsync: this, duration: _dur);
  late final Animation<double> _fade = CurvedAnimation(
    parent: _c,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );
  late final Animation<Offset> _slide =
      Tween(begin: const Offset(0, .45), end: Offset.zero).animate(_fade);

  Timer? _timer;
  bool _closing = false;

  /// Jarak popup dari tepi bawah layar; diukur setelah layout pertama karena
  /// bar keranjang baru ikut terbangun di frame yang sama.
  double _bottom = 96;

  @override
  void initState() {
    super.initState();
    // Diukur dulu, baru tampil: bar keranjang baru ikut terbangun di frame
    // yang sama, jadi posisi pastinya baru diketahui setelah layout selesai.
    // Dengan begitu popup tidak "melompat" dari posisi perkiraan.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final bar = widget.barKey.currentContext?.findRenderObject();
      if (bar is RenderBox && bar.hasSize && bar.attached) {
        final h = MediaQuery.sizeOf(context).height;
        final top = bar.localToGlobal(Offset.zero).dy;
        setState(() => _bottom = (h - top).clamp(0.0, h) + 22);
      }
      _c.forward();
      _timer = Timer(const Duration(seconds: 2), _tutup);
    });
  }

  Future<void> _tutup() async {
    if (_closing || !mounted) return;
    _closing = true;
    await _c.reverse();
    if (mounted) widget.onDismissed();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => Positioned(
        left: 20,
        right: 20,
        bottom: _bottom,
        child: IgnorePointer(
          child: FadeTransition(
            opacity: _fade,
            child: SlideTransition(
              position: _slide,
              child: Material(
                color: Colors.transparent,
                child: Center(
                  // Pil navy saja: tanpa latar putih, tanpa border — sesuai
                  // permintaan "cuma popup birunya yang kelihatan".
                  child: Container(
                    key: const Key('cart-toast'),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    decoration: BoxDecoration(
                      // Sedikit transparan supaya produk di belakangnya tetap
                      // kelihatan saat popup muncul.
                      color: kPrimary.withValues(alpha: .78),
                      borderRadius: BorderRadius.circular(kRPill),
                      boxShadow: [
                        BoxShadow(
                            color: kPrimary.withValues(alpha: .28),
                            blurRadius: 16,
                            offset: const Offset(0, 6)),
                      ],
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.check_circle_rounded,
                          size: 14, color: Colors.white),
                      const SizedBox(width: 7),
                      Text('${widget.items} item · ${rp(widget.total)}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700)),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}
