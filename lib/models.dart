double _toDouble(dynamic v, [double fallback = 0]) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v) ?? fallback;
  return fallback;
}

double? _toDoubleOrNull(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v);
  return null;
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

/// Product ka pack-size variant, jaise 25kg / 50kg bag, 1L / 4L paint.
class ProductVariant {
  String label;
  double price;
  int stock;
  double? mrp;
  double? discountPrice;

  ProductVariant({
    required this.label,
    required this.price,
    required this.stock,
    this.mrp,
    this.discountPrice,
  });

  double get effectivePrice => discountPrice ?? price;

  factory ProductVariant.fromJson(Map<String, dynamic> j) => ProductVariant(
        label: (j['label'] ?? j['name'] ?? j['packSize'] ?? j['size'] ?? '')
            .toString(),
        price: _toDouble(j['price']),
        stock: _toInt(j['stock']),
        mrp: _toDoubleOrNull(j['mrp']),
        discountPrice: _toDoubleOrNull(j['discountPrice']),
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'label': label,
        'name': label,
        'price': price,
        'stock': stock,
        if (mrp != null) 'mrp': mrp,
        if (discountPrice != null) 'discountPrice': discountPrice,
      };
}

class SupplierProduct {
  final String id;
  String name;
  String brand;
  String category;
  String? categoryId;
  double price;
  double? mrp;
  double? discountPrice;
  int deliveryMinutes;
  String unit;
  int stock;
  bool inStock;
  String description;
  String imageUrl;
  List<ProductVariant> variants;

  SupplierProduct({
    required this.id,
    required this.name,
    this.brand = '',
    required this.category,
    this.categoryId,
    required this.price,
    this.mrp,
    this.discountPrice,
    this.deliveryMinutes = 30,
    required this.unit,
    required this.stock,
    required this.inStock,
    this.description = '',
    this.imageUrl = '',
    List<ProductVariant>? variants,
  }) : variants = variants ?? <ProductVariant>[];

  /// Customer ko dikhne wala final price (discount ho to wahi).
  double get effectivePrice => discountPrice ?? price;

  int? get discountPercent {
    final double? base = mrp;
    if (base == null || base <= effectivePrice || base <= 0) return null;
    return (((base - effectivePrice) / base) * 100).round();
  }

  /// Variants hon to unka total stock, warna product ka stock.
  int get totalStock => variants.isEmpty
      ? stock
      : variants.fold<int>(0, (int s, ProductVariant v) => s + v.stock);

  bool get isLowStock => inStock && totalStock > 0 && totalStock <= 20;

  factory SupplierProduct.fromJson(Map<String, dynamic> j) {
    final int stock = _toInt(j['stock'], 100);
    final dynamic rawVariants = j['variants'];
    final List<ProductVariant> variants = rawVariants is List
        ? rawVariants
            .whereType<Map>()
            .map((Map e) =>
                ProductVariant.fromJson(Map<String, dynamic>.from(e)))
            .where((ProductVariant v) => v.label.isNotEmpty)
            .toList()
        : <ProductVariant>[];
    String category =
        (j['categoryName'] ?? j['category'] ?? 'Cement').toString();
    String? categoryId = j['categoryId']?.toString();
    if (j['category'] is Map) {
      final Map<dynamic, dynamic> c = j['category'] as Map;
      category = (c['name'] ?? category).toString();
      categoryId = (c['id'] ?? categoryId)?.toString();
    }
    return SupplierProduct(
      id: (j['id'] ?? j['_id'] ?? '').toString(),
      name: (j['name'] ?? 'Product').toString(),
      brand: (j['brand'] ?? '').toString(),
      category: category,
      categoryId: categoryId,
      price: _toDouble(j['price']),
      mrp: _toDoubleOrNull(j['mrp']),
      discountPrice: _toDoubleOrNull(j['discountPrice']),
      deliveryMinutes: _toInt(j['deliveryMinutes'], 30),
      unit: (j['unit'] ?? 'piece').toString(),
      stock: stock,
      inStock: j['inStock'] != false && stock > 0,
      description: (j['description'] ?? '').toString(),
      imageUrl: (j['imageUrl'] ?? j['image'] ?? '').toString(),
      variants: variants,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'name': name,
        'brand': brand,
        'category': category,
        if (categoryId != null) 'categoryId': categoryId,
        'price': price,
        if (mrp != null) 'mrp': mrp,
        if (discountPrice != null) 'discountPrice': discountPrice,
        'deliveryMinutes': deliveryMinutes,
        'unit': unit,
        'stock': stock,
        'inStock': inStock,
        'description': description,
        'imageUrl': imageUrl,
        'variants': variants.map((ProductVariant v) => v.toJson()).toList(),
      };
}

class OrderItem {
  final String name;
  final double price;
  final double quantity;
  final String unit;
  final String variantLabel;

