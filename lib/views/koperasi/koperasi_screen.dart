import 'package:flutter/material.dart';

import 'package:sekolahku/core/assets.dart';
import 'package:sekolahku/core/theme.dart';
import 'package:sekolahku/models/koperasi.dart';
import 'package:sekolahku/models/session.dart';
import 'package:sekolahku/services/firebase_service.dart';
import 'package:sekolahku/widgets/photo_picker.dart';
import 'package:sekolahku/widgets/widgets.dart';
import 'package:sekolahku/models/role.dart';

/// Koperasi (PRD F7 & F8).
///
/// Pembeli: siswa, guru, wali kelas. Pengelola: role koperasi (dan admin).
class KoperasiScreen extends StatefulWidget {
  final int initialTab;
  const KoperasiScreen({super.key, this.initialTab = 0});
  @override
  State<KoperasiScreen> createState() => _KoperasiScreenState();
}

class _KoperasiScreenState extends State<KoperasiScreen> {
  late int tab = widget.initialTab;
  String _kategori = 'Semua';
  final Map<String, int> cart = {};

  bool get _isStaff => Session.isKoperasi || Session.isAdmin;

  @override
  Widget build(BuildContext c) {
    final tabs = _isStaff
        ? ['Belanja', 'Pesanan', 'Kelola', 'Rekap']
        : ['Belanja', 'Pesanan'];
    if (tab >= tabs.length) tab = 0;
    return AppPage(
      'Koperasi',
      [
        Chips(tabs, tab, (i) => setState(() => tab = i)),
        const SizedBox(height: 4),
        if (tab == 0) _belanja(c),
        if (tab == 1) _pesanan(c),
        if (tab == 2 && _isStaff) _kelola(c),
        if (tab == 3 && _isStaff) _rekap(c),
      ],
      fab: (tab == 2 && _isStaff) ? fabAdd(() => _editProduk(c, null)) : null,
    );
  }

