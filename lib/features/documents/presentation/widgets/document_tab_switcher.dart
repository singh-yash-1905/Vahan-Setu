import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class DocumentTabSwitcher extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  const DocumentTabSwitcher({
    super.key,
    required this.selectedIndex,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.55)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: 0.035),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildItem(
              index: 0,
              title: 'Expiring Soon',
              icon: Icons.schedule_rounded,
              color: AppColors.warning,
            ),
            _buildItem(
              index: 1,
              title: 'Expired',
              icon: Icons.event_busy_rounded,
              color: AppColors.error,
            ),
            _buildItem(
              index: 2,
              title: 'Re-upload',
              icon: Icons.upload_file_rounded,
              color: AppColors.warning,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItem({
    required int index,
    required String title,
    required IconData icon,
    required Color color,
  }) {
    final bool selected = selectedIndex == index;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryDark : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              scale: selected ? 1.0 : 0.94,
              duration: const Duration(milliseconds: 220),
              child: Icon(
                icon,
                size: 17,
                color: selected ? color : AppColors.textSecondary,
              ),
            ),
            const SizedBox(width: 7),
            Text(
              title,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected ? AppColors.textLight : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
