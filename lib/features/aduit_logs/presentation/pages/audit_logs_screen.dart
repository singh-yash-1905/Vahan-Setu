import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vahan_setu/features/dashboard/presentation/widgets/admin_app_drawer.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fleet_page_header.dart';
import '../bloc/audit_log_bloc.dart';
import '../bloc/audit_log_event.dart';
import '../bloc/audit_log_state.dart';
import '../widgets/audit_log_card.dart';

class AuditLogsScreen extends StatefulWidget {
  const AuditLogsScreen({super.key});

  @override
  State<AuditLogsScreen> createState() => _AuditLogsScreenState();
}

class _AuditLogsScreenState extends State<AuditLogsScreen> {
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
      body: Column(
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
            child: BlocBuilder<AuditLogBloc, AuditLogState>(
              builder: (context, state) {
                if (state is AuditLogLoading) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.accent),
                  );
                }

                if (state is AuditLogError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            color: AppColors.error,
                            size: 48,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            state.message,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.error,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                            ),
                            onPressed: _refreshLogs,
                            child: const Text(
                              'Retry',
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                if (state is AuditLogsLoaded) {
                  final logs = state.logs;

                  if (logs.isEmpty) {
                    return const Center(
                      child: Text(
                        'No Audit Logs Found',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 16,
                        ),
                      ),
                    );
                  }

                  return RefreshIndicator(
                    color: AppColors.accent,
                    onRefresh: _refreshLogs,
                    child: ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      itemCount: logs.length,
                      itemBuilder: (context, index) {
                        final log = logs[index];

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: AuditLogCard(log: log),
                        );
                      },
                    ),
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
          ),
        ],
      ),
    );
  }
}
