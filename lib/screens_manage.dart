import 'package:flutter/material.dart';

import 'app_state.dart';
import 'demo_data.dart';
import 'models.dart';
import 'theme.dart';
import 'widgets.dart';

// ---------------- Orders ----------------

class OrdersScreen extends StatefulWidget {
  final SupplierState state;
  const OrdersScreen({super.key, required this.state});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  String _filter = 'All';

  List<SupplierOrder> get _filtered {
    return widget.state.orders.where((SupplierOrder o) {
      if (_filter == 'New') return o.status == 'PLACED';
      if (_filter == 'Express') return o.deliveryType == 'EXPRESS';
      if (_filter == 'Active') return o.isActive;
      if (_filter == 'Delivered') return o.status == 'DELIVERED';
      if (_filter == 'Cancelled') return o.status == 'CANCELLED';
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.state,
      builder: (BuildContext context, Widget? _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Orders'),
            actions: <Widget>[
              IconButton(
                icon: const Icon(Icons.refresh),
                tooltip: 'Orders refresh karo',
                onPressed: () => widget.state.loadRemote(),
              ),
            ],
          ),
          body: ResponsiveBody(
            maxWidth: 900,
            child: RefreshIndicator(
              onRefresh: widget.state.loadRemote,
              color: AppColors.primary,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(top: 16, bottom: 32),
                children: <Widget>[
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <String>[
                      'All',
                      'New',
                      'Express',
                      'Active',
                      'Delivered',
                      'Cancelled',
                    ].map((String f) {
                      return ChoiceChip(
                        label: Text(f),
                        selected: _filter == f,
                        onSelected: (_) => setState(() => _filter = f),
                        labelStyle: TextStyle(
                          color:
                              _filter == f ? Colors.white : AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 18),
                  if (widget.state.unseenOrdersCount > 0)
                    NewItemsHint(
                      text: widget.state.unseenOrdersCount == 1
                          ? '1 naya order aaya hai — card par tap karke dekho, '
                              'NAYA badge hat jayega'
                          : '${widget.state.unseenOrdersCount} naye order aaye hain — '
                              'card par tap karke dekho, NAYA badge hat jayega',
                    ),
                  if (_filtered.isEmpty)
                    const EmptyState(
                      icon: Icons.receipt_long_outlined,
                      title: 'Is filter mein koi order nahi hai',
                      subtitle: 'Naya order aate hi yahan dikhega.',
                    )
                  else
                    ..._filtered
                        .map((SupplierOrder o) => _orderCard(context, o)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _orderCard(BuildContext context, SupplierOrder order) {
    final SupplierState state = widget.state;
    final bool outForDelivery = order.status == 'OUT_FOR_DELIVERY';
    final bool isNew = state.isNewOrder(order.id);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        // Card dekh liya (tap) — NAYA badge/highlight hat jayega.
        onTap: isNew ? () => state.markOrderSeen(order.id) : null,
        child: WhiteCard(
          backgroundColor: isNew ? const Color(0xFFEAF7EC) : Colors.white,
          borderColor: isNew ? AppColors.orange : AppColors.border,
          borderWidth: isNew ? 1.4 : 1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'Order #${order.id}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textGrey,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (isNew) ...<Widget>[
                    const NayaBadge(),
                    const SizedBox(width: 8),
                  ],
                  ConstrainedBox(
                    constraints: BoxConstraints(
                        maxWidth: MediaQuery.sizeOf(context).width * 0.42),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: StatusChip.forOrderStatus(
                          order.status, order.statusLabel),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: <Widget>[
                  DeliveryBadge(
                      deliveryType: order.deliveryType,
                      label: order.deliveryLabel),
                  DistanceChip(label: order.distanceLabel),
                ],
              ),
              const SizedBox(height: 12),
              if (order.items.isEmpty)
                Text(
                  order.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                    fontSize: 15,
                  ),
                )
              else
                ...order.items.map((OrderItem item) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: <Widget>[
                          const Icon(Icons.inventory_2_outlined,
                              size: 17, color: AppColors.orange),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${item.name}'
                              '${item.variantLabel.isEmpty ? '' : ' • ${item.variantLabel}'}'
                              ' ${item.quantityLabel}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.textDark,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ConstrainedBox(
                            constraints: BoxConstraints(
                                maxWidth:
                                    MediaQuery.sizeOf(context).width * 0.38),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Text(
                                money(item.price * item.quantity),
                                maxLines: 1,
                                softWrap: false,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary),
                              ),
                            ),
                          ),
                        ],
                      ),
                    )),
              const Divider(height: 18),
              Row(
                children: <Widget>[
                  const Icon(Icons.person_outline,
                      size: 16, color: AppColors.textGrey),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      '${order.customerName} • +91 ${order.customerPhone}',
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.textGrey),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: <Widget>[
                  const Icon(Icons.location_on_outlined,
                      size: 16, color: AppColors.orange),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      '${order.address} • ${order.dateLabel}',
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.textGrey),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                        maxWidth: MediaQuery.sizeOf(context).width * 0.38),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        money(order.total),
                        maxLines: 1,
                        softWrap: false,
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          color: AppColors.primary,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (outForDelivery) ...<Widget>[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.mintSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          const Icon(Icons.delivery_dining,
                              color: AppColors.primary, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Delivery boy customer ki taraf: '
                              '${(order.deliveryProgress * 100).round()}% pahucha'
                              ' • ETA ${order.etaMinutes} min',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppColors.textDark,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: order.deliveryProgress,
                          minHeight: 9,
                          backgroundColor: Colors.white,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                              AppColors.orange),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: <Widget>[
                          OutlinedButton.icon(
                            onPressed: () async {
                              final LocationSendResult result =
                                  await state.sendOrderLocation(order);
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content:
                                      Text(_locationMessage(result, order)),
                                ),
                              );
                            },
                            icon: const Icon(Icons.my_location,
                                color: AppColors.orange, size: 19),
                            label: const Text('Location Bhejo'),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 44),
                              backgroundColor: Colors.white,
                            ),
                          ),
                          ElevatedButton.icon(
                            onPressed: () async {
                              final bool wasSharing =
                                  state.isLiveSharing(order.id);
                              final LocationSendResult? result =
                                  await state.toggleLiveSharing(order);
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    wasSharing
                                        ? 'Live location band kar di gayi'
                                        : 'Live location chalu hai — har 20 second mein jayegi. '
                                            '${result == null ? '' : _locationMessage(result, order)}',
                                  ),
                                ),
                              );
                            },
                            icon: Icon(
                              state.isLiveSharing(order.id)
                                  ? Icons.location_off_outlined
                                  : Icons.sensors,
                              size: 19,
                            ),
                            label: Text(state.isLiveSharing(order.id)
                                ? 'Live Band Karo'
                                : 'Live Location Chalu Karo'),
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(0, 44),
                              backgroundColor: state.isLiveSharing(order.id)
                                  ? Colors.red
                                  : AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
              if (order.nextStatus != null) ...<Widget>[
                const SizedBox(height: 14),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          final bool synced = await state.advanceOrder(order);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                synced
                                    ? 'Order ${order.id}: ${order.statusLabel}'
                                    : state.usingDemoData
                                        ? 'Order ${order.id}: ${order.statusLabel} (demo)'
                                        : 'Backend par save nahi hua, dobara try karo',
                              ),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size.fromHeight(46),
                        ),
                        child: Text(order.nextActionLabel,
                            textAlign: TextAlign.center),
                      ),
                    ),
                    if (order.status == 'PLACED') ...<Widget>[
                      const SizedBox(width: 10),
                      OutlinedButton(
                        onPressed: () => _confirmCancel(context, order),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(84, 46),
                          foregroundColor: Colors.red,
                        ),
                        child: const Text('Reject'),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _locationMessage(LocationSendResult result, SupplierOrder order) {
    final String tail =
        '${(order.deliveryProgress * 100).round()}% • ETA ${order.etaMinutes} min';
    switch (result) {
      case LocationSendResult.liveGps:
        return 'Asli GPS location bhej di gayi: $tail';
      case LocationSendResult.liveDemoCoords:
        return 'Demo location bhej di gayi (GPS permission nahi mili): $tail';
      case LocationSendResult.demoLocal:
        return 'Location demo mein update hui (backend band hai): $tail';
    }
  }

  Future<void> _confirmCancel(BuildContext context, SupplierOrder order) async {
    final bool? yes = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Order reject karein?'),
        content: Text(
            'Order #${order.id} cancel ho jayega. Customer ko update mil jayega.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Nahi'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(90, 44),
              backgroundColor: Colors.red,
            ),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    if (yes == true) {
      final bool synced = await widget.state.cancelOrder(order);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            synced
                ? 'Order ${order.id} reject/cancel ho gaya'
                : widget.state.usingDemoData
                    ? 'Order ${order.id} reject ho gaya (demo)'
                    : 'Backend par save nahi hua, dobara try karo',
          ),
        ),
      );
    }
  }
}

