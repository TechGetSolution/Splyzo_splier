double _toDouble(dynamic v, [double fallback = 0]) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v) ?? fallback;
  return fallback;
}

int _toInt(dynamic v, [int fallback = 0]) {
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v) ?? fallback;
  return fallback;
}

String money(double v) {
  final bool whole = v == v.roundToDouble();
  return '₹${v.toStringAsFixed(whole ? 0 : 2)}';
}

class SupplierProduct {
  final String id;
  String name;
  String category;
  double price;
  String unit;
  int stock;
  bool inStock;

  SupplierProduct({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.unit,
    required this.stock,
    required this.inStock,
  });

  factory SupplierProduct.fromJson(Map<String, dynamic> j) {
    final int stock = _toInt(j['stock'], 100);
    return SupplierProduct(
      id: (j['id'] ?? j['_id'] ?? '').toString(),
      name: (j['name'] ?? 'Product').toString(),
      category: (j['categoryName'] ?? j['category'] ?? 'Cement').toString(),
      price: _toDouble(j['price']),
      unit: (j['unit'] ?? 'piece').toString(),
      stock: stock,
      inStock: j['inStock'] != false && stock > 0,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'name': name,
        'category': category,
        'price': price,
        'unit': unit,
        'stock': stock,
        'inStock': inStock,
      };
}

class SupplierOrder {
  final String id;
  final String customerName;
  final String customerPhone;
  final String title;
  final double total;
  String status; // PLACED, CONFIRMED, PACKED, OUT_FOR_DELIVERY, DELIVERED, CANCELLED
  final String address;
  final String dateLabel;

  SupplierOrder({
    required this.id,
    required this.customerName,
    required this.customerPhone,
    required this.title,
    required this.total,
    required this.status,
    required this.address,
    required this.dateLabel,
  });

  String get statusLabel {
    switch (status) {
      case 'PLACED':
        return 'New order';
      case 'CONFIRMED':
        return 'Confirmed';
      case 'PACKED':
        return 'Packed';
      case 'OUT_FOR_DELIVERY':
        return 'Out for delivery';
      case 'DELIVERED':
        return 'Delivered';
      case 'CANCELLED':
        return 'Cancelled';
      default:
        return status;
    }
  }

  /// Agla status jo supplier set kar sakta hai (null = koi next nahi).
  String? get nextStatus {
    switch (status) {
      case 'PLACED':
        return 'CONFIRMED';
      case 'CONFIRMED':
        return 'PACKED';
      case 'PACKED':
        return 'OUT_FOR_DELIVERY';
      case 'OUT_FOR_DELIVERY':
        return 'DELIVERED';
      default:
        return null;
    }
  }

  String get nextActionLabel {
    switch (status) {
      case 'PLACED':
        return 'Accept Order';
      case 'CONFIRMED':
        return 'Mark Packed';
      case 'PACKED':
        return 'Out for Delivery';
      case 'OUT_FOR_DELIVERY':
        return 'Mark Delivered';
      default:
        return '';
    }
  }

  factory SupplierOrder.fromJson(Map<String, dynamic> j) {
    final dynamic customer = j['customer'];
    String customerName = (j['customerName'] ?? 'Customer').toString();
    String customerPhone = (j['customerPhone'] ?? '').toString();
    if (customer is Map) {
      customerName = (customer['name'] ?? customerName).toString();
      customerPhone = (customer['phone'] ?? customerPhone).toString();
    }
    return SupplierOrder(
      id: (j['id'] ?? j['_id'] ?? j['orderRef'] ?? '').toString(),
      customerName: customerName,
      customerPhone: customerPhone,
      title: (j['title'] ?? 'Building materials').toString(),
      total: _toDouble(j['total'] ?? j['subtotal'] ?? j['amount']),
      status: (j['status'] ?? 'PLACED').toString().toUpperCase(),
      address: (j['address'] ?? 'Lal Bazar').toString(),
      dateLabel: (j['dateLabel'] ?? j['createdAt'] ?? '').toString(),
    );
  }
}

class QuoteRequest {
  final String id;
  final String customerName;
  final String category;
  final String quantity;
  final String site;
  final String dateLabel;
  final String notes;
  String status; // PENDING, REPLIED, CLOSED
  double? replyPrice;
  String? replyNote;

  QuoteRequest({
    required this.id,
    required this.customerName,
    required this.category,
    required this.quantity,
    required this.site,
    required this.dateLabel,
    required this.notes,
    required this.status,
    this.replyPrice,
    this.replyNote,
  });

  factory QuoteRequest.fromJson(Map<String, dynamic> j) => QuoteRequest(
        id: (j['id'] ?? j['_id'] ?? '').toString(),
        customerName: (j['customerName'] ?? 'Customer').toString(),
        category: (j['category'] ?? j['categoryName'] ?? 'Cement').toString(),
        quantity: (j['quantity'] ?? '').toString(),
        site: (j['deliverySite'] ?? j['site'] ?? 'Lal Bazar').toString(),
        dateLabel:
            (j['preferredDate'] ?? j['dateLabel'] ?? j['createdAt'] ?? '')
                .toString(),
        notes: (j['notes'] ?? '').toString(),
        status: (j['status'] ?? 'PENDING').toString().toUpperCase(),
        replyPrice: j['replyPrice'] == null
            ? null
            : _toDouble(j['replyPrice']),
        replyNote: j['replyNote']?.toString(),
      );
}
