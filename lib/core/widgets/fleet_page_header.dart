import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class FleetPageHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback? onRefresh;
  final VoidCallback? onMenuTap;
  final List<Widget>? actions;

  const FleetPageHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.onRefresh,
    this.onMenuTap,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      decoration: BoxDecoration(
        color: AppColors.primaryDark,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(22)),
      ),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            if (onMenuTap != null) ...[
              Material(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(11),
                child: InkWell(
                  onTap: onMenuTap,
                  borderRadius: BorderRadius.circular(11),
                  child: const Padding(
                    padding: EdgeInsets.all(9),
                    child: Icon(
                      Icons.menu_rounded,
                      size: 20,
                      color: AppColors.textLight,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
            ],

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textLight,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textLight.withValues(alpha: 0.65),
                    ),
                  ),
                ],
              ),
            ),

            if (actions != null && actions!.isNotEmpty) ...[
              ...actions!,
              const SizedBox(width: 8),
            ],

            if (onRefresh != null)
              Material(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(11),
                child: InkWell(
                  onTap: onRefresh,
                  borderRadius: BorderRadius.circular(11),
                  child: const Padding(
                    padding: EdgeInsets.all(9),
                    child: Icon(
                      Icons.refresh_rounded,
                      size: 20,
                      color: AppColors.textLight,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
