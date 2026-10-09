import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../dashboard/presentation/widgets/dashboard_metric_card.dart';

class ExpenseSummarySection extends StatelessWidget {
  final num totalExpense;
  final num totalIncome;
  final num netProfit;
  final num profitMargin;

  const ExpenseSummarySection({
    super.key,
    required this.totalExpense,
    required this.totalIncome,
    required this.netProfit,
    required this.profitMargin,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Financial Overview',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                'Current Period',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary.withValues(alpha: 0.8),
                ),
              ),
            ],
          ),

          const SizedBox(height: 7),

          DashboardMetricCard(
            title: 'Total Income',
            value: totalIncome,
            subtitle: 'Current Period',
            icon: Icons.arrow_downward_rounded,
            themeColor: Colors.green,
            compact: true,
            onTap: () {},
          ),

          const SizedBox(height: 6),

          DashboardMetricCard(
            title: 'Total Expenses',
            value: totalExpense,
            subtitle: 'Current Period',
            icon: Icons.arrow_upward_rounded,
            themeColor: Colors.red,
            compact: true,
            onTap: () {},
          ),

          const SizedBox(height: 6),

          DashboardMetricCard(
            title: 'Net Profit',
            value: netProfit,
            subtitle: 'Margin: ${profitMargin.toStringAsFixed(2)}%',
            icon: Icons.account_balance_wallet_rounded,
            themeColor: AppColors.primary,
            compact: true,
            onTap: () {},
          ),
        ],
      ),
    );
  }
}
