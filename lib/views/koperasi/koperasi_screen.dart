import 'package:flutter/material.dart';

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
  final Map<String, int> cart = {};

  bool get _isStaff => Session.isKoperasi || Session.isAdmin;

  @override
  Widget build(BuildContext c) {
    final tabs = _isStaff ? ['Belanja', 'Pesanan', 'Kelola'] : ['Belanja', 'Pesanan'];
    if (tab >= tabs.length) tab = 0;
    return AppPage(
      'Koperasi',
      [
        Chips(tabs, tab, (i) => setState(() => tab = i)),
        const SizedBox(height: 4),
        if (tab == 0) _belanja(c),
        if (tab == 1) _pesanan(c),
        if (tab == 2 && _isStaff) _kelola(c),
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
          return Column(children: [
            for (final p in products) _productCard(c, p),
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
                  Btn('Checkout · Rp $total', () => _checkout(c, products)),
                ]),
              ),
          ]);
        },
      );

  int _total(List<Product> products) => cart.entries.fold(0, (sum, e) {
        final p = products.firstWhere((x) => x.id == e.key);
        return sum + p.price * e.value;
      });

  Widget _productCard(BuildContext c, Product p) {
    final qty = cart[p.id] ?? 0;
    return Card2(
      child: Row(children: [
        Emoji(p.emoji, size: 46),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.name,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                Text('${p.cat} · stok ${p.stock}',
                    style: const TextStyle(color: kMuted, fontSize: 11)),
                Text('Rp ${p.price}',
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, color: kPrimary)),
              ]),
        ),
        if (p.habis)
          const Pill('Habis', bg: kRedBg, fg: kRed)
        else
          Row(children: [
            IconButton(
              icon: const Icon(Icons.remove_circle_outline, size: 20),
              onPressed: qty == 0
                  ? null
                  : () => setState(() {
                        if (qty - 1 == 0) {
                          cart.remove(p.id);
                        } else {
                          cart[p.id] = qty - 1;
                        }
                      }),
            ),
            Text('$qty'),
            IconButton(
              icon: const Icon(Icons.add_circle, size: 20),
              onPressed: qty >= p.stock
                  ? null
                  : () => setState(() => cart[p.id] = qty + 1),
            ),
          ]),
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
                kv('${l.qty}× ${l.name}', 'Rp ${l.total}'),
              const Divider(),
              kv('Total', 'Rp $total'),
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
                const QrBox(7),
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
            Text('Rp ${o.total}',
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
              statBox('Rp $revenue', 'Pendapatan', kYellowBg),
            ]);
          },
        ),
        const SizedBox(height: 8),
        const H('Produk'),
        StreamBuilder<List<Product>>(
          stream: FirebaseService.i.productsStream(),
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
                    Emoji(p.emoji, size: 42),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                            Text('Rp ${p.price} · stok ${p.stock}',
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

  Future<void> _editProduk(BuildContext c, Product? p) async {
    final name = TextEditingController(text: p?.name ?? '');
    final price = TextEditingController(text: p == null ? '' : '${p.price}');
    final stock = TextEditingController(text: p == null ? '' : '${p.stock}');
    final cat = TextEditingController(text: p?.cat ?? 'Makanan');
    String emoji = p?.emoji ?? '🍱';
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
