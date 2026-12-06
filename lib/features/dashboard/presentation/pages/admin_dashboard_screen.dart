import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vahan_setu/features/aduit_logs/presentation/pages/audit_logs_screen.dart';
import 'package:vahan_setu/features/dashboard/presentation/pages/dashboard_overview_tab.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../service/notification_service.dart';

import '../../../auth/presentation/bloc/register_bloc.dart';
import '../../../auth/presentation/bloc/register_event.dart';
import '../../../auth/presentation/bloc/register_state.dart';
import '../../../auth/presentation/pages/login_screen.dart';

import '../../../documents/presentation/pages/documents_tab.dart';
import '../../../expenses/presentation/pages/expenses_tab.dart';
import '../../../tanker_reports/presentation/pages/tanker_reports_tab.dart';
import '../../../taxes/presentation/pages/taxes_tab.dart';
import '../../../vehicles/presentation/pages/vehicles_tab.dart';

import '../widgets/admin_app_drawer.dart';
import '../widgets/admin_bottom_nav_bar.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final GlobalKey<VehiclesTabState> _vehiclesTabKey =
      GlobalKey<VehiclesTabState>();

  int _currentIndex = 0;

  late final List<Widget> _bottomNavPages;
  late final VoidCallback _notificationListener;

  @override
  void initState() {
    super.initState();

    context.read<AuthBloc>().add(FetchAdminProfile());

    _bottomNavPages = [
      DashboardOverviewTab(
        onNavigate: (index, {subFilterIndex}) {
          _handleNavigation(index, subFilterIndex: subFilterIndex);
        },
        onMenuTap: () {
          _scaffoldKey.currentState?.openDrawer();
        },
      ),
      VehiclesTab(
        key: _vehiclesTabKey,
        onMenuTap: () {
          _scaffoldKey.currentState?.openDrawer();
        },
      ),
      ExpensesTab(
        onMenuTap: () {
          _scaffoldKey.currentState?.openDrawer();
        },
      ),
    ];

    _notificationListener = () {
      final data = NotificationService.pendingNavigation.value;

      if (data == null) return;

      // Consume the navigation request once.
      NotificationService.pendingNavigation.value = null;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;

        _openNotificationDestination(data);
      });
    };

    NotificationService.pendingNavigation.addListener(_notificationListener);

    // Handle a notification received before this dashboard was mounted.
    if (NotificationService.pendingNavigation.value != null) {
      _notificationListener();
    }
  }

  void _handleNavigation(int destinationIndex, {int? subFilterIndex}) {
    // The first three sections use the existing IndexedStack.
    if (destinationIndex >= 0 && destinationIndex < 3) {
      if (!mounted) return;

      setState(() {
        _currentIndex = destinationIndex;
      });

      return;
    }

    Widget? page;

    switch (destinationIndex) {
      case 3:
        page = TaxesTab(initialFilterIndex: subFilterIndex ?? 0);
        break;

      case 4:
        page = DocumentsTab(initialTabIndex: subFilterIndex ?? 0);
        break;

      case 5:
        page = const TankerReportsTab();
        break;

      case 6:
        page = const AuditLogsScreen();
        break;
    }

    if (page != null && mounted) {
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => page!));
    }
  }

  void _openNotificationDestination(Map<String, dynamic> data) {
    final dashboardRoute = ModalRoute.of(context);
    if (dashboardRoute != null) {
      Navigator.of(context).popUntil((route) => route == dashboardRoute);
    }

    // Close the drawer if it is open.
    if (_scaffoldKey.currentState?.isDrawerOpen == true) {
      _scaffoldKey.currentState?.closeDrawer();
    }

    final destination = data['destination']?.toString().toLowerCase();

    final type = (data['type'] ?? data['notification_type'] ?? '')
        .toString()
        .toLowerCase()
        .replaceAll('-', '_')
        .replaceAll(' ', '_');

    final tabIndex = int.tryParse(data['tabIndex']?.toString() ?? '');

    int? destinationIndex;
    int? subFilterIndex = tabIndex;
    int? fastagVehicleId;

    // Prioritize notification type so re-upload requests always open
    // Documents > Re-upload Requests, even when destination is provided.
    if (type.contains('reupload') || type.contains('re_upload')) {
      destinationIndex = 4;

      if (type.contains('requested') ||
          type.contains('request') ||
          type.contains('pending')) {
        subFilterIndex = 2;
      } else {
        subFilterIndex ??= 0;
      }
    } else if (type.contains('document_expired')) {
      destinationIndex = 4;
      subFilterIndex = 1;
    } else if (type.contains('document_expiring')) {
      destinationIndex = 4;
      subFilterIndex = 0;
    } else if (type.contains('fasttag') ||
        type.contains('fast_tag') ||
        type.contains('fastag')) {
      destinationIndex = 1;
      fastagVehicleId = int.tryParse(data['vehicle_id']?.toString() ?? '');
    } else {
      switch (destination) {
        case 'dashboard':
          destinationIndex = 0;
          break;
        case 'vehicles':
          destinationIndex = 1;
          break;
        case 'expenses':
          destinationIndex = 2;
          break;
        case 'taxes':
          destinationIndex = 3;
          break;
        case 'documents':
          destinationIndex = 4;
          break;
        case 'tanker_reports':
        case 'tanker-reports':
          destinationIndex = 5;
          break;
        case 'audit_logs':
        case 'audit-logs':
          destinationIndex = 6;
          break;
      }

      // Infer the destination when the payload omits it.
      if (destinationIndex == null) {
        if (type.contains('tax')) {
          destinationIndex = 3;
        } else if (type.contains('vehicle')) {
          destinationIndex = 1;
        } else if (type.contains('expense')) {
          destinationIndex = 2;
        }
      }
    }

    if (destinationIndex == null) {
      debugPrint('No matching screen for notification. Payload: $data');

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'This notification does not have a supported destination yet.',
          ),
        ),
      );

      return;
    }

    debugPrint(
      'Opening notification destination: $destinationIndex, '
      'subFilterIndex: $subFilterIndex, type: $type',
    );

    // Allow the pop animation to finish before navigating.
    Future.delayed(const Duration(milliseconds: 150), () {
      if (!mounted) return;

      _handleNavigation(destinationIndex!, subFilterIndex: subFilterIndex);

      if (type.contains('fasttag') ||
          type.contains('fast_tag') ||
          type.contains('fastag')) {
        if (fastagVehicleId != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              _vehiclesTabKey.currentState?.openVehicleFromNotification(
                fastagVehicleId!,
                initialTabIndex: 1,
              );
            }
          });
        }
      }
    });
  }

  @override
  void dispose() {
    NotificationService.pendingNavigation.removeListener(_notificationListener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthUnauthenticated) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
            (route) => false,
          );
        }
      },
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: AppColors.background,
        drawer: AdminAppDrawer(
          currentIndex: _currentIndex,
          isRoot: true,
          onNavigate: _handleNavigation,
        ),
        body: IndexedStack(index: _currentIndex, children: _bottomNavPages),
        bottomNavigationBar: AdminBottomNavBar(
          currentIndex: _currentIndex,
          onTap: _handleNavigation,
        ),
      ),
    );
  }
}
