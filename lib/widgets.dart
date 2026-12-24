import 'package:flutter/material.dart';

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
            TextButton(
              onPressed: onAction,
              child: Text(
                actionLabel!,
                style: const TextStyle(
                  color: AppColors.orange,
                  fontWeight: FontWeight.w700,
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
          : Text(label),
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
  if (n.contains('steel')) return const Color(0xFFE3ECF7);
  if (n.contains('sand')) return const Color(0xFFFFEFD9);
  if (n.contains('paint')) return const Color(0xFFE8F4FF);
  if (n.contains('electric')) return const Color(0xFFFFF0E0);
  if (n.contains('plumb')) return const Color(0xFFE6F0FA);
  if (n.contains('tile')) return const Color(0xFFFDECEC);
  return AppColors.lightBlue;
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
          background: AppColors.lightBlue,
          foreground: AppColors.navy,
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
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: foreground,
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
  const WhiteCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}