  const OrderItem({
    required this.name,
    required this.price,
    required this.quantity,
    this.unit = '',
    this.variantLabel = '',
  });

  String get quantityLabel {
    final String q = quantity == quantity.roundToDouble()
        ? quantity.toStringAsFixed(0)
        : quantity.toString();
    return unit.isEmpty ? '× $q' : '× $q $unit';
  }

  factory OrderItem.fromJson(Map<String, dynamic> j) {
    String variant = '';
    final dynamic rawVariant = j['variant'] ?? j['variantLabel'];
    if (rawVariant is Map) {
      variant = (rawVariant['label'] ??
              rawVariant['name'] ??
              rawVariant['packSize'] ??
              '')
          .toString();
    } else if (rawVariant != null) {
      variant = rawVariant.toString();
    }
    String name = (j['name'] ?? 'Item').toString();
    if (j['product'] is Map) {
      name = ((j['product'] as Map)['name'] ?? name).toString();
    }
    return OrderItem(
      name: name,
      price: _toDouble(j['price']),
      quantity: _toDouble(j['quantity'] ?? j['qty'], 1),
      unit: (j['unit'] ?? '').toString(),
      variantLabel: variant,
    );
  }
}

class SupplierOrder {
  final String id;
  final String customerName;
  final String customerPhone;
  final String title;
  final List<OrderItem> items;
  final double total;
  String
      status; // PLACED, CONFIRMED, PACKED, OUT_FOR_DELIVERY, DELIVERED, CANCELLED
  final String address;
  final String dateLabel;
  final String deliveryType; // EXPRESS, STANDARD, SCHEDULED
  final String scheduledDate;
  final double? distanceKm;

  /// Demo live-location progress 0..1 (customer tak kitna pahucha).
  double deliveryProgress;
  int etaMinutes;

  SupplierOrder({
    required this.id,
    required this.customerName,
    required this.customerPhone,
    required this.title,
    this.items = const <OrderItem>[],
    required this.total,
    required this.status,
    required this.address,
    required this.dateLabel,
    this.deliveryType = 'STANDARD',
    this.scheduledDate = '',
    this.distanceKm,
    this.deliveryProgress = 0,
    this.etaMinutes = 30,
  });

  bool get isToday {
    if (dateLabel.toLowerCase().startsWith('today') ||
        dateLabel.toLowerCase().startsWith('aaj')) {
      return true;
    }
    final DateTime? parsed = DateTime.tryParse(dateLabel);
    if (parsed == null) return false;
    final DateTime now = DateTime.now();
    return parsed.year == now.year &&
        parsed.month == now.month &&
        parsed.day == now.day;
  }

  bool get isActive => status != 'DELIVERED' && status != 'CANCELLED';

  String get distanceLabel => distanceKm == null
      ? ''
      : '${distanceKm!.toStringAsFixed(distanceKm! < 10 ? 1 : 0)} km door';

  String get deliveryLabel {
    switch (deliveryType.toUpperCase()) {
      case 'EXPRESS':
        return 'Express • 30 min';
      case 'SCHEDULED':
        return scheduledDate.isEmpty
            ? 'Scheduled'
            : 'Scheduled • $scheduledDate';
      default:
        return 'Standard delivery';
    }
  }

  String get statusLabel {
    switch (status) {
      case 'PLACED':
        return 'New order';
      case 'CONFIRMED':
        return 'Accepted';
      case 'PACKED':
        return 'Packed';
      case 'OUT_FOR_DELIVERY':
        return 'Out for delivery';
      case 'DELIVERED':
        return 'Delivered';
      case 'CANCELLED':
        return 'Cancelled / Rejected';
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
        return 'Accept Karo';
      case 'CONFIRMED':
        return 'Packed Karo';
      case 'PACKED':
        return 'Delivery ke liye Bhejo';
      case 'OUT_FOR_DELIVERY':
        return 'Delivered Karo';
      default:
        return '';
    }
  }

