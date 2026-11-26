import 'role.dart';

/// Produk koperasi (PRD F7/F8).
class Product {
  final String id;
  final String name;
  final int price;
  final int stock;
  final String cat;
  final String emoji;
  final String? imageUrl;
  final bool active;

  const Product({
    required this.id,
    required this.name,
    required this.price,
    required this.stock,
    this.cat = 'Makanan',
    this.emoji = '🍱',
    this.imageUrl,
    this.active = true,
  });

  bool get habis => stock <= 0;

  static Product fromDoc(String id, Map<String, dynamic> d) => Product(
        id: id,
        name: (d['name'] as String?) ?? '',
        price: (d['price'] as num?)?.toInt() ?? 0,
        stock: (d['stock'] as num?)?.toInt() ?? 0,
        cat: (d['cat'] as String?) ?? 'Makanan',
        emoji: (d['emoji'] as String?) ?? '🍱',
        imageUrl: d['imageUrl'] as String?,
        active: d['active'] != false,
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'price': price,
        'stock': stock,
        'cat': cat,
        'emoji': emoji,
        if (imageUrl != null) 'imageUrl': imageUrl,
        'active': active,
      };

  Product copyWith({int? stock, bool? active}) => Product(
        id: id,
        name: name,
        price: price,
        stock: stock ?? this.stock,
        cat: cat,
        emoji: emoji,
        imageUrl: imageUrl,
        active: active ?? this.active,
      );
}

/// Satu baris pesanan.
class OrderLine {
  final String productId;
  final String name;
  final int price;
  final int qty;

  const OrderLine({
    required this.productId,
    required this.name,
    required this.price,
    required this.qty,
  });

  int get total => price * qty;

  static OrderLine fromMap(Map<String, dynamic> m) => OrderLine(
        productId: (m['productId'] as String?) ?? '',
        name: (m['name'] as String?) ?? '',
        price: (m['price'] as num?)?.toInt() ?? 0,
        qty: (m['qty'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toMap() => {
        'productId': productId,
        'name': name,
        'price': price,
        'qty': qty,
      };
}

/// Pesanan koperasi (PRD F7/F8).
/// Status: Menunggu Verifikasi → Dikonfirmasi → Siap Diambil → Selesai
/// (atau Ditolak / Dibatalkan).
class Order {
  final String id;
  final String buyerUid;
  final String buyerName;
  final List<OrderLine> items;
  final int total;
  final String method; // 'QRIS' | 'Tunai'
  final String? proofUrl;
  final String status;
  final String? note;
  final DateTime createdAt;

  const Order({
    required this.id,
    required this.buyerUid,
    required this.buyerName,
    required this.items,
    required this.total,
    this.method = 'QRIS',
    this.proofUrl,
    this.status = 'Menunggu Verifikasi',
    this.note,
    required this.createdAt,
  });

  int get totalQty => items.fold(0, (s, e) => s + e.qty);

  String get ringkas => items.map((e) => '${e.qty}× ${e.name}').join(', ');

  static Order fromDoc(String id, Map<String, dynamic> d) => Order(
        id: id,
        buyerUid: (d['buyerUid'] as String?) ?? '',
        buyerName: (d['buyerName'] as String?) ?? '',
        items: (d['items'] as List?)
                ?.whereType<Map>()
                .map((e) => OrderLine.fromMap(Map<String, dynamic>.from(e)))
                .toList() ??
            const [],
        total: (d['total'] as num?)?.toInt() ?? 0,
        method: (d['method'] as String?) ?? 'QRIS',
        proofUrl: d['proofUrl'] as String?,
        status: (d['status'] as String?) ?? 'Menunggu Verifikasi',
        note: d['note'] as String?,
        createdAt: parseTs(d['createdAt']) ?? DateTime.now(),
      );

  Map<String, dynamic> toMap() => {
        'buyerUid': buyerUid,
        'buyerName': buyerName,
        'items': items.map((e) => e.toMap()).toList(),
        'total': total,
        'method': method,
        if (proofUrl != null) 'proofUrl': proofUrl,
        'status': status,
        if (note != null) 'note': note,
        'createdAt': createdAt.toIso8601String(),
      };
}
