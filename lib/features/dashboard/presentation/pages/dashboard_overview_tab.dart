import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vahan_setu/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:vahan_setu/features/dashboard/presentation/bloc/dashboard_event.dart';
import 'package:vahan_setu/features/dashboard/presentation/bloc/dashboard_state.dart';

// Import the Notification BLoC to trigger the compliance scan
import 'package:vahan_setu/features/notifications/presentation/bloc/notification_bloc.dart';
import 'package:vahan_setu/features/notifications/presentation/bloc/notification_event.dart';

import 'package:vahan_setu/features/dashboard/presentation/widgets/dashboard_document_summary.dart';
import 'package:vahan_setu/features/dashboard/presentation/widgets/dashboard_fleet_overview.dart';
import 'package:vahan_setu/features/dashboard/presentation/widgets/dashboard_tax_summary.dart';
import 'package:vahan_setu/features/dashboard/presentation/widgets/dashboard_operations_card.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fleet_page_header.dart';

class DashboardOverviewTab extends StatefulWidget {
  final void Function(int destinationIndex, {int? subFilterIndex})? onNavigate;

  final VoidCallback? onMenuTap;

  const DashboardOverviewTab({super.key, this.onNavigate, this.onMenuTap});

  @override
  State<DashboardOverviewTab> createState() => _DashboardOverviewTabState();
}

class _DashboardOverviewTabState extends State<DashboardOverviewTab> {
  @override
  void initState() {
    super.initState();
    // Intentionally only fetching metrics on init so the scan doesn't spam on every tab switch
    context.read<DashboardBloc>().add(FetchDashboardMetrics());
  }

  void _navigate(int destinationIndex, {int? subFilterIndex}) {
    widget.onNavigate?.call(destinationIndex, subFilterIndex: subFilterIndex);
  }

  Future<void> _refreshDashboard() async {
    // 1. Check SharedPreferences to see if we already scanned today
    final prefs = await SharedPreferences.getInstance();
    final String today = DateTime.now().toIso8601String().substring(
      0,
      10,
    ); // Format: YYYY-MM-DD
    final String? lastScanDate = prefs.getString('last_compliance_scan_date');

    // 2. Only trigger compliance scan if it hasn't run today
    if (lastScanDate != today) {
      if (mounted) {
        context.read<NotificationBloc>().add(
          TriggerComplianceScanEvent(days: 7),
        );
      }
      await prefs.setString('last_compliance_scan_date', today);
    }

    // 3. Always fetch the updated dashboard metrics on refresh
    if (mounted) {
      context.read<DashboardBloc>().add(FetchDashboardMetrics());
    }
  }

  Widget _buildHeader() {
    return FleetPageHeader(
      title: 'Fleet Dashboard',
      subtitle: 'Monitor your fleet',
      onMenuTap: widget.onMenuTap,
      onRefresh: _refreshDashboard,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DashboardBloc, DashboardState>(
      builder: (context, state) {
        if (state is DashboardLoading) {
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

        if (state is DashboardError) {
          return _buildErrorState(state.message);
        }

        if (state is DashboardLoaded) {
          return _buildDashboard(state);
        }

        return Column(
          children: [
            _buildHeader(),
            const Expanded(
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
    );
  }

  Widget _buildDashboard(DashboardLoaded state) {
    final metrics = state.metrics;

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isWide = constraints.maxWidth >= 850;

        final double horizontalPadding = isWide ? 28 : 16;

        return Column(
          children: [
            // --------------------------------------------------
            // FIXED APP BAR / HEADER
            // --------------------------------------------------
            _buildHeader(),

            // --------------------------------------------------
            // EVERYTHING BELOW THE HEADER IS SCROLLABLE
            // --------------------------------------------------
            Expanded(
              child: RefreshIndicator(
                color: AppColors.accent,
                onRefresh: _refreshDashboard,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding,
                        20,
                        horizontalPadding,
                        24,
                      ),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          DashboardFleetOverview(
                                metrics: metrics,
                                onFleetTap: () => _navigate(1),
                              )
                              .animate()
                              .fadeIn(duration: 600.ms)
                              .slideY(begin: 0.06, end: 0, duration: 600.ms),

                          const SizedBox(height: 20),

                          DashboardDocumentSummary(
                                metrics: metrics,

                                // Documents → Expiring Soon
                                onExpiringTap: () =>
                                    _navigate(4, subFilterIndex: 0),

                                // Documents → Expired
                                onExpiredTap: () =>
                                    _navigate(4, subFilterIndex: 1),

                                // Documents → Re-upload Requests
                                onReuploadTap: () =>
                                    _navigate(4, subFilterIndex: 2),
                              )
                              .animate()
                              .fadeIn(delay: 100.ms, duration: 600.ms)
                              .slideY(
                                begin: 0.06,
                                end: 0,
                                delay: 100.ms,
                                duration: 600.ms,
                              ),

                          const SizedBox(height: 20),

                          DashboardTaxSummary(
                                metrics: metrics,

                                // Taxes → All Taxes
                                onActiveTap: () =>
                                    _navigate(3, subFilterIndex: 0),

                                // Taxes → Due Soon
                                onDueSoonTap: () =>
                                    _navigate(3, subFilterIndex: 1),

                                // Taxes → Overdue
                                onOverdueTap: () =>
                                    _navigate(3, subFilterIndex: 2),

                                // Taxes → Expired
                                onExpiredTap: () =>
                                    _navigate(3, subFilterIndex: 3),
                              )
                              .animate()
                              .fadeIn(delay: 200.ms, duration: 600.ms)
                              .slideY(
                                begin: 0.06,
                                end: 0,
                                delay: 200.ms,
                                duration: 600.ms,
                              ),

                          const SizedBox(height: 20),

                          DashboardOperationsCard(
                                metrics: metrics,
                                onTap: () => _navigate(5),
                              )
                              .animate()
                              .fadeIn(delay: 300.ms, duration: 600.ms)
                              .slideY(
                                begin: 0.06,
                                end: 0,
                                delay: 300.ms,
                                duration: 600.ms,
                              ),

                          const SizedBox(height: 24),
                        ]),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildErrorState(String message) {
    return Column(
      children: [
        // --------------------------------------------------
        // FIXED APP BAR / HEADER
        // --------------------------------------------------
        _buildHeader(),

        // --------------------------------------------------
        // ERROR CONTENT IS SCROLLABLE
        // --------------------------------------------------
        Expanded(
          child: RefreshIndicator(
            color: AppColors.accent,
            onRefresh: _refreshDashboard,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(
                  height: MediaQuery.sizeOf(context).height * 0.55,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: AppColors.error.withValues(alpha: 0.08),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.error_outline_rounded,
                              size: 48,
                              color: AppColors.error,
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Unable to load dashboard',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            message,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 20),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 12,
                              ),
                            ),
                            onPressed: _refreshDashboard, // DRY: Reusing the same refresh logic
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
