import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:open_filex/open_filex.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fleet_page_header.dart';
import '../../../dashboard/presentation/widgets/admin_app_drawer.dart';
import '../bloc/tanker_report_bloc.dart';
import '../bloc/tanker_report_event.dart';
import '../bloc/tanker_report_state.dart';
import '../widgets/tanker_report_card_item.dart';
import '../widgets/tanker_summary_row.dart';

class TankerReportsTab extends StatefulWidget {
  const TankerReportsTab({super.key});

  @override
  State<TankerReportsTab> createState() => _TankerReportsTabState();
}

class _TankerReportsTabState extends State<TankerReportsTab> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();

    context.read<TankerReportBloc>().add(FetchTankerReports());
  }

  void _refreshReports() {
    context.read<TankerReportBloc>().add(FetchTankerReports());
  }

  void _exportReports() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Generating Excel Report...'),
        backgroundColor: AppColors.accent,
        duration: Duration(seconds: 2),
      ),
    );

    context.read<TankerReportBloc>().add(ExportTankerReportsEvent());
  }

  Widget _buildHeader() {
    return FleetPageHeader(
      title: 'Tanker Entries',
      subtitle: 'Manage tanker reports',
      onMenuTap: () {
        _scaffoldKey.currentState?.openDrawer();
      },
      onRefresh: _refreshReports,
      actions: [
        IconButton(
          icon: const Icon(Icons.download_rounded, color: AppColors.textLight),
          tooltip: 'Export to Excel',
          onPressed: _exportReports,
        ),
      ],
    );
  }

  Widget _buildLoadingView() {
    return Column(
      children: [
        _buildHeader(),
        const Expanded(
          child: Center(
            child: CircularProgressIndicator(color: AppColors.accent),
          ),
        ),
      ],
    );
  }

  Widget _buildErrorView(String message) {
    return Column(
      children: [
        _buildHeader(),
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 46,
                    color: AppColors.error,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Unable to load tanker reports',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton(
                    onPressed: _refreshReports,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.textLight,
                      elevation: 0,
                    ),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLoadedView(TankerReportsLoaded state) {
    final reports = state.reports;

    final num totalFreight = reports.fold<num>(
      0,
      (sum, item) => sum + item.freight,
    );

    final num totalHsd = reports.fold<num>(0, (sum, item) => sum + item.hsdLtr);

    return Column(
      children: [
        // -----------------------------------------
        // HEADER - FIXED
        // -----------------------------------------
        _buildHeader(),

        // -----------------------------------------
        // SUMMARY - FIXED
        // -----------------------------------------
        Padding(
          padding: const EdgeInsets.all(16),
          child: TankerSummaryRow(
            totalFreight: totalFreight,
            totalHsd: totalHsd,
            recordCount: reports.length,
          ),
        ),

        // -----------------------------------------
        // REPORT LIST - SCROLLABLE
        // -----------------------------------------
        Expanded(
          child: RefreshIndicator(
            color: AppColors.accent,
            onRefresh: () async {
              _refreshReports();
            },
            child: reports.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: const [
                      SizedBox(
                        height: 300,
                        child: Center(
                          child: Text(
                            'No tanker reports found.',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    itemCount: reports.length,
                    itemBuilder: (context, index) {
                      return TankerReportCardItem(report: reports[index]);
                    },
                  ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.background,
      drawer: const AdminAppDrawer(currentIndex: 5, isRoot: false),
      body: BlocConsumer<TankerReportBloc, TankerReportState>(
        listener: (context, state) async {
          if (state is TankerReportExportSuccess) {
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
              _refreshReports();
            }
          }

          if (state is TankerReportError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppColors.error,
              ),
            );
          }
        },
        buildWhen: (previous, current) {
          return current is! TankerReportExportSuccess;
        },
        builder: (context, state) {
          if (state is TankerReportLoading) {
            return _buildLoadingView();
          }

          if (state is TankerReportsLoaded) {
            return _buildLoadedView(state);
          }

          if (state is TankerReportError) {
            return _buildErrorView(state.message);
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }
}