// ---------------- Products ----------------

class ProductsScreen extends StatelessWidget {
  final SupplierState state;
  const ProductsScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (BuildContext context, Widget? _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('My Products'),
            actions: <Widget>[
              IconButton(
                icon: const Icon(Icons.refresh),
                tooltip: 'Products refresh karo',
                onPressed: () => state.loadRemote(),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openProductForm(context, null),
            backgroundColor: AppColors.orange,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add),
            label: const Text('Add Product'),
          ),
          body: ResponsiveBody(
            maxWidth: 900,
            child: state.products.isEmpty
                ? const EmptyState(
                    icon: Icons.inventory_2_outlined,
                    title: 'Abhi koi product nahi hai',
                    subtitle: 'Add Product button se pehla product jodo.',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(top: 16, bottom: 96),
                    itemCount: state.products.length,
                    itemBuilder: (BuildContext context, int i) =>
                        _productCard(context, state.products[i]),
                  ),
          ),
        );
      },
    );
  }

  Widget _productCard(BuildContext context, SupplierProduct p) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: WhiteCard(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                ProductImage(
                  imageUrl: p.imageUrl,
                  category: p.category,
                  size: MediaQuery.sizeOf(context).width < 360 ? 54 : 64,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        p.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${p.category}'
                        '${p.brand.isEmpty ? '' : ' • ${p.brand}'}'
                        ' • Stock: ${p.totalStock} ${p.unit}'
                        ' • ${p.deliveryMinutes} min delivery',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textGrey),
                      ),
                      const SizedBox(height: 5),
                      Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Text(
                            '${money(p.effectivePrice)} / ${p.unit}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              color: AppColors.primary,
                              fontSize: 15,
                            ),
                          ),
                          if (p.mrp != null && p.mrp! > p.effectivePrice)
                            Text(
                              money(p.mrp!),
                              style: const TextStyle(
                                color: AppColors.textGrey,
                                decoration: TextDecoration.lineThrough,
                                fontSize: 12,
                              ),
                            ),
                          if (p.discountPercent != null)
                            StatusChip(
                              label: '${p.discountPercent}% OFF',
                              background: const Color(0xFFE2F5E9),
                              foreground: AppColors.green,
                            ),
                          if (p.isLowStock)
                            const StatusChip(
                              label: 'Low stock!',
                              background: Color(0xFFFFF6E5),
                              foreground: AppColors.orange,
                            ),
                          if (!p.inStock)
                            const StatusChip(
                              label: 'Out of stock',
                              background: Color(0xFFFBE7E7),
                              foreground: Colors.red,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                Column(
                  children: <Widget>[
                    Switch(
                      value: p.inStock,
                      activeThumbColor: AppColors.green,
                      onChanged: (bool v) async {
                        final bool synced = await state.toggleStock(p, v);
                        if (!context.mounted || synced) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(state.usingDemoData
                                ? 'Stock demo mein badla (backend band hai)'
                                : 'Backend par stock save nahi hua'),
                          ),
                        );
                      },
                    ),
                    Text(
                      p.inStock ? 'In stock' : 'Out',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: p.inStock ? AppColors.green : Colors.red,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  onPressed: () => _openProductForm(context, p),
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints(minWidth: 36, minHeight: 36),
                  icon:
                      const Icon(Icons.edit_outlined, color: AppColors.primary),
                ),
              ],
            ),
            if (p.variants.isNotEmpty) ...<Widget>[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: p.variants.map((ProductVariant v) {
                  return Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.mintSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${v.label}: ${money(v.effectivePrice)}'
                      ' • stock ${v.stock}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _openProductForm(
      BuildContext context, SupplierProduct? existing) async {
    final bool isNew = existing == null;
    final TextEditingController name =
        TextEditingController(text: existing?.name ?? '');
    final TextEditingController brand =
        TextEditingController(text: existing?.brand ?? '');
    final TextEditingController price =
        TextEditingController(text: existing?.price.toString() ?? '');
    final TextEditingController mrp =
        TextEditingController(text: existing?.mrp?.toString() ?? '');
    final TextEditingController discount =
        TextEditingController(text: existing?.discountPrice?.toString() ?? '');
    final TextEditingController unit =
        TextEditingController(text: existing?.unit ?? 'bag');
    final TextEditingController stock =
        TextEditingController(text: existing?.stock.toString() ?? '100');
    final TextEditingController delivery = TextEditingController(
        text: (existing?.deliveryMinutes ?? 30).toString());
    final TextEditingController imageUrl =
        TextEditingController(text: existing?.imageUrl ?? '');
    final TextEditingController description =
        TextEditingController(text: existing?.description ?? '');
    String category = existing?.category ?? supplierCategories.first;
    if (!supplierCategories.contains(category)) {
      category = supplierCategories.first;
    }
    // Har variant row ke 3 controller: pack size, price, stock.
    final List<List<TextEditingController>> variantRows =
        (existing?.variants ?? <ProductVariant>[])
            .map((ProductVariant v) => <TextEditingController>[
                  TextEditingController(text: v.label),
                  TextEditingController(text: v.price.toString()),
                  TextEditingController(text: v.stock.toString()),
                ])
            .toList();
    final GlobalKey<FormState> formKey = GlobalKey<FormState>();

    final bool? saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext sheetContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        isNew ? 'Naya Product Add Karo' : 'Product Edit Karo',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          ProductImage(
                            imageUrl: imageUrl.text.trim(),
                            category: category,
                            size: 76,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: imageUrl,
                              onChanged: (_) => setSheetState(() {}),
                              decoration: const InputDecoration(
                                labelText: 'Photo URL (real image)',
                                hintText: 'https://.../photo.jpg',
                                helperText:
                                    'URL daalte hi left mein preview dikhega',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: name,
                        decoration: const InputDecoration(
                          labelText: 'Product naam *',
                          hintText: 'Premium Cement',
                        ),
                        validator: (String? v) =>
                            (v == null || v.trim().isEmpty)
                                ? 'Naam zaroori hai'
                                : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: brand,
                        decoration: const InputDecoration(
                          labelText: 'Brand',
                          hintText: 'Jaise UltraTech, Asian Paints',
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text('Category',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDark)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: supplierCategories.map((String c) {
                          return ChoiceChip(
                            label: Text(c),
                            selected: category == c,
                            onSelected: (_) =>
                                setSheetState(() => category = c),
                            labelStyle: TextStyle(
                              color: category == c
                                  ? Colors.white
                                  : AppColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: TextFormField(
                              controller: price,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              decoration: const InputDecoration(
                                labelText: 'Price (₹) *',
                                hintText: '360',
                              ),
                              validator: (String? v) {
                                final double? parsed =
                                    double.tryParse(v?.trim() ?? '');
                                if (parsed == null || parsed <= 0) {
                                  return 'Sahi price daalo';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: unit,
                              decoration: const InputDecoration(
                                labelText: 'Unit *',
                                hintText: 'bag / kg / piece',
                              ),
                              validator: (String? v) =>
                                  (v == null || v.trim().isEmpty)
                                      ? 'Unit zaroori hai'
                                      : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: TextFormField(
                              controller: mrp,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              decoration: const InputDecoration(
                                labelText: 'MRP (₹)',
                                hintText: '420',
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: discount,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              decoration: const InputDecoration(
                                labelText: 'Discount price (₹)',
                                hintText: '360',
                                helperText: 'Customer ko ye price dikhega',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: TextFormField(
                              controller: stock,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Stock quantity',
                                hintText: '500',
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: delivery,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Delivery time (min)',
                                hintText: '30',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: description,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                          hintText: 'Product ke baare mein 1-2 line',
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: <Widget>[
                          const Expanded(
                            child: Text(
                              'Pack size variants',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                color: AppColors.primary,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () => setSheetState(() {
                              variantRows.add(<TextEditingController>[
                                TextEditingController(),
                                TextEditingController(),
                                TextEditingController(text: '100'),
                              ]);
                            }),
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('Variant jodo'),
                          ),
                        ],
                      ),
                      const Text(
                        'Jaise cement 25kg / 50kg, paint 1L / 4L. Har variant ka apna price aur stock.',
                        style:
                            TextStyle(fontSize: 12, color: AppColors.textGrey),
                      ),
                      const SizedBox(height: 10),
                      if (variantRows.isEmpty)
                        const Text(
                          'Abhi koi variant nahi hai.',
                          style: TextStyle(color: AppColors.textGrey),
                        ),
                      ...variantRows.asMap().entries.map(
                        (MapEntry<int, List<TextEditingController>> e) {
                          final List<TextEditingController> row = e.value;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              children: <Widget>[
                                Expanded(
                                  flex: 3,
                                  child: TextFormField(
                                    controller: row[0],
                                    decoration: const InputDecoration(
                                      labelText: 'Pack size',
                                      hintText: '50kg bag',
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 2,
                                  child: TextFormField(
                                    controller: row[1],
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                            decimal: true),
                                    decoration: const InputDecoration(
                                      labelText: 'Price ₹',
                                      hintText: '360',
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 2,
                                  child: TextFormField(
                                    controller: row[2],
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(
                                      labelText: 'Stock',
                                      hintText: '100',
                                    ),
                                  ),
                                ),
                                IconButton(
                                  onPressed: () => setSheetState(
                                      () => variantRows.removeAt(e.key)),
                                  icon: const Icon(Icons.delete_outline,
                                      color: Colors.red),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                      PrimaryButton(
                        label: isNew ? 'Product Add Karo' : 'Changes Save Karo',
                        onPressed: () {
                          if (formKey.currentState?.validate() ?? false) {
                            Navigator.of(sheetContext).pop(true);
                          }
                        },
                      ),
                      if (!isNew) ...<Widget>[
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: () =>
                              Navigator.of(sheetContext).pop(false),
                          icon: const Icon(Icons.delete_outline,
                              color: Colors.red),
                          label: const Text('Product Delete Karo',
                              style: TextStyle(color: Colors.red)),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (saved == null) return;
    if (saved == false && existing != null) {
      final bool synced = await state.deleteProduct(existing);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(synced
              ? 'Product delete ho gaya'
              : 'Product demo mein delete hua (backend par nahi gaya)'),
        ),
      );
      return;
    }
    if (saved == true) {
      final SupplierProduct product = existing ??
          SupplierProduct(
            id: state.newProductId(),
            name: '',
            category: category,
            price: 0,
            unit: 'bag',
            stock: 0,
            inStock: true,
          );
      product.name = name.text.trim();
      product.brand = brand.text.trim();
      product.category = category;
      product.price = double.tryParse(price.text.trim()) ?? 0;
      product.mrp = double.tryParse(mrp.text.trim());
      product.discountPrice = double.tryParse(discount.text.trim());
      product.unit = unit.text.trim();
      product.stock = int.tryParse(stock.text.trim()) ?? 0;
      product.deliveryMinutes = int.tryParse(delivery.text.trim()) ?? 30;
      product.imageUrl = imageUrl.text.trim();
      product.description = description.text.trim();
      product.variants = variantRows
          .where((List<TextEditingController> r) => r[0].text.trim().isNotEmpty)
          .map((List<TextEditingController> r) => ProductVariant(
                label: r[0].text.trim(),
                price: double.tryParse(r[1].text.trim()) ?? product.price,
                stock: int.tryParse(r[2].text.trim()) ?? 0,
              ))
          .toList();
      product.inStock = product.totalStock > 0;
      final bool synced = await state.saveProduct(product, isNew: isNew);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(synced
              ? 'Product backend par save ho gaya'
              : 'Product demo mein save hua (backend par nahi gaya)'),
        ),
      );
    }
  }
}

// ---------------- Bulk Quotes ----------------

class QuotesScreen extends StatelessWidget {
  final SupplierState state;
  const QuotesScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (BuildContext context, Widget? _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Bulk Quote Requests'),
            actions: <Widget>[
              IconButton(
                icon: const Icon(Icons.refresh),
                tooltip: 'Quotes refresh karo',
                onPressed: () => state.loadRemote(),
              ),
            ],
          ),
          body: ResponsiveBody(
            maxWidth: 900,
            child: Column(
              children: <Widget>[
                if (state.unseenQuotesCount > 0) ...<Widget>[
                  const SizedBox(height: 16),
                  NewItemsHint(
                    text: state.unseenQuotesCount == 1
                        ? '1 nayi bulk quote request aayi hai — card par tap '
                            'karke dekho, NAYA badge hat jayega'
                        : '${state.unseenQuotesCount} nayi bulk quote requests aayi '
                            'hain — card par tap karke dekho, NAYA badge hat jayega',
                  ),
                ],
                Expanded(
                  child: state.quotes.isEmpty
                      ? const EmptyState(
                          icon: Icons.request_quote_outlined,
                          title: 'Koi quote request nahi hai',
                          subtitle:
                              'Customer bulk quote bhejega to yahan dikhega.',
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.only(top: 16, bottom: 32),
                          itemCount: state.quotes.length,
                          itemBuilder: (BuildContext context, int i) {
                            final QuoteRequest q = state.quotes[i];
                            final bool pending = q.status == 'PENDING';
                            final bool isNew = state.isNewQuote(q.id);
                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              child: GestureDetector(
                                onTap: isNew
                                    ? () => state.markQuoteSeen(q.id)
                                    : null,
                                child: WhiteCard(
                                  backgroundColor: isNew
                                      ? const Color(0xFFEAF7EC)
                                      : Colors.white,
                                  borderColor: isNew
                                      ? AppColors.orange
                                      : AppColors.border,
                                  borderWidth: isNew ? 1.4 : 1,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Row(
                                        children: <Widget>[
                                          Container(
                                            width: 48,
                                            height: 48,
                                            decoration: BoxDecoration(
                                              color: categoryColor(q.category),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: Icon(
                                                categoryIcon(q.category),
                                                color: AppColors.primary),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: <Widget>[
                                                Text(
                                                  '${q.category} • ${q.quantity}',
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w800,
                                                    color: AppColors.textDark,
                                                  ),
                                                ),
                                                Text(
                                                  '${q.customerName} • ${q.site}',
                                                  style: const TextStyle(
                                                      fontSize: 12,
                                                      color:
                                                          AppColors.textGrey),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          ConstrainedBox(
                                            constraints: BoxConstraints(
                                                maxWidth:
                                                    MediaQuery.sizeOf(context)
                                                            .width *
                                                        0.38),
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              alignment: Alignment.centerRight,
                                              child: StatusChip(
                                                label: pending
                                                    ? 'Pending'
                                                    : 'Replied',
                                                background: pending
                                                    ? const Color(0xFFFFEFE0)
                                                    : const Color(0xFFE2F5E9),
                                                foreground: pending
                                                    ? AppColors.orange
                                                    : AppColors.green,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      Row(
                                        children: <Widget>[
                                          Expanded(
                                            child: Text(q.dateLabel,
                                                style: const TextStyle(
                                                    fontSize: 12,
                                                    color: AppColors.textGrey)),
                                          ),
                                          if (isNew) const NayaBadge(),
                                        ],
                                      ),
                                      if (q.notes.isNotEmpty) ...<Widget>[
                                        const SizedBox(height: 6),
                                        Text(q.notes,
                                            style: const TextStyle(
                                                color: AppColors.textDark)),
                                      ],
                                      if (!pending &&
                                          q.replyPrice != null) ...<Widget>[
                                        const SizedBox(height: 12),
                                        Container(
                                          padding: const EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                            color: AppColors.mintSoft,
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: Row(
                                            children: <Widget>[
                                              const Icon(
                                                  Icons.check_circle_outline,
                                                  color: AppColors.green,
                                                  size: 20),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  'Aapka quote: ${money(q.replyPrice!)}'
                                                  '${q.replyNote == null || q.replyNote!.isEmpty ? '' : ' • ${q.replyNote}'}',
                                                  style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color:
                                                          AppColors.textDark),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                      if (pending) ...<Widget>[
                                        const SizedBox(height: 14),
                                        ElevatedButton(
                                          onPressed: () =>
                                              _replyDialog(context, q),
                                          style: ElevatedButton.styleFrom(
                                            minimumSize:
                                                const Size.fromHeight(46),
                                          ),
                                          child: const Text(
                                            'Price ke saath Reply Karo',
                                            textAlign: TextAlign.center,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _replyDialog(BuildContext context, QuoteRequest quote) async {
    final TextEditingController price = TextEditingController();
    final TextEditingController note = TextEditingController();
    final GlobalKey<FormState> formKey = GlobalKey<FormState>();
    final bool? sent = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text('${quote.category} • ${quote.quantity}'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextFormField(
                controller: price,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Total price (₹) *',
                  hintText: '72000',
                ),
                validator: (String? v) {
                  final double? parsed = double.tryParse(v?.trim() ?? '');
                  if (parsed == null || parsed <= 0) {
                    return 'Sahi price daalo';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: note,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Note (delivery, brand, etc.)',
                  hintText: 'Delivery ke saath, 2 din mein pahunch jayega',
                ),
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.of(dialogContext).pop(true);
              }
            },
            style: ElevatedButton.styleFrom(minimumSize: const Size(110, 44)),
            child: const Text('Reply Bhejo'),
          ),
        ],
      ),
    );
    if (sent == true) {
      final bool synced = await state.replyQuote(
        quote,
        double.tryParse(price.text.trim()) ?? 0,
        note.text.trim(),
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(synced
              ? 'Quote reply backend par bhej diya gaya'
              : 'Quote reply demo mein save hua (backend par nahi gaya)'),
        ),
      );
    }
  }
}

// ---------------- Expert Services ----------------

IconData serviceIcon(String name) {
  final String n = name.toLowerCase();
  if (n.contains('plumb')) return Icons.plumbing_outlined;
  if (n.contains('electric')) return Icons.electrical_services_outlined;
  if (n.contains('paint')) return Icons.format_paint_outlined;
  if (n.contains('carpent')) return Icons.handyman_outlined;
  if (n.contains('mason') || n.contains('mistri')) {
    return Icons.construction_outlined;
  }
  if (n.contains('tile')) return Icons.grid_view_outlined;
  return Icons.engineering_outlined;
}

class ServicesScreen extends StatelessWidget {
  final SupplierState state;
  const ServicesScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (BuildContext context, Widget? _) {
        final int pending = state.pendingServicesCount;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Expert Service Bookings'),
            actions: <Widget>[
              IconButton(
                icon: const Icon(Icons.refresh),
                tooltip: 'Bookings refresh karo',
                onPressed: () => state.loadRemote(),
              ),
            ],
          ),
          body: ResponsiveBody(
            maxWidth: 900,
            child: state.serviceBookings.isEmpty
                ? const EmptyState(
                    icon: Icons.handyman_outlined,
                    title: 'Koi service booking nahi hai',
                    subtitle:
                        'Plumber/electrician ki booking aate hi yahan dikhegi.',
                  )
                : ListView(
                    padding: const EdgeInsets.only(top: 16, bottom: 32),
                    children: <Widget>[
                      if (!state.servicesLive) ...<Widget>[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF3E0),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'DEMO bookings — backend mein supplier ko service '
                            'bookings ka access abhi nahi hai, isliye ye list '
                            'demo hai. Backend mein access khulte hi asli '
                            'bookings yahan aayengi.',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF8A4B00),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      if (state.unseenServicesCount > 0)
                        NewItemsHint(
                          text: state.unseenServicesCount == 1
                              ? '1 nayi service booking aayi hai — card par tap '
                                  'karke dekho, NAYA badge hat jayega'
                              : '${state.unseenServicesCount} nayi service bookings aayi '
                                  'hain — card par tap karke dekho, NAYA badge hat jayega',
                        ),
                      Text(
                        pending > 0
                            ? '$pending nayi booking confirm karni hai'
                            : 'Saari bookings confirm ho gayi hain',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 14),
                      ...state.serviceBookings
                          .map((ServiceBooking b) => _bookingCard(context, b)),
                    ],
                  ),
          ),
        );
      },
    );
  }

  Widget _bookingCard(BuildContext context, ServiceBooking b) {
    final bool pending = b.status == 'PENDING';
    final bool confirmed = b.status == 'CONFIRMED';
    final bool isNew = state.isNewService(b.id);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        onTap: isNew ? () => state.markServiceSeen(b.id) : null,
        child: WhiteCard(
          backgroundColor: isNew ? const Color(0xFFEAF7EC) : Colors.white,
          borderColor: isNew ? AppColors.orange : AppColors.border,
          borderWidth: isNew ? 1.4 : 1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFEFE0),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(serviceIcon(b.serviceName),
                        color: AppColors.orange, size: 27),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          b.serviceName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            color: AppColors.textDark,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          '${b.customerName} • +91 ${b.customerPhone}',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textGrey),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                        maxWidth: MediaQuery.sizeOf(context).width * 0.40),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: <Widget>[
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(
                            money(b.price),
                            maxLines: 1,
                            softWrap: false,
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              color: AppColors.primary,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: StatusChip(
                            label: b.statusLabel,
                            background: pending
                                ? const Color(0xFFFFEFE0)
                                : b.status == 'COMPLETED'
                                    ? const Color(0xFFE2F5E9)
                                    : AppColors.mintSoft,
                            foreground: pending
                                ? AppColors.orange
                                : b.status == 'COMPLETED'
                                    ? AppColors.green
                                    : AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 14,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(Icons.event_outlined,
                          size: 16, color: AppColors.textGrey),
                      const SizedBox(width: 5),
                      ConstrainedBox(
                        constraints: BoxConstraints(
                            maxWidth: MediaQuery.sizeOf(context).width * 0.42),
                        child: Text(b.dateLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 13, color: AppColors.textGrey)),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(Icons.location_on_outlined,
                          size: 16, color: AppColors.orange),
                      const SizedBox(width: 5),
                      ConstrainedBox(
                        constraints: BoxConstraints(
                            maxWidth: MediaQuery.sizeOf(context).width * 0.52),
                        child: Text(
                          b.address,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 13, color: AppColors.textGrey),
                        ),
                      ),
                    ],
                  ),
                  if (b.distanceKm != null)
                    DistanceChip(
                        label: '${b.distanceKm!.toStringAsFixed(1)} km door'),
                  if (isNew) const NayaBadge(),
                ],
              ),
              if (b.notes.isNotEmpty) ...<Widget>[
                const SizedBox(height: 8),
                Text(b.notes,
                    style: const TextStyle(color: AppColors.textDark)),
              ],
              if (pending || confirmed) ...<Widget>[
                const SizedBox(height: 14),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          final bool synced = await state.updateServiceStatus(
                              b, pending ? 'CONFIRMED' : 'COMPLETED');
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                (pending
                                        ? '${b.serviceName} booking confirm ho gayi'
                                        : '${b.serviceName} kaam complete ho gaya') +
                                    (synced ? '' : ' (demo)'),
                              ),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size.fromHeight(46),
                        ),
                        child: Text(
                          pending ? 'Booking Confirm Karo' : 'Kaam Complete',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                    if (pending) ...<Widget>[
                      const SizedBox(width: 10),
                      OutlinedButton(
                        onPressed: () async {
                          final bool synced =
                              await state.updateServiceStatus(b, 'CANCELLED');
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                  'Booking cancel kar di gayi${synced ? '' : ' (demo)'}'),
                            ),
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(84, 46),
                          foregroundColor: Colors.red,
                        ),
                        child: const Text('Cancel'),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------- Shop Profile ----------------

class ShopProfileScreen extends StatelessWidget {
  final SupplierState state;
  final VoidCallback onOpenEarnings;
  final VoidCallback onOpenServices;
  final VoidCallback onLogout;
  const ShopProfileScreen({
    super.key,
    required this.state,
    required this.onOpenEarnings,
    required this.onOpenServices,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (BuildContext context, Widget? _) {
        return Scaffold(
          appBar: AppBar(title: const Text('Shop Profile')),
          body: ResponsiveBody(
            maxWidth: 760,
            child: ListView(
              padding: const EdgeInsets.only(top: 16, bottom: 32),
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: AppColors.freshGradient,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          const Icon(Icons.storefront,
                              color: Colors.white, size: 34),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  state.shopName,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 21,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                Text(
                                  '${state.ownerName} • ${state.area}',
                                  style: const TextStyle(color: Colors.white70),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          ConstrainedBox(
                            constraints: BoxConstraints(
                                maxWidth:
                                    MediaQuery.sizeOf(context).width * 0.32),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: StatusChip(
                                label: 'Verified',
                                background: Color(0xFFFFEFE0),
                                foreground: AppColors.orange,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 18,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          ConstrainedBox(
                            constraints: BoxConstraints(
                                maxWidth:
                                    MediaQuery.sizeOf(context).width - 110),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  const Icon(Icons.star,
                                      color: AppColors.orange, size: 18),
                                  const SizedBox(width: 4),
                                  Text('${state.rating} rating',
                                      style:
                                          const TextStyle(color: Colors.white)),
                                ],
                              ),
                            ),
                          ),
                          ConstrainedBox(
                            constraints: BoxConstraints(
                                maxWidth:
                                    MediaQuery.sizeOf(context).width - 110),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  const Icon(Icons.phone_android_outlined,
                                      color: Colors.white70, size: 17),
                                  const SizedBox(width: 4),
                                  Text(
                                    state.phone.isEmpty
                                        ? 'Phone add karo'
                                        : '+91 ${state.phone}',
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                WhiteCard(
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              state.shopOpen
                                  ? 'Dukaan OPEN hai'
                                  : 'Dukaan CLOSED hai',
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                color: AppColors.textDark,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              state.shopOpen
                                  ? 'Customers aapko "Open now" mein dekh rahe hain'
                                  : 'Customers ko dukaan band dikh rahi hai',
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.textGrey),
                            ),
                          ],
                        ),
                      ),
                      Transform.scale(
                        scale: 1.15,
                        child: Switch(
                          value: state.shopOpen,
                          activeThumbColor: AppColors.green,
                          onChanged: (bool v) async {
                            final bool synced = await state.setShopOpen(v);
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  v
                                      ? 'Dukaan open kar di gayi${synced ? '' : ' (demo)'}'
                                      : 'Dukaan band kar di gayi${synced ? '' : ' (demo)'}',
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SectionTitle(title: 'Manage'),
                _menuRow(
                  context,
                  Icons.edit_outlined,
                  'Shop details edit karo',
                  'Naam, owner, area, phone',
                  () => _editShop(context),
                ),
                _menuRow(
                  context,
                  Icons.payments_outlined,
                  'Earnings',
                  'Aaj ki aur total kamai dekho',
                  onOpenEarnings,
                ),
                _menuRow(
                  context,
                  Icons.handyman_outlined,
                  'Expert service bookings',
                  'Plumber, electrician, painter bookings',
                  onOpenServices,
                ),
                _menuRow(
                  context,
                  Icons.notifications_none,
                  'Notifications',
                  'Naye order aur quote alerts',
                  () => _infoDialog(context, 'Notifications',
                      'Naya order ya quote aane par aapko alert milega.'),
                ),
                _menuRow(
                  context,
                  Icons.help_outline,
                  'Help & support',
                  'Splyzo team se sampark',
                  () => _infoDialog(context, 'Help & support',
                      'Koi dikkat ho to Splyzo support se sampark karein.'),
                ),
                _menuRow(
                  context,
                  Icons.dns_outlined,
                  'Backend Server Setting',
                  state.usingDemoData
                      ? 'DEMO MODE • ${state.api.baseUrl}'
                      : 'Live connected • ${state.api.baseUrl}',
                  () => showBackendSettings(context, state),
                ),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed: onLogout,
                  icon: const Icon(Icons.logout, color: Colors.red),
                  label:
                      const Text('Logout', style: TextStyle(color: Colors.red)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _menuRow(BuildContext context, IconData icon, String title,
      String subtitle, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: <Widget>[
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.mintSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppColors.primary, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(title,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark)),
                  Text(subtitle,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textGrey)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textGrey),
          ],
        ),
      ),
    );
  }

  Future<void> _editShop(BuildContext context) async {
    final TextEditingController shop =
        TextEditingController(text: state.shopName);
    final TextEditingController owner =
        TextEditingController(text: state.ownerName);
    final TextEditingController area = TextEditingController(text: state.area);
    final TextEditingController phone =
        TextEditingController(text: state.phone);
    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Shop details'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: shop,
                decoration: const InputDecoration(labelText: 'Dukaan ka naam'),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: owner,
                decoration: const InputDecoration(labelText: 'Owner ka naam'),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: area,
                decoration: const InputDecoration(labelText: 'Area'),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: phone,
                keyboardType: TextInputType.phone,
                maxLength: 10,
                decoration: const InputDecoration(
                  labelText: 'Mobile number',
                  prefixText: '+91 ',
                  counterText: '',
                ),
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(minimumSize: const Size(90, 44)),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved == true) {
      state.updateShop(
        shop: shop.text,
        owner: owner.text,
        areaName: area.text,
        phoneNumber: phone.text,
      );
    }
  }

  Future<void> _infoDialog(BuildContext context, String title, String message) {
    return showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: <Widget>[
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            style: ElevatedButton.styleFrom(minimumSize: const Size(90, 44)),
            child: const Text('Theek hai'),
          ),
        ],
      ),
    );
  }
}
