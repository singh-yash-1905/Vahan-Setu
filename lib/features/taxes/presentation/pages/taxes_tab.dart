import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:open_filex/open_filex.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:vahan_setu/features/dashboard/presentation/widgets/admin_app_drawer.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fleet_page_header.dart';
import '../bloc/tax_bloc.dart';
import '../bloc/tax_event.dart';
import '../bloc/tax_state.dart';
import '../widgets/tax_summary_row.dart';
import '../widgets/tax_filter_selector.dart';
import '../widgets/tax_card_item.dart';

class TaxesTab extends StatefulWidget {
  final int initialFilterIndex;

  const TaxesTab({super.key, this.initialFilterIndex = 0});

  @override
  State<TaxesTab> createState() => _TaxesTabState();
}

class _TaxesTabState extends State<TaxesTab> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  late int _selectedFilterIndex;

  final List<String> _filters = ['All Taxes', 'Due Soon', 'Overdue', 'Expired'];

  @override
  void initState() {
    super.initState();

    _selectedFilterIndex = widget.initialFilterIndex;

    _fetchDataForIndex(_selectedFilterIndex);
  }

  void _fetchDataForIndex(int index) {
    final bloc = context.read<TaxBloc>();

    switch (index) {
      case 0:
        bloc.add(FetchFleetTaxes());
        break;

      case 1:
        bloc.add(FetchDueSoonTaxes());
        break;

      case 2:
        bloc.add(FetchOverdueTaxes());
        break;

      case 3:
        bloc.add(FetchExpiredTaxes());
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.background,
      drawer: const AdminAppDrawer(currentIndex: 3, isRoot: false),
      body: BlocConsumer<TaxBloc, TaxState>(
        listener: (context, state) async {
          // -----------------------------------------
          // TAX EXPORT
          // -----------------------------------------
          if (state is TaxExportSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Tax report saved! Opening...')),
            );

            try {
              await OpenFilex.open(state.downloadUrl);
            } catch (_) {}

            _fetchDataForIndex(_selectedFilterIndex);
          }
          // -----------------------------------------
          // TAX RECEIPT
          // -----------------------------------------
          else if (state is TaxReceiptReady) {
            final uri = Uri.parse(state.url);

            try {
              if (await canLaunchUrl(uri)) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              } else {
                if (!context.mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Could not open tax receipt.'),
                    backgroundColor: AppColors.error,
                  ),
                );
              }
            } catch (_) {
              if (!context.mounted) return;

              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Could not open tax receipt.'),
                  backgroundColor: AppColors.error,
                ),
              );
            }
          }
          // -----------------------------------------
          // TAX ERROR
          // -----------------------------------------
          else if (state is TaxError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppColors.error,
              ),
            );
          }
        },

        buildWhen: (previous, current) =>
            current is! TaxExportSuccess && current is! TaxReceiptReady,

        builder: (context, state) {
          if (state is TaxLoading) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.accent),
            );
          }

          if (state is TaxListLoaded) {
            final taxes = state.taxes;

            final num totalTaxAmount = taxes.fold<num>(
              0,
              (sum, item) => sum + item.amount,
            );

            return Column(
              children: [
                // -----------------------------------------
                // HEADER - FIXED
                // -----------------------------------------
                FleetPageHeader(
                  title: 'Fleet Taxes',
                  subtitle: 'Manage your fleet taxes',
                  onMenuTap: () {
                    _scaffoldKey.currentState?.openDrawer();
                  },
                  onRefresh: () {
                    _fetchDataForIndex(_selectedFilterIndex);
                  },
                  actions: [
                    IconButton(
                      icon: const Icon(
                        Icons.download_rounded,
                        color: AppColors.textLight,
                      ),
                      tooltip: 'Export Taxes',
                      onPressed: () {
                        context.read<TaxBloc>().add(ExportTaxesEvent());
                      },
                    ),
                  ],
                ),

                // -----------------------------------------
                // SUMMARY - FIXED
                // -----------------------------------------
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: TaxSummaryRow(
                    totalAmount: totalTaxAmount,
                    recordCount: taxes.length,
                    filterName: _filters[_selectedFilterIndex],
                  ),
                ),

                // -----------------------------------------
                // FILTERS - FIXED
                // -----------------------------------------
                TaxFilterSelector(
                  filters: _filters,
                  selectedIndex: _selectedFilterIndex,
                  onSelected: (index) {
                    setState(() {
                      _selectedFilterIndex = index;
                    });

                    _fetchDataForIndex(index);
                  },
                ),

                // -----------------------------------------
                // TAX LIST - SCROLLABLE
                // -----------------------------------------
                Expanded(
                  child: RefreshIndicator(
                    color: AppColors.accent,
                    onRefresh: () async {
                      _fetchDataForIndex(_selectedFilterIndex);
                    },
                    child: taxes.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: [
                              SizedBox(
                                height: 300,
                                child: Center(
                                  child: Text(
                                    'No ${_filters[_selectedFilterIndex].toLowerCase()} found.',
                                    style: const TextStyle(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          )
                        : ListView.builder(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.all(16.0),
                            itemCount: taxes.length,
                            itemBuilder: (context, index) {
                              return TaxCardItem(tax: taxes[index]);
                            },
                          ),
                  ),
                ),
              ],
            );
          }

          return const Center(
            child: Text(
              'Initializing...',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          );
        },
      ),
    );
  }
}
