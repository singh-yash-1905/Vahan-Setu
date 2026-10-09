import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fleet_page_header.dart';
import '../bloc/audit_log_bloc.dart';
import '../bloc/audit_log_event.dart';
import '../bloc/audit_log_state.dart';
import '../widgets/audit_log_card.dart';

import '../../../dashboard/presentation/widgets/admin_app_drawer.dart';

class AuditLogsTab extends StatefulWidget {
  const AuditLogsTab({super.key});

  @override
  State<AuditLogsTab> createState() => _AuditLogsTabState();
}

class _AuditLogsTabState extends State<AuditLogsTab> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      context.read<AuditLogBloc>().add(FetchAuditLogs());
    });
  }

  Future<void> _refreshLogs() async {
    context.read<AuditLogBloc>().add(FetchAuditLogs());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.background,
      drawer: const AdminAppDrawer(currentIndex: 6, isRoot: false),
      body: BlocBuilder<AuditLogBloc, AuditLogState>(
        builder: (context, state) {
          if (state is AuditLogLoading) {
            return const Column(
              children: [
                FleetPageHeader(
                  title: 'Audit Logs',
                  subtitle: 'Track system activity',
                ),
                Expanded(
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.accent),
                  ),
                ),
              ],
            );
          }

          if (state is AuditLogError) {
            return Column(
              children: [
                FleetPageHeader(
                  title: 'Audit Logs',
                  subtitle: 'Track system activity',
                  onMenuTap: () {
                    _scaffoldKey.currentState?.openDrawer();
                  },
                  onRefresh: _refreshLogs,
                ),
                Expanded(
                  child: _ErrorView(
                    message: state.message,
                    onRetry: _refreshLogs,
                  ),
                ),
              ],
            );
          }

          if (state is AuditLogsLoaded) {
            if (state.logs.isEmpty) {
              return Column(
                children: [
                  FleetPageHeader(
                    title: 'Audit Logs',
                    subtitle: 'Track system activity',
                    onMenuTap: () {
                      _scaffoldKey.currentState?.openDrawer();
                    },
                    onRefresh: _refreshLogs,
                  ),
                  const Expanded(child: _EmptyLogsView()),
                ],
              );
            }

            return RefreshIndicator(
              color: AppColors.accent,
              onRefresh: _refreshLogs,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: FleetPageHeader(
                      title: 'Audit Logs',
                      subtitle: 'Track system activity',
                      onMenuTap: () {
                        _scaffoldKey.currentState?.openDrawer();
                      },
                      onRefresh: _refreshLogs,
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.all(16),
                    sliver: SliverList.separated(
                      itemCount: state.logs.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final log = state.logs[index];

                        return AuditLogCard(log: log);
                      },
                    ),
                  ),
                ],
              ),
            );
          }

          return Column(
            children: [
              FleetPageHeader(
                title: 'Audit Logs',
                subtitle: 'Track system activity',
                onMenuTap: () {
                  _scaffoldKey.currentState?.openDrawer();
                },
                onRefresh: _refreshLogs,
              ),
              const Expanded(child: _InitialView()),
            ],
          );
        },
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: AppColors.error,
              size: 44,
            ),
            const SizedBox(height: 12),
            const Text(
              'Unable to load audit logs',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: onRetry,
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
    );
  }
}

class _EmptyLogsView extends StatelessWidget {
  const _EmptyLogsView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text(
        'No Audit Logs Found',
        style: TextStyle(
          fontSize: 16,
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _InitialView extends StatelessWidget {
  const _InitialView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text(
        'Initializing...',
        style: TextStyle(color: AppColors.textSecondary),
      ),
    );
  }
}
