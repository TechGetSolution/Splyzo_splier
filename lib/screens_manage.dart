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
      if (_filter == 'Active') {
        return o.status != 'DELIVERED' && o.status != 'CANCELLED';
      }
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
          appBar: AppBar(title: const Text('Orders')),
          body: ResponsiveBody(
            maxWidth: 900,
            child: ListView(
              padding: const EdgeInsets.only(top: 16, bottom: 32),
              children: <Widget>[
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <String>[
                    'All',
                    'New',
                    'Active',
                    'Delivered',
                    'Cancelled',
                  ].map((String f) {
                    return ChoiceChip(
                      label: Text(f),
                      selected: _filter == f,
                      onSelected: (_) => setState(() => _filter = f),
                      labelStyle: TextStyle(
                        color: _filter == f ? Colors.white : AppColors.navy,
                        fontWeight: FontWeight.w700,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                if (_filtered.isEmpty)
                  const EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'Is filter mein koi order nahi hai',
                    subtitle: 'Naya order aate hi yahan dikhega.',
                  )
                else
                  ..._filtered.map(
                      (SupplierOrder o) => _orderCard(context, o)),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _orderCard(BuildContext context, SupplierOrder order) {
    final SupplierState state = widget.state;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: WhiteCard(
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
                StatusChip.forOrderStatus(order.status, order.statusLabel),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              order.title,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 6),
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
                Text(
                  money(order.total),
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    color: AppColors.navy,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            if (order.nextStatus != null) ...<Widget>[
              const SizedBox(height: 14),
              Row(
                children: <Widget>[
                  Expanded(
                    child: SizedBox(
                      height: 46,
                      child: ElevatedButton(
                        onPressed: () async {
                          await state.advanceOrder(order);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                  'Order ${order.id}: ${order.statusLabel}'),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size.fromHeight(46),
                        ),
                        child: Text(order.nextActionLabel),
                      ),
                    ),
                  ),
                  if (order.status == 'PLACED') ...<Widget>[
                    const SizedBox(width: 10),
                    SizedBox(
                      height: 46,
                      child: OutlinedButton(
                        onPressed: () => _confirmCancel(context, order),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(96, 46),
                          foregroundColor: Colors.red,
                        ),
                        child: const Text('Reject'),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _confirmCancel(
      BuildContext context, SupplierOrder order) async {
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
      await widget.state.cancelOrder(order);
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
          appBar: AppBar(title: const Text('My Products')),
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
                    itemBuilder: (BuildContext context, int i) {
                      final SupplierProduct p = state.products[i];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: WhiteCard(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: <Widget>[
                              Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: categoryColor(p.category),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Icon(categoryIcon(p.category),
                                    color: AppColors.navy, size: 30),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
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
                                      '${p.category} • Stock: ${p.stock} ${p.unit}',
                                      style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textGrey),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${money(p.price)} / ${p.unit}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        color: AppColors.navy,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                children: <Widget>[
                                  Switch(
                                    value: p.inStock,
                                    activeThumbColor: AppColors.green,
                                    onChanged: (bool v) =>
                                        state.toggleStock(p, v),
                                  ),
                                  Text(
                                    p.inStock ? 'In stock' : 'Out',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: p.inStock
                                          ? AppColors.green
                                          : Colors.red,
                                    ),
                                  ),
                                ],
                              ),
                              IconButton(
                                onPressed: () =>
                                    _openProductForm(context, p),
                                icon: const Icon(Icons.edit_outlined,
                                    color: AppColors.navy),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        );
      },
    );
  }

  Future<void> _openProductForm(
      BuildContext context, SupplierProduct? existing) async {
    final bool isNew = existing == null;
    final TextEditingController name =
        TextEditingController(text: existing?.name ?? '');
    final TextEditingController price =
        TextEditingController(text: existing?.price.toString() ?? '');
    final TextEditingController unit =
        TextEditingController(text: existing?.unit ?? 'bag');
    final TextEditingController stock =
        TextEditingController(text: existing?.stock.toString() ?? '100');
    String category = existing?.category ?? supplierCategories.first;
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
                          color: AppColors.navy,
                        ),
                      ),
                      const SizedBox(height: 18),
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
                                  : AppColors.navy,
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
                      TextFormField(
                        controller: stock,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Stock quantity',
                          hintText: '500',
                        ),
                      ),
                      const SizedBox(height: 22),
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
      await state.deleteProduct(existing);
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
      product.category = category;
      product.price = double.tryParse(price.text.trim()) ?? 0;
      product.unit = unit.text.trim();
      product.stock = int.tryParse(stock.text.trim()) ?? 0;
      product.inStock = product.stock > 0;
      await state.saveProduct(product, isNew: isNew);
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
          appBar: AppBar(title: const Text('Bulk Quote Requests')),
          body: ResponsiveBody(
            maxWidth: 900,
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
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: WhiteCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: categoryColor(q.category),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(categoryIcon(q.category),
                                        color: AppColors.navy),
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
                                              color: AppColors.textGrey),
                                        ),
                                      ],
                                    ),
                                  ),
                                  StatusChip(
                                    label: pending ? 'Pending' : 'Replied',
                                    background: pending
                                        ? const Color(0xFFFFEFE0)
                                        : const Color(0xFFE2F5E9),
                                    foreground: pending
                                        ? AppColors.orange
                                        : AppColors.green,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(q.dateLabel,
                                  style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textGrey)),
                              if (q.notes.isNotEmpty) ...<Widget>[
                                const SizedBox(height: 6),
                                Text(q.notes,
                                    style: const TextStyle(
                                        color: AppColors.textDark)),
                              ],
                              if (!pending && q.replyPrice != null) ...<Widget>[
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.lightBlue,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    children: <Widget>[
                                      const Icon(Icons.check_circle_outline,
                                          color: AppColors.green, size: 20),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'Aapka quote: ${money(q.replyPrice!)}'
                                          '${q.replyNote == null || q.replyNote!.isEmpty ? '' : ' • ${q.replyNote}'}',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.textDark),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              if (pending) ...<Widget>[
                                const SizedBox(height: 14),
                                SizedBox(
                                  height: 46,
                                  child: ElevatedButton(
                                    onPressed: () =>
                                        _replyDialog(context, q),
                                    style: ElevatedButton.styleFrom(
                                      minimumSize:
                                          const Size.fromHeight(46),
                                    ),
                                    child: const Text('Price ke saath Reply Karo'),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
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
            style:
                ElevatedButton.styleFrom(minimumSize: const Size(110, 44)),
            child: const Text('Reply Bhejo'),
          ),
        ],
      ),
    );
    if (sent == true) {
      await state.replyQuote(
        quote,
        double.tryParse(price.text.trim()) ?? 0,
        note.text.trim(),
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Quote reply bhej diya gaya')),
      );
    }
  }
}

// ---------------- Shop Profile ----------------

class ShopProfileScreen extends StatelessWidget {
  final SupplierState state;
  final VoidCallback onOpenEarnings;
  final VoidCallback onLogout;
  const ShopProfileScreen({
    super.key,
    required this.state,
    required this.onOpenEarnings,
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
                    gradient: const LinearGradient(
                      colors: <Color>[AppColors.navyDark, Color(0xFF14509E)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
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
                                  style:
                                      const TextStyle(color: Colors.white70),
                                ),
                              ],
                            ),
                          ),
                          const StatusChip(
                            label: 'Verified',
                            background: Color(0xFFFFEFE0),
                            foreground: AppColors.orange,
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: <Widget>[
                          const Icon(Icons.star,
                              color: AppColors.orange, size: 18),
                          const SizedBox(width: 4),
                          Text('${state.rating} rating',
                              style: const TextStyle(color: Colors.white)),
                          const SizedBox(width: 18),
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
                            const Text(
                              'Dukaan open hai',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppColors.textDark,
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
                      Switch(
                        value: state.shopOpen,
                        activeThumbColor: AppColors.green,
                        onChanged: (bool v) => state.updateShop(open: v),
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
                  'Delivered orders se kamai dekho',
                  onOpenEarnings,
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
                  Icons.settings_outlined,
                  'Settings',
                  'Preferences and security',
                  () => _infoDialog(
                    context,
                    'Settings',
                    state.usingDemoData
                        ? 'App abhi demo data par chal rahi hai. Backend connect hone par live data aayega.'
                        : 'App live backend se connected hai.',
                  ),
                ),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed: onLogout,
                  icon: const Icon(Icons.logout, color: Colors.red),
                  label: const Text('Logout',
                      style: TextStyle(color: Colors.red)),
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
                color: AppColors.lightBlue,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppColors.navy, size: 22),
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
    final TextEditingController area =
        TextEditingController(text: state.area);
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
            style:
                ElevatedButton.styleFrom(minimumSize: const Size(90, 44)),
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

  Future<void> _infoDialog(
      BuildContext context, String title, String message) {
    return showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: <Widget>[
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            style:
                ElevatedButton.styleFrom(minimumSize: const Size(90, 44)),
            child: const Text('Theek hai'),
          ),
        ],
      ),
    );
  }
}
