import 'package:flutter/material.dart';

import 'api_service.dart';
import 'app_state.dart';
import 'theme.dart';

/// Responsive wrapper: phone full width, tablet par max width center.
class ResponsiveBody extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  const ResponsiveBody({super.key, required this.child, this.maxWidth = 1100});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double pad = constraints.maxWidth >= 900
            ? 32
            : constraints.maxWidth >= 600
                ? 24
                : 16;
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: pad),
              child: child,
            ),
          ),
        );
      },
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  const SectionTitle({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 12),
      child: Row(
        children: <Widget>[
          Container(
            width: 4,
            height: 18,
            decoration: BoxDecoration(
              color: AppColors.orange,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
          ),
          if (actionLabel != null)
            ConstrainedBox(
              constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * 0.42),
              child: TextButton(
                onPressed: onAction,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    actionLabel!,
                    maxLines: 1,
                    softWrap: false,
                    style: const TextStyle(
                      color: AppColors.orange,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: loading ? null : onPressed,
      child: loading
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: Colors.white,
              ),
            )
          : Text(label, textAlign: TextAlign.center),
    );
  }
}

IconData categoryIcon(String name) {
  final String n = name.toLowerCase();
  if (n.contains('cement')) return Icons.inventory_2_outlined;
  if (n.contains('brick')) return Icons.view_module_outlined;
  if (n.contains('steel')) return Icons.horizontal_rule;
  if (n.contains('sand')) return Icons.landscape_outlined;
  if (n.contains('paint')) return Icons.format_paint_outlined;
  if (n.contains('electric')) return Icons.electrical_services_outlined;
  if (n.contains('plumb')) return Icons.plumbing_outlined;
  if (n.contains('tile')) return Icons.grid_view_outlined;
  return Icons.category_outlined;
}

Color categoryColor(String name) {
  final String n = name.toLowerCase();
  if (n.contains('cement')) return const Color(0xFFFFF3D6);
  if (n.contains('brick')) return const Color(0xFFFFE8E0);
  if (n.contains('steel')) return const Color(0xFFE3F5E5);
  if (n.contains('sand')) return const Color(0xFFFFEFD9);
  if (n.contains('paint')) return const Color(0xFFEAF7EC);
  if (n.contains('electric')) return const Color(0xFFFFF0E0);
  if (n.contains('plumb')) return const Color(0xFFE3F5E5);
  if (n.contains('tile')) return const Color(0xFFFDECEC);
  return AppColors.mintSoft;
}

/// Chip/badge ka content chhoti width par kata/overflow na ho:
/// screen width se zyada bada ho to poora chip scale-down ho jata hai.
Widget shrinkChip(BuildContext context, Widget child) {
  final double maxW = MediaQuery.sizeOf(context).width - 72;
  return ConstrainedBox(
    constraints: BoxConstraints(maxWidth: maxW > 120 ? maxW : 120),
    child: FittedBox(fit: BoxFit.scaleDown, child: child),
  );
}

class StatusChip extends StatelessWidget {
  final String label;
  final Color background;
  final Color foreground;
  const StatusChip({
    super.key,
    required this.label,
    this.background = const Color(0xFFFFEFE0),
    this.foreground = AppColors.orange,
  });

  factory StatusChip.forOrderStatus(String status, String label) {
    switch (status) {
      case 'DELIVERED':
        return StatusChip(
          label: label,
          background: const Color(0xFFE2F5E9),
          foreground: AppColors.green,
        );
      case 'CANCELLED':
        return StatusChip(
          label: label,
          background: const Color(0xFFFBE7E7),
          foreground: Colors.red,
        );
      case 'PLACED':
        return StatusChip(
          label: label,
          background: const Color(0xFFFFEFE0),
          foreground: AppColors.orange,
        );
      default:
        return StatusChip(
          label: label,
          background: AppColors.mintSoft,
          foreground: AppColors.primary,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: shrinkChip(
        context,
        Text(
          label,
          maxLines: 1,
          softWrap: false,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: foreground,
          ),
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      child: Column(
        children: <Widget>[
          Icon(icon, size: 64, color: AppColors.textGrey),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textGrey),
          ),
        ],
      ),
    );
  }
}

class WhiteCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  /// Naye (unseen) item ki highlight ke liye halka hara background
  /// aur orange kinara; aam card safed rehta hai.
  final Color backgroundColor;
  final Color borderColor;
  final double borderWidth;
  const WhiteCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.backgroundColor = Colors.white,
    this.borderColor = AppColors.border,
    this.borderWidth = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor, width: borderWidth),
      ),
      child: child,
    );
  }
}

/// Naye aaye item par lagne wala chhota orange "NAYA" badge.
/// Card par tap karte hi hat jata hai.
class NayaBadge extends StatelessWidget {
  const NayaBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.orange,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.fiber_new, size: 14, color: Colors.white),
          SizedBox(width: 3),
          Text(
            'NAYA',
            maxLines: 1,
            softWrap: false,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

/// List ke upar ki patti jab naye item pade hon, jaise
/// "2 naye order aaye hain — card par tap karke dekho".
class NewItemsHint extends StatelessWidget {
  final String text;
  const NewItemsHint({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.accentSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.orange, width: 0.8),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.notifications_active_outlined,
              color: AppColors.orange, size: 19),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Product ki real photo; URL khaali ho ya load fail ho to category icon.
class ProductImage extends StatelessWidget {
  final String imageUrl;
  final String category;
  final double size;
  final double radius;
  const ProductImage({
    super.key,
    required this.imageUrl,
    required this.category,
    this.size = 64,
    this.radius = 14,
  });

  @override
  Widget build(BuildContext context) {
    final Widget fallback = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: categoryColor(category),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Icon(categoryIcon(category),
          color: AppColors.primary, size: size * 0.45),
    );
    if (imageUrl.trim().isEmpty) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.network(
        imageUrl,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (BuildContext context, Object error, StackTrace? _) =>
            fallback,
        loadingBuilder:
            (BuildContext context, Widget child, ImageChunkEvent? progress) =>
                progress == null ? child : fallback,
      ),
    );
  }
}