  // ---------------- Belanja ----------------
  Widget _belanja(BuildContext c) => StreamBuilder<List<Product>>(
        stream: FirebaseService.i.productsStream(),
        builder: (c, snap) {
          if (!snap.hasData) return const LoadingBox();
          final products = (snap.data ?? []).where((p) => p.active).toList();
          if (products.isEmpty) {
            return const EmptyState('🛍️', 'Belum ada produk',
                sub: 'Koperasi belum menambahkan produk.');
          }
          final total = _total(products);
          final cats = <String>{'Semua', ...products.map((p) => p.cat)};
          final shown = _kategori == 'Semua'
              ? products
              : products.where((p) => p.cat == _kategori).toList();
          final width = (MediaQuery.sizeOf(c).width - 50) / 2;
          return Column(children: [
            Chips(cats.toList(), cats.toList().indexOf(_kategori),
                (i) => setState(() => _kategori = cats.toList()[i])),
            const SizedBox(height: 4),
            Wrap(spacing: 10, runSpacing: 10, children: [
              for (final p in shown)
                SizedBox(width: width, child: _productCard(c, p)),
            ]),
            if (cart.isNotEmpty)
              Card2(
                color: kSoft,
                child: Column(children: [
                  Row(children: [
                    const Text('Keranjang',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    const Spacer(),
                    Text('${cart.values.fold(0, (a, b) => a + b)} item'),
                  ]),
                  const SizedBox(height: 6),
                  Btn('Checkout · ${rp(total)}', () => _checkout(c, products)),
                ]),
              ),
          ]);
        },
      );

  int _total(List<Product> products) => cart.entries.fold(0, (sum, e) {
        final p = products.firstWhere((x) => x.id == e.key);
        return sum + p.price * e.value;
      });

  /// Thumbnail produk: foto asli kalau ada, kalau tidak ikon kategori (PRD F8).
  Widget _thumb(Product p, {double size = 46}) => SizedBox(
        width: size,
        height: size,
        child: FotoBox(p.imageUrl,
            width: size, height: size, radius: 12, fallback: Icons.fastfood_outlined),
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
          FotoBox(p.imageUrl,
              width: double.infinity,
              height: 104,
              radius: kRCard,
              fallback: Icons.fastfood_outlined),
          if (qty > 0)
            Positioned(
              top: 6,
              right: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                    color: kPrimary, borderRadius: BorderRadius.circular(kRPill)),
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
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontWeight: FontWeight.w700, fontSize: 13)),
            const SizedBox(height: 2),
            Text('Stok ${p.stock}',
                style: const TextStyle(color: kMuted, fontSize: 10.5)),
            const SizedBox(height: 6),
            Row(children: [
              Expanded(
                  child: Text(rp(p.price),
                      style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                          color: kPrimary))),
              if (p.habis)
                const Pill('Habis', bg: kRedBg, fg: kRed)
              else if (qty == 0)
                GestureDetector(
                  onTap: () => setState(() => cart[p.id] = 1),
                  child: Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                          color: kPrimary,
                          borderRadius: BorderRadius.circular(9)),
                      child: const Icon(Icons.add_rounded,
                          size: 17, color: Colors.white)),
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
                    onTap: qty >= p.stock
                        ? null
                        : () => setState(() => cart[p.id] = qty + 1),
                    child: Icon(Icons.add_circle,
                        size: 22, color: qty >= p.stock ? kLine : kPrimary),
                  ),
                ]),
            ]),
          ]),
        ),
      ]),
    );
  }

  Future<void> _checkout(BuildContext c, List<Product> products) async {
    String method = 'QRIS';
    String? proof;
    var busy = false;
    final lines = cart.entries
        .map((e) => OrderLine(
              productId: e.key,
              name: products.firstWhere((p) => p.id == e.key).name,
              price: products.firstWhere((p) => p.id == e.key).price,
              qty: e.value,
            ))
        .toList();
    final total = lines.fold(0, (s, e) => s + e.total);

    await showModalBottomSheet(
      context: c,
      isScrollControlled: true,
      builder: (sheet) => StatefulBuilder(
        builder: (sheet, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
              20, 20, 20, MediaQuery.viewInsetsOf(sheet).bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Konfirmasi pesanan',
                  style:
                      TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              for (final l in lines)
                kv('${l.qty}× ${l.name}', rp(l.total)),
              const Divider(),
              kv('Total', rp(total)),
              const SizedBox(height: 8),
              const Text('Metode pembayaran',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
              Row(children: [
                for (final m in ['QRIS', 'Tunai'])
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(m),
                      selected: method == m,
                      showCheckmark: false,
                      selectedColor: kPrimary,
                      labelStyle: TextStyle(
                          color: method == m ? Colors.white : kInk),
                      onSelected: (_) => setSheet(() => method = m),
                    ),
                  ),
              ]),
              if (method == 'QRIS') ...[
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: Image.network(
                                  AppAssets.qrisKoperasi,
                                  height: 200,
                                  width: double.infinity,
                                  fit: BoxFit.contain,
                                  errorBuilder: (c, e, s) => const QrBox(7),
                                ),
                              ),
                              const Text(
                                  'Scan QRIS statis koperasi, lalu unggah bukti pembayaran.',
                                  style: TextStyle(color: kMuted, fontSize: 11)),
                PhotoPicker(
                  folder: 'bukti-bayar',
                  onChanged: (url) => setSheet(() => proof = url),
                ),
              ],
              const SizedBox(height: 10),
              Btn(busy ? 'Memproses...' : 'Kirim pesanan', busy ? null : () async {
                if (method == 'QRIS' && proof == null) {
                  toast(sheet, 'Unggah bukti pembayaran QRIS dulu');
                  return;
                }
                setSheet(() => busy = true);
                try {
                  await FirebaseService.i.createOrder(Order(
                    id: '',
                    buyerUid: Session.uid ?? '',
                    buyerName: Session.name,
                    items: lines,
                    total: total,
                    method: method,
                    proofUrl: proof,
                    createdAt: DateTime.now(),
                  ));
                  if (sheet.mounted) {
                    Navigator.pop(sheet);
                    setState(() => cart.clear());
                    toast(c, 'Pesanan dikirim, menunggu verifikasi koperasi');
                  }
                } catch (e) {
                  setSheet(() => busy = false);
                  if (sheet.mounted) toast(sheet, 'Gagal: $e');
                }
              }),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------- Pesanan ----------------
  Widget _pesanan(BuildContext c) => StreamBuilder<List<Order>>(
        stream: FirebaseService.i.ordersStream(
            buyerUid: _isStaff ? null : Session.uid),
        builder: (c, snap) {
          if (!snap.hasData) return const LoadingBox();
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
            const Emoji('🧾', size: 42),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(o.buyerName,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text('${o.ringkas} · ${o.method}',
                        style: const TextStyle(color: kMuted, fontSize: 11)),
                  ]),
            ),
            Pill.status(o.status),
          ]),
          const SizedBox(height: 4),
          Row(children: [
            Text(rp(o.total),
                style: const TextStyle(fontWeight: FontWeight.w700)),
            const Spacer(),
            Text(fmtRelative(o.createdAt),
                style: const TextStyle(color: kMuted, fontSize: 11)),
          ]),
          if (o.proofUrl != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(o.proofUrl!,
                    height: 120,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (c, e, s) => const SizedBox.shrink()),
              ),
            ),
          if (_isStaff) ...[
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
                    onPressed: () async {
                      try {
                        await FirebaseService.i
                            .setOrderStatus(o: o, status: st);
                        if (c.mounted) toast(c, 'Status: $st');
                      } catch (e) {
                        if (c.mounted) toast(c, 'Gagal: $e');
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
            final orders = snap.data ?? const <Order>[];
            final selesai =
                orders.where((o) => o.status == 'Selesai').toList();
            final revenue =
                selesai.fold<int>(0, (s, o) => s + o.total);
            return Row(children: [
              statBox('${orders.length}', 'Total pesanan', kSoft),
              statBox('${selesai.length}', 'Selesai', kGreenBg),
              statBox(rp(revenue), 'Pendapatan', kYellowBg),
            ]);
          },
        ),
        const SizedBox(height: 8),
        const H('Produk'),
        StreamBuilder<List<Product>>(
          stream: FirebaseService.i.productsStream(all: true),
          builder: (c, snap) {
            if (!snap.hasData) return const LoadingBox();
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
                    _thumb(p, size: 42),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                            Text('${rp(p.price)} · stok ${p.stock}',
                                style: const TextStyle(
                                    color: kMuted, fontSize: 11)),
                          ]),
                    ),
                    if (p.habis)
                      const Pill('Habis', bg: kRedBg, fg: kRed)
                    else
                      const Icon(Icons.chevron_right, color: kMuted),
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
          if (!snap.hasData) return const LoadingBox();
          final all = snap.data ?? const <Order>[];
          final days = periode == '30 hari' ? 30 : 7;
          final now = DateTime.now();
          final start = DateTime(now.year, now.month, now.day)
              .subtract(Duration(days: days - 1));
          bool dihitung(Order o) =>
              o.status != 'Ditolak' && o.status != 'Dibatalkan';
          final valid =
              all.where((o) => dihitung(o) && !o.createdAt.isBefore(start)).toList();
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
            Chips(['7 hari', '30 hari'], ['7 hari', '30 hari'].indexOf(periode),
                (i) => setState(() => periode = ['7 hari', '30 hari'][i])),
            const SizedBox(height: 8),
            Row(children: [
              statBox(rp(omzet), 'Omzet', kYellowBg),
              statBox('${valid.length}', 'Pesanan', kSoft),
            ]),
            Row(children: [
              statBox('$item', 'Item terjual', kGreenBg),
              statBox(rp(valid.isEmpty ? 0 : (omzet / valid.length).round()),
                  'Rata-rata / pesanan', kSoft),
            ]),
            const SizedBox(height: 8),
            MiniBars('Omzet 7 hari terakhir · total ${rp(perHari.fold(0, (a, b) => a + b))}', [
              for (final v in perHari) v / maxHari
            ], [
              for (var i = 0; i < 7; i++)
                namaHari[awal7.add(Duration(days: i)).weekday - 1]
            ]),
            const H('Produk terlaris'),
            if (top.isEmpty)
              const EmptyState('📊', 'Belum ada penjualan',
                  sub: 'Rekap muncul setelah pesanan masuk.')
            else
              for (var i = 0; i < top.length; i++)
                Card2(
                  padding: const EdgeInsets.all(12),
                  child: Row(children: [
                    SizedBox(
                        width: 22,
                        child: Text('${i + 1}',
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, color: kMuted))),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(nama[top[i].key] ?? top[i].key,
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

  Future<void> _editProduk(BuildContext c, Product? p) async {
    final name = TextEditingController(text: p?.name ?? '');
    final price = TextEditingController(text: p == null ? '' : '${p.price}');
    final stock = TextEditingController(text: p == null ? '' : '${p.stock}');
    final cat = TextEditingController(text: p?.cat ?? 'Makanan');
    String emoji = p?.emoji ?? '🍱';
    String? imageUrl = p?.imageUrl;
    const emojis = ['🍱', '🍚', '🥪', '🧃', '💧', '📓', '✏️', '🍙'];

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
                const SizedBox(height: 8),
                Field('Nama produk', controller: name),
                Field('Harga', controller: price),
                Field('Stok', controller: stock),
                Field('Kategori', controller: cat),
                Wrap(spacing: 6, children: [
                  for (final e in emojis)
                    GestureDetector(
                      onTap: () => setSheet(() => emoji = e),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                            color: emoji == e ? kSoft : Colors.white,
                            borderRadius: BorderRadius.circular(10)),
                        child: Text(e, style: const TextStyle(fontSize: 18)),
                      ),
                    ),
                ]),
                const SizedBox(height: 10),
                const Text('Foto produk (opsional)',
                    style:
                        TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                const SizedBox(height: 6),
                PhotoPicker(
                  folder: 'produk',
                  initialUrl: imageUrl,
                  onChanged: (u) => setSheet(() => imageUrl = u),
                ),
                const SizedBox(height: 10),
                Btn('Simpan', () async {
                  final harga = int.tryParse(price.text.trim()) ?? 0;
                  final stok = int.tryParse(stock.text.trim()) ?? 0;
                  if (name.text.trim().isEmpty || harga <= 0) {
                    toast(sheet, 'Nama dan harga wajib valid');
                    return;
                  }
                  await FirebaseService.i.upsertProduct(Product(
                    id: p?.id ?? '',
                    name: name.text.trim(),
                    price: harga,
                    stock: stok,
                    cat: cat.text.trim(),
                    emoji: emoji,
                    imageUrl: imageUrl,
                  ));
                  if (sheet.mounted) Navigator.pop(sheet);
                }),
                if (p != null)
                  Btn('Hapus produk', () async {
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
