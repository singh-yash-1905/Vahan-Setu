import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:open_filex/open_filex.dart';
import 'package:vahan_setu/features/dashboard/presentation/widgets/admin_app_drawer.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fleet_page_header.dart';
import '../bloc/expense_bloc.dart';
import '../bloc/expense_event.dart';
import '../bloc/expense_state.dart';
import '../widgets/expense_card_item.dart';
import '../widgets/expense_category_selector.dart';
import '../widgets/expense_summary_section.dart';

class ExpensesTab extends StatefulWidget {
  final VoidCallback? onMenuTap;

  const ExpensesTab({super.key, this.onMenuTap});

  @override
  State<ExpensesTab> createState() => _ExpensesTabState();
}

class _ExpensesTabState extends State<ExpensesTab> {
  String? _selectedCategory;

  final List<String> _categories = [
    'All',
    'tyre',
    'battery',
    'maintenance',
    'salary',
    'khuraki',
    'toll',
    'road_tax',
    'others',
  ];

  @override
  void initState() {
    super.initState();
    context.read<ExpenseBloc>().add(FetchExpenses());
  }

  void _filterByCategory(String category) {
    setState(() {
      _selectedCategory = category == 'All' ? null : category;
    });

    context.read<ExpenseBloc>().add(FetchExpenses(category: _selectedCategory));
  }

  void _refreshExpenses() {
    context.read<ExpenseBloc>().add(FetchExpenses(category: _selectedCategory));
  }

  void _exportFinancials() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Generating Financial Report...'),
        backgroundColor: AppColors.accent,
        duration: Duration(seconds: 2),
      ),
    );

    context.read<ExpenseBloc>().add(ExportFinancialsEvent());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: const AdminAppDrawer(currentIndex: 2, isRoot: false),
      body: BlocListener<ExpenseBloc, ExpenseState>(
        listener: (context, state) async {
          if (state is ExpenseExportSuccess) {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();

            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Export successful. Opening file...'),
                backgroundColor: AppColors.success,
              ),
            );

            try {
              await OpenFilex.open(state.downloadUrl);
            } catch (_) {}

            if (context.mounted) {
              _refreshExpenses();
            }
          } else if (state is ExpenseError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppColors.error,
              ),
            );
          }
        },
        child: Column(
          children: [
            FleetPageHeader(
              title: 'Financials & Log Book',
              subtitle: 'Manage your fleet financials',
              onMenuTap: widget.onMenuTap,
              onRefresh: _refreshExpenses,
              actions: [
                Material(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(11),
                  child: InkWell(
                    onTap: _exportFinancials,
                    borderRadius: BorderRadius.circular(11),
                    child: const Padding(
                      padding: EdgeInsets.all(9),
                      child: Icon(
                        Icons.download_rounded,
                        size: 20,
                        color: AppColors.textLight,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            BlocBuilder<ExpenseBloc, ExpenseState>(
              buildWhen: (previous, current) =>
                  current is ExpensesLoaded || current is ExpenseLoading,
              builder: (context, state) {
                num totalExpense = 0;
                num totalIncome = 0;
                num netProfit = 0;
                num profitMargin = 0;

                if (state is ExpensesLoaded) {
                  totalExpense = state.summary.totalExpenditure;
                  totalIncome = state.summary.totalIncome;
                  netProfit = state.summary.netProfit;
                  profitMargin = state.summary.profitMarginPercent;
                }

                return ExpenseSummarySection(
                  totalExpense: totalExpense,
                  totalIncome: totalIncome,
                  netProfit: netProfit,
                  profitMargin: profitMargin,
                );
              },
            ),

            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4.0),
              child: ExpenseCategorySelector(
                categories: _categories,
                selectedCategory: _selectedCategory,
                onSelected: _filterByCategory,
              ),
            ),

            Expanded(
              child: RefreshIndicator(
                color: AppColors.accent,
                onRefresh: () async => _refreshExpenses(),
                child: BlocBuilder<ExpenseBloc, ExpenseState>(
                  builder: (context, state) {
                    if (state is ExpenseLoading) {
                      return ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: const [
                          SizedBox(
                            height: 300,
                            child: Center(
                              child: CircularProgressIndicator(
                                color: AppColors.accent,
                              ),
                            ),
                          ),
                        ],
                      );
                    }

                    if (state is ExpensesLoaded) {
                      final expenses = state.expenses;

                      if (expenses.isEmpty) {
                        return ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: const [
                            SizedBox(
                              height: 300,
                              child: Center(
                                child: Text(
                                  'No Expenses Found',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      }

                      return ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                        itemCount: expenses.length,
                        itemBuilder: (context, index) {
                          return ExpenseCardItem(expense: expenses[index]);
                        },
                      );
                    }

                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(
                          height: 300,
                          child: Center(
                            child: Text(
                              'Initializing...',
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