/// Delivery type badge: Express 30 min (orange) / Standard (green) /
/// Scheduled date ke saath (green).
class DeliveryBadge extends StatelessWidget {
  final String deliveryType;
  final String label;
  const DeliveryBadge({
    super.key,
    required this.deliveryType,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final String type = deliveryType.toUpperCase();
    final Color bg;
    final Color fg;
    final IconData icon;
    if (type == 'EXPRESS') {
      bg = const Color(0xFFFFEFE0);
      fg = AppColors.orange;
      icon = Icons.bolt;
    } else if (type == 'SCHEDULED') {
      bg = const Color(0xFFE2F5E9);
      fg = AppColors.green;
      icon = Icons.event_outlined;
    } else {
      bg = AppColors.mintSoft;
      fg = AppColors.primary;
      icon = Icons.local_shipping_outlined;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: shrinkChip(
        context,
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 4),
            Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w800, color: fg),
            ),
          ],
        ),
      ),
    );
  }
}

/// Customer ki doori chip, jaise "1.2 km door".
class DistanceChip extends StatelessWidget {
  final String label;
  const DistanceChip({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    if (label.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF8EE),
        borderRadius: BorderRadius.circular(12),
      ),
      child: shrinkChip(
        context,
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.place_outlined,
                size: 14, color: AppColors.primary),
            const SizedBox(width: 3),
            Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Upar dikhne wala saaf DEMO MODE banner — jab backend connect nahi
/// hai. Demo data kabhi chhup kar asli jaisa nahi dikhna chahiye.
class DemoModeBanner extends StatelessWidget {
  final SupplierState state;
  const DemoModeBanner({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFFFF3E0),
      child: InkWell(
        onTap: () => showBackendSettings(context, state),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            children: <Widget>[
              const Icon(Icons.cloud_off_outlined,
                  color: AppColors.orange, size: 19),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'DEMO MODE — backend connect nahi hai, demo data dikh raha hai. '
                  'Backend jodne ke liye yahan tap karo.',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF8A4B00),
                  ),
                ),
              ),
              const Icon(Icons.settings_outlined,
                  color: AppColors.orange, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

/// Backend ka IP/URL daalne ki sheet. Phone se computer par chale
/// backend ko jodne ke liye: dono same Wi-Fi par, sirf computer ka IP
/// daalo (jaise 192.168.1.10), port aur /api/v1 app khud jod degi.
/// Address phone par save rehta hai.
Future<void> showBackendSettings(
    BuildContext context, SupplierState state) async {
  final TextEditingController controller =
      TextEditingController(text: state.api.baseUrl);
  String status = state.backendConnected
      ? 'Backend connected hai (live data aa raha hai)'
      : 'Abhi demo mode hai — backend connect nahi hua';
  bool busy = false;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (BuildContext sheetContext) {
      return StatefulBuilder(
        builder: (BuildContext context, StateSetter setSheetState) {
          Future<void> test({required bool save}) async {
            final String input = controller.text.trim();
            if (input.isEmpty) {
              setSheetState(() => status = 'Pehle IP ya URL daalo');
              return;
            }
            setSheetState(() {
              busy = true;
              status = 'Backend se connect karke dekh rahe hain...';
            });
            final bool ok;
            if (save) {
              ok = await state.setBackendUrl(input);
            } else {
              final String old = state.api.baseUrl;
              state.api.baseUrl = ApiService.normalizeBaseUrl(input);
              ok = await state.testBackend();
              state.api.baseUrl = old;
            }
            if (!context.mounted) return;
            setSheetState(() {
              busy = false;
              status = ok
                  ? 'Backend connect ho gaya! ${save ? 'Address save kar liya.' : 'Save karne ke liye neeche wala button dabao.'}'
                  : 'Connect nahi hua. Computer par backend chalu hai? '
                      'Phone aur computer same Wi-Fi par hain? IP sahi hai?';
            });
          }

          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(context).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Row(
                    children: <Widget>[
                      Icon(Icons.dns_outlined, color: AppColors.primary),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Backend Server Setting',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Phone se computer wale backend ko jodne ke liye dono ko '
                    'same Wi-Fi par rakho, computer par backend chalu karo, '
                    'aur yahan computer ka IP daalo. Sirf IP kaafi hai '
                    '(jaise 192.168.1.10) — port 4000 aur /api/v1 app khud '
                    'jod degi. Address phone par save rahega.',
                    style: TextStyle(color: AppColors.textGrey, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: controller,
                    keyboardType: TextInputType.url,
                    autocorrect: false,
                    decoration: const InputDecoration(
                      labelText: 'Backend IP / URL',
                      hintText: '192.168.1.10',
                      prefixIcon: Icon(Icons.lan_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.mintSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      status,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: busy ? null : () => test(save: false),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(50),
                          ),
                          child: const Text('Test Connection'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: busy ? null : () => test(save: true),
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size.fromHeight(50),
                          ),
                          child: Text(busy ? 'Wait...' : 'Save Karo'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
  controller.dispose();
}
