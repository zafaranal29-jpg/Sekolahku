import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sekolahku/models/koperasi.dart';
import 'package:sekolahku/views/koperasi/koperasi_screen.dart';

/// Regresi: menekan '+' pada produk dulu membuat layar melompat ke bawah
/// (bar keranjang ikut isi yang di-scroll). Sekarang:
/// - posisi gulir dan posisi kartu tidak berubah sama sekali,
/// - muncul popup "Ditambahkan ke keranjang" di overlay,
/// - tap berulang hanya mengganti popup (tidak menumpuk).
void main() {
  List<Product> produk() => [
        for (var i = 0; i < 10; i++)
          Product(
            id: 'p$i',
            name: 'Produk $i',
            price: 5000 + i * 1000,
            stock: 5,
            cat: i.isEven ? 'Makanan' : 'Minuman',
          ),
      ];

  Future<void> buka(WidgetTester t) async {
    t.view.physicalSize = const Size(520, 780);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      home: KoperasiScreen(produkStream: Stream.value(produk())),
    ));
    await t.pump(); // stream selesai → grid tampil
    await t.pump();
  }

  testWidgets('tap + tidak menggeser scroll dan memunculkan popup',
      (t) async {
    await buka(t);

    final scroll = t
        .stateList<ScrollableState>(find.byType(Scrollable))
        .firstWhere((s) => s.position.axis == Axis.vertical);
    scroll.position.jumpTo(scroll.position.maxScrollExtent / 3);
    await t.pump();

    final pixels = scroll.position.pixels;
    final yKartu = t.getTopLeft(find.text('Produk 0').first).dy;

    final plus = find.byIcon(Icons.add_rounded).hitTestable();
    expect(plus, findsWidgets);
    await t.tap(plus.first);
    await t.pump();

    // Tidak ada perubahan posisi sama sekali.
    expect(scroll.position.pixels, pixels);
    expect(t.getTopLeft(find.text('Produk 0').first).dy, yKartu);

    // Popup: pil navy ringkas berisi jumlah + total (tanpa kartu putih).
    final pil = find.byKey(const Key('cart-toast'));
    expect(pil, findsOneWidget);
    expect(
        find.descendant(of: pil, matching: find.text('1 item · Rp 5.000')),
        findsOneWidget);

    // Popup melayang DI ATAS bar keranjang sticky, bukan menutupinya.
    await t.pump(const Duration(milliseconds: 300));
    final popup = t.getRect(pil);
    final bar = t.getRect(find.text('Keranjang'));
    expect(popup.bottom, lessThanOrEqualTo(bar.top));

    // Hilang sendiri setelah ±2 detik.
    await t.pump(const Duration(seconds: 2));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('cart-toast')), findsNothing);
  });

  testWidgets('tap + berulang cepat mengganti popup, tidak menumpuk',
      (t) async {
    await buka(t);

    final plus = find.byIcon(Icons.add_rounded).hitTestable().first;
    await t.tap(plus);
    await t.pump(const Duration(milliseconds: 80));
    await t.tap(plus);
    await t.pump(const Duration(milliseconds: 80));
    await t.tap(plus);
    await t.pump(const Duration(milliseconds: 80));

    // Tiga tap jatuh di tiga produk berbeda (kartu yang sudah dipesan
    // berganti jadi tombol −/+), jadi popup menampilkan 3 item:
    // 5.000 + 6.000 + 7.000.
    expect(find.byKey(const Key('cart-toast')), findsOneWidget);
    expect(find.text('3 item · Rp 18.000'), findsWidgets);

    // Bar keranjang sticky menampilkan jumlah yang sama (bar + pil = 2).
    expect(find.textContaining('3 item ·'), findsNWidgets(2));

    await t.pump(const Duration(seconds: 3));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('cart-toast')), findsNothing);
  });

  testWidgets('popup ikut hilang saat layar ditinggalkan', (t) async {
    await buka(t);

    await t.tap(find.byIcon(Icons.add_rounded).hitTestable().first);
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('cart-toast')), findsOneWidget);

    // Pindah layar sebelum 2 detik: OverlayEntry harus dilepas di dispose.
    await t.pumpWidget(const MaterialApp(home: SizedBox()));
    await t.pump();
    expect(find.byKey(const Key('cart-toast')), findsNothing);
  });
}