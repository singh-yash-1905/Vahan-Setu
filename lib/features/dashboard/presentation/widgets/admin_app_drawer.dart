import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vahan_setu/features/aduit_logs/presentation/pages/audit_logs_screen.dart';
import 'package:vahan_setu/features/documents/presentation/pages/documents_tab.dart';
import 'package:vahan_setu/features/tanker_reports/presentation/pages/tanker_reports_tab.dart';
import 'package:vahan_setu/features/taxes/presentation/pages/taxes_tab.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/bloc/register_bloc.dart';
import '../../../auth/presentation/bloc/register_state.dart';
import '../../../auth/presentation/pages/change_password_screen.dart';
import '../../../auth/presentation/widgets/logout_confirmation_dialog.dart';
import 'admin_user_profile_sheet.dart';

class AdminAppDrawer extends StatefulWidget {
  final int currentIndex;
  final bool isRoot;
  final Function(int)? onNavigate;

  const AdminAppDrawer({
    super.key,
    required this.currentIndex,
    this.isRoot = false,
    this.onNavigate,
  });

  @override
  State<AdminAppDrawer> createState() => _AdminAppDrawerState();
}

class _AdminAppDrawerState extends State<AdminAppDrawer>
    with SingleTickerProviderStateMixin {
  static const String _imageKey = 'profile_image_path';

  File? _profileImage;
  String _appVersion = '1.0.0';

  late final AnimationController _taglineController;
  late final Animation<Offset> _taglineSlide;
  late final Animation<double> _taglineFade;

  @override
  void initState() {
    super.initState();
    _loadSavedImage();
    _loadAppVersion();

    _taglineController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _taglineSlide =
        Tween<Offset>(begin: const Offset(0, -1.0), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _taglineController,
            curve: Curves.easeOutCubic,
          ),
        );

    _taglineFade = CurvedAnimation(
      parent: _taglineController,
      curve: Curves.easeOut,
    );

    // The drawer can be created before it becomes visible.
    // Delay the animation slightly so it is visible when the drawer opens.
    Future.delayed(const Duration(milliseconds: 150), () {
      if (mounted) {
        _taglineController.forward(from: 0);
      }
    });
  }

  @override
  void dispose() {
    _taglineController.dispose();
    super.dispose();
  }

  Future<void> _loadSavedImage() async {
    final prefs = await SharedPreferences.getInstance();
    final savedPath = prefs.getString(_imageKey);

    if (savedPath == null || savedPath.isEmpty) return;

    final file = File(savedPath);

    if (await file.exists() && mounted) {
      setState(() {
        _profileImage = file;
      });
    }
  }

  Future<void> _loadAppVersion() async {
    final info = await PackageInfo.fromPlatform();

    if (mounted) {
      setState(() {
        _appVersion = info.version;
      });
    }
  }

  void _handleRouting(int targetIndex) {
    Navigator.pop(context);

    if (targetIndex == widget.currentIndex) return;

    if (targetIndex < 3) {
      if (widget.isRoot && widget.onNavigate != null) {
        widget.onNavigate!(targetIndex);
      } else {
        Navigator.popUntil(context, (route) => route.isFirst);
      }

      return;
    }

    Widget? page;

    switch (targetIndex) {
      case 3:
        page = const TaxesTab();
        break;

      case 4:
        page = const DocumentsTab();
        break;

      case 5:
        page = const TankerReportsTab();
        break;

      case 6:
        page = const AuditLogsScreen();
        break;
    }

    if (page == null) return;

    if (widget.isRoot) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => page!));
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => page!),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final drawerWidth = MediaQuery.sizeOf(context).width * 0.82;

    return Drawer(
      width: drawerWidth,
      backgroundColor: AppColors.surface,
      elevation: 16,
      child: Column(
        children: [
          _buildProfileHeader(context),
          Divider(
            height: 1,
            thickness: 1,
            color: AppColors.border.withValues(alpha: 0.6),
          ),
          Expanded(child: _buildMenu()),
          _buildAppVersion(),
        ],
      ),
    );
  }

  Widget _buildProfileHeader(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      buildWhen: (previous, current) =>
          current is AuthProfileLoaded ||
          current is AuthLoading ||
          current is AuthError,
      builder: (context, state) {
        var name = 'Administrator';
        var email = 'Loading...';
        var role = 'ADMINISTRATOR';

        if (state is AuthProfileLoaded) {
          name = state.user.name.isNotEmpty ? state.user.name : 'Administrator';

          email = state.user.email.isNotEmpty ? state.user.email : 'No email';

          role = state.user.role.isNotEmpty
              ? state.user.role.toUpperCase()
              : 'ADMINISTRATOR';
        }

        return Container(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(
            18,
            MediaQuery.paddingOf(context).top + 12,
            18,
            18,
          ),
          decoration: BoxDecoration(
            color: AppColors.primaryDark,
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(14),
              bottomRight: Radius.circular(14),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SlideTransition(
                position: _taglineSlide,
                child: FadeTransition(
                  opacity: _taglineFade,
                  child: const Text(
                    'Your fleet, always in control!',
                    style: TextStyle(
                      color: AppColors.textLight,
                      fontSize: 14,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _buildProfileAvatar(),
                  const SizedBox(width: 14),
                  Expanded(
                    child: _buildProfileInfo(
                      name: name,
                      email: email,
                      role: role,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildProfileAvatar() {
    return Container(
      width: 58,
      height: 58,
      decoration: BoxDecoration(
        color: AppColors.surface,
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.accent.withValues(alpha: 0.65),
          width: 2,
        ),
      ),
      child: ClipOval(
        child: _profileImage != null
            ? Image.file(_profileImage!, fit: BoxFit.cover)
            : const Icon(
                Icons.person_rounded,
                size: 30,
                color: AppColors.primary,
              ),
      ),
    );
  }

  Widget _buildProfileInfo({
    required String name,
    required String email,
    required String role,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.textLight,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          email,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: AppColors.textLight.withValues(alpha: 0.72),
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.accent.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            role,
            style: const TextStyle(
              color: AppColors.accent,
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMenu() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 10),
      children: [
        _buildSectionTitle('MAIN'),

        _buildDrawerItem(
          icon: Icons.dashboard_rounded,
          title: 'Dashboard',
          iconColor: const Color(0xFF3B82F6),
          selected: widget.currentIndex == 0,
          onTap: () => _handleRouting(0),
        ),

        _buildDrawerItem(
          icon: Icons.local_shipping_rounded,
          title: 'Vehicles',
          iconColor: AppColors.accent,
          selected: widget.currentIndex == 1,
          onTap: () => _handleRouting(1),
        ),

        _buildDrawerItem(
          icon: Icons.account_balance_wallet_rounded,
          title: 'Expenses',
          iconColor: AppColors.warning,
          selected: widget.currentIndex == 2,
          onTap: () => _handleRouting(2),
        ),

        const SizedBox(height: 14),

        _buildSectionTitle('MANAGEMENT'),

        _buildDrawerItem(
          icon: Icons.receipt_long_rounded,
          title: 'Taxes',
          iconColor: const Color(0xFF8B5CF6),
          selected: widget.currentIndex == 3,
          onTap: () => _handleRouting(3),
        ),

        _buildDrawerItem(
          icon: Icons.folder_copy_rounded,
          title: 'Documents',
          iconColor: const Color(0xFF06B6D4),
          selected: widget.currentIndex == 4,
          onTap: () => _handleRouting(4),
        ),

        _buildDrawerItem(
          icon: Icons.water_drop_rounded,
          title: 'Tanker Reports',
          iconColor: const Color(0xFF0EA5E9),
          selected: widget.currentIndex == 5,
          onTap: () => _handleRouting(5),
        ),

        _buildDrawerItem(
          icon: Icons.history_rounded,
          title: 'Audit Logs',
          iconColor: const Color(0xFFEC4899),
          selected: widget.currentIndex == 6,
          onTap: () => _handleRouting(6),
        ),

        const SizedBox(height: 14),

        _buildSectionTitle('SETTINGS'),

        _buildDrawerItem(
          icon: Icons.person_rounded,
          title: 'User Details',
          iconColor: const Color(0xFF6366F1),
          onTap: () => _openUserDetails(context),
        ),

        _buildDrawerItem(
          icon: Icons.lock_reset_rounded,
          title: 'Change Password',
          iconColor: const Color(0xFFF97316),
          onTap: _openChangePassword,
        ),

        _buildDrawerItem(
          icon: Icons.logout_rounded,
          title: 'Logout',
          iconColor: AppColors.error,
          onTap: _logout,
        ),
      ],
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String title,
    required Color iconColor,
    required VoidCallback onTap,
    bool selected = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: ListTile(
        onTap: onTap,
        selected: selected,
        selectedTileColor: AppColors.accent.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
        leading: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        title: Text(
          title,
          style: TextStyle(
            color: selected ? AppColors.primary : AppColors.textPrimary,
            fontSize: 14,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        trailing: selected
            ? const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.accent,
                size: 20,
              )
            : null,
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
      child: Text(
        title,
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.1,
        ),
      ),
    );
  }

  Widget _buildAppVersion() {
    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: AppColors.border.withValues(alpha: 0.55)),
          ),
        ),
        child: Text(
          'Vahan Setu • v$_appVersion',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  void _openUserDetails(BuildContext context) {
    final state = context.read<AuthBloc>().state;

    if (state is! AuthProfileLoaded) return;

    Navigator.pop(context);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (_) =>
          AdminUserProfileSheet(user: state.user, profileImage: _profileImage),
    );
  }

  void _openChangePassword() {
    Navigator.pop(context);

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ChangePasswordScreen()),
    );
  }

  void _logout() {
    Navigator.pop(context);

    showDialog(
      context: context,
      builder: (_) => const LogoutConfirmationDialog(),
    );
  }
}
