import 'package:flutter/material.dart';

import 'package:vahan_setu/features/dashboard/presentation/widgets/dashboard_metric_card.dart';

import '../../../../core/theme/app_colors.dart';

class TaxSummaryRow extends StatelessWidget {
  final num totalAmount;
  final int recordCount;
  final String filterName;

  const TaxSummaryRow({
    super.key,
    required this.totalAmount,
    required this.recordCount,
    required this.filterName,
  });

  Color _getThemeColor() {
    switch (filterName.toLowerCase()) {
      case 'due soon':
        return AppColors.warning;

      case 'overdue':
        return const Color.fromARGB(255, 245, 111, 45);

      case 'expired':
        return AppColors.error;

      case 'all taxes':
      default:
        return AppColors.success;
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeColor = _getThemeColor();

    return Column(
      children: [
        DashboardMetricCard(
          title: 'Total Amount (₹)',
          value: totalAmount,
          subtitle: filterName,
          icon: Icons.account_balance_wallet_rounded,
          themeColor: themeColor,
          compact: true,
          onTap: () {},
        ),

        const SizedBox(height: 6),

        DashboardMetricCard(
          title: 'Total Records',
          value: recordCount,
          subtitle: filterName,
          icon: Icons.receipt_long_rounded,
          themeColor: themeColor,
          compact: true,
          onTap: () {},
        ),
      ],
    );
  }
}
