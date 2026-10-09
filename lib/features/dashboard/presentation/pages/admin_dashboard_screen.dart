import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vahan_setu/features/aduit_logs/presentation/pages/audit_logs_screen.dart';
import 'package:vahan_setu/features/dashboard/presentation/pages/dashboard_overview_tab.dart';

import '../../../../core/theme/app_colors.dart';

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

  int _currentIndex = 0;

  late final List<Widget> _bottomNavPages;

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
  }

  void _handleNavigation(int destinationIndex, {int? subFilterIndex}) {
    if (destinationIndex < 3) {
      setState(() {
        _currentIndex = destinationIndex;
      });
      return;
    }

    Widget? page;

    switch (destinationIndex) {
      case 3:
        page = const TaxesTab();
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

    if (page != null) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => page!));
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthUnauthenticated) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const LoginScreen()),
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