  factory SupplierOrder.fromJson(Map<String, dynamic> j) {
    String customerName =
        (j['customerName'] ?? j['contactName'] ?? 'Customer').toString();
    String customerPhone =
        (j['customerPhone'] ?? j['contactPhone'] ?? '').toString();
    if (j['customer'] is Map) {
      final Map<dynamic, dynamic> c = j['customer'] as Map;
      customerName = (c['name'] ?? customerName).toString();
      customerPhone = (c['phone'] ?? customerPhone).toString();
    }
    final dynamic rawItems = j['items'];
    final List<OrderItem> items = rawItems is List
        ? rawItems
            .whereType<Map>()
            .map((Map e) => OrderItem.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <OrderItem>[];
    String title = (j['title'] ?? '').toString();
    if (title.isEmpty && items.isNotEmpty) {
      title = items
          .map((OrderItem i) =>
              '${i.name}${i.variantLabel.isEmpty ? '' : ' (${i.variantLabel})'} ${i.quantityLabel}')
          .join(', ');
    }
    if (title.isEmpty) title = 'Building materials';
    final double? distance =
        _toDoubleOrNull(j['distanceKm'] ?? j['customerDistanceKm']);
    final String status = (j['status'] ?? 'PLACED').toString().toUpperCase();
    return SupplierOrder(
      id: (j['id'] ?? j['_id'] ?? j['orderRef'] ?? '').toString(),
      customerName: customerName,
      customerPhone: customerPhone,
      title: title,
      items: items,
      total: _toDouble(j['total'] ?? j['subtotal'] ?? j['amount']),
      status: status,
      address: (j['address'] ?? j['deliveryAddress'] ?? 'Lal Bazar').toString(),
      dateLabel: (j['dateLabel'] ?? j['createdAt'] ?? '').toString(),
      deliveryType: (j['deliveryType'] ?? 'STANDARD').toString().toUpperCase(),
      scheduledDate: (j['scheduledDate'] ?? j['scheduledAt'] ?? '').toString(),
      distanceKm: distance,
      deliveryProgress: status == 'OUT_FOR_DELIVERY' ? 0.3 : 0,
      etaMinutes: distance == null ? 30 : (distance * 6 + 5).round(),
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
        customerName:
            (j['customerName'] ?? j['contactName'] ?? 'Customer').toString(),
        category: (j['category'] is Map
                ? (j['category'] as Map)['name']
                : j['category'] ?? j['categoryName'] ?? 'Cement')
            .toString(),
        quantity: (j['quantity'] ?? '').toString(),
        site: (j['deliverySite'] ?? j['site'] ?? j['address'] ?? 'Lal Bazar')
            .toString(),
        dateLabel:
            (j['preferredDate'] ?? j['dateLabel'] ?? j['createdAt'] ?? '')
                .toString(),
        notes: (j['notes'] ?? j['message'] ?? '').toString(),
        status: (j['status'] ?? 'PENDING').toString().toUpperCase(),
        replyPrice:
            _toDoubleOrNull(j['replyPrice'] ?? j['quotedPrice'] ?? j['price']),
        replyNote: (j['replyNote'] ?? j['replyMessage'])?.toString(),
      );
}

/// Expert service booking (plumber, electrician, painter aadi).
class ServiceBooking {
  final String id;
  final String serviceName;
  final String customerName;
  final String customerPhone;
  final String address;
  final String dateLabel;
  final double price;
  final double? distanceKm;
  final String notes;
  String status; // PENDING, CONFIRMED, COMPLETED, CANCELLED

  ServiceBooking({
    required this.id,
    required this.serviceName,
    required this.customerName,
    required this.customerPhone,
    required this.address,
    required this.dateLabel,
    required this.price,
    this.distanceKm,
    this.notes = '',
    required this.status,
  });

  String get statusLabel {
    switch (status) {
      case 'PENDING':
        return 'New booking';
      case 'CONFIRMED':
        return 'Confirmed';
      case 'COMPLETED':
        return 'Complete';
      case 'CANCELLED':
        return 'Cancelled';
      default:
        return status;
    }
  }

  factory ServiceBooking.fromJson(Map<String, dynamic> j) {
    String serviceName =
        (j['serviceName'] ?? j['serviceType'] ?? 'Expert Service').toString();
    if (j['service'] is Map) {
      serviceName = ((j['service'] as Map)['name'] ?? serviceName).toString();
    } else if (j['service'] != null) {
      serviceName = j['service'].toString();
    }
    String customerName =
        (j['customerName'] ?? j['contactName'] ?? 'Customer').toString();
    String customerPhone =
        (j['customerPhone'] ?? j['contactPhone'] ?? '').toString();
    if (j['customer'] is Map) {
      final Map<dynamic, dynamic> c = j['customer'] as Map;
      customerName = (c['name'] ?? customerName).toString();
      customerPhone = (c['phone'] ?? customerPhone).toString();
    }
    return ServiceBooking(
      id: (j['id'] ?? j['_id'] ?? '').toString(),
      serviceName: serviceName,
      customerName: customerName,
      customerPhone: customerPhone,
      address: (j['address'] ?? 'Lal Bazar').toString(),
      dateLabel: (j['dateLabel'] ??
              j['scheduledAt'] ??
              j['scheduledDate'] ??
              j['createdAt'] ??
              '')
          .toString(),
      price: _toDouble(j['price'] ?? j['amount'] ?? j['total']),
      distanceKm: _toDoubleOrNull(j['distanceKm'] ?? j['customerDistanceKm']),
      notes: (j['notes'] ?? j['description'] ?? '').toString(),
      status: (j['status'] ?? 'PENDING').toString().toUpperCase(),
    );
  }
}
