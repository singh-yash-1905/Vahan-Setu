import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vahan_setu/core/repository/vehicle_repo/vehicle_repository.dart';
import 'package:vahan_setu/core/widgets/fleet_page_header.dart';

import '../../../../core/theme/app_colors.dart';
import '../bloc/vehicle_bloc.dart';
import '../bloc/vehicle_event.dart';
import '../bloc/vehicle_state.dart';
import '../widgets/vehicle_category_filter.dart';
import '../widgets/vehicle_list_card.dart';
import '../widgets/vehicle_stats.dart';
import 'vehicle_detail_screen.dart';

class VehiclesTab extends StatefulWidget {
  final VoidCallback? onMenuTap;

  const VehiclesTab({super.key, this.onMenuTap});

  @override
  State<VehiclesTab> createState() => VehiclesTabState();
}

class VehiclesTabState extends State<VehiclesTab> {
  String _selectedCategory = 'ALL';

  int? _pendingNotificationVehicleId;
  int _pendingNotificationTabIndex = 0;
  bool _notificationNavigationScheduled = false;

  @override
  void initState() {
    super.initState();
    context.read<VehicleBloc>().add(FetchVehicles());
  }

  void _refreshVehicles() {
    context.read<VehicleBloc>().add(FetchVehicles());
  }

  // Called by AdminDashboardScreen when a vehicle notification is tapped.
  void openVehicleFromNotification(int vehicleId, {int initialTabIndex = 0}) {
    _pendingNotificationVehicleId = vehicleId;
    _pendingNotificationTabIndex = initialTabIndex;
    _notificationNavigationScheduled = false;

    final state = context.read<VehicleBloc>().state;

    if (state is VehiclesLoaded) {
      _scheduleNotificationNavigation(state.vehicles);
    } else {
      context.read<VehicleBloc>().add(FetchVehicles());
    }
  }

  void _scheduleNotificationNavigation(List<dynamic> vehicles) {
    if (_pendingNotificationVehicleId == null ||
        _notificationNavigationScheduled) {
      return;
    }

    _notificationNavigationScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final requestedVehicleId = _pendingNotificationVehicleId;

      if (requestedVehicleId == null) {
        _notificationNavigationScheduled = false;
        return;
      }

      dynamic matchingVehicle;

      for (final vehicle in vehicles) {
        if (int.tryParse(vehicle.id.toString()) == requestedVehicleId) {
          matchingVehicle = vehicle;
          break;
        }
      }

      final tabIndex = _pendingNotificationTabIndex;

      if (matchingVehicle == null) {
        _notificationNavigationScheduled = false;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'The vehicle from this notification could not be found.',
            ),
          ),
        );
        return;
      }

      _pendingNotificationVehicleId = null;
      _notificationNavigationScheduled = false;

      _openVehicleDetails(matchingVehicle, initialTabIndex: tabIndex);
    });
  }

  void _openVehicleDetails(dynamic vehicle, {int initialTabIndex = 0}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BlocProvider<VehicleBloc>(
          create: (context) => VehicleBloc(context.read<VehicleRepository>()),
          child: VehicleDetailScreen(
            vehicle: vehicle,
            initialTabIndex: initialTabIndex,
          ),
        ),
      ),
    );
  }

  String _getVehicleCategory(dynamic vehicle) {
    final vehicleClass = vehicle.vehicleClass.toString().trim().toLowerCase();

    if (vehicleClass.contains('tanker')) {
      return 'TANKER';
    }

    if (vehicleClass.contains('trailer')) {
      return 'TRAILER';
    }

    if (vehicleClass.contains('truck')) {
      return 'TRUCK';
    }

    return 'OTHER';
  }

  List<dynamic> _getFilteredVehicles(List<dynamic> vehicles) {
    if (_selectedCategory == 'ALL') {
      return vehicles;
    }

    return vehicles.where((vehicle) {
      return _getVehicleCategory(vehicle) == _selectedCategory;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: BlocBuilder<VehicleBloc, VehicleState>(
        builder: (context, state) {
          if (state is VehicleLoading) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.accent),
            );
          }

          if (state is VehicleError) {
            return _VehicleErrorState(
              message: state.message,
              onRetry: _refreshVehicles,
            );
          }

          if (state is VehiclesLoaded) {
            if (_pendingNotificationVehicleId != null) {
              _scheduleNotificationNavigation(state.vehicles);
            }

            return _buildContent(state.vehicles);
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

  Widget _buildContent(List<dynamic> vehicles) {
    final totalCount = vehicles.length;

    final truckCount = vehicles
        .where((vehicle) => _getVehicleCategory(vehicle) == 'TRUCK')
        .length;

    final trailerCount = vehicles
        .where((vehicle) => _getVehicleCategory(vehicle) == 'TRAILER')
        .length;

    final tankerCount = vehicles
        .where((vehicle) => _getVehicleCategory(vehicle) == 'TANKER')
        .length;

    final filteredVehicles = _getFilteredVehicles(vehicles);

    return Column(
      children: [
        FleetPageHeader(
          title: 'Fleet Vehicles',
          subtitle: 'Manage your fleet',
          onRefresh: _refreshVehicles,
          onMenuTap: widget.onMenuTap,
        ),
        VehicleStats(
          total: totalCount,
          truck: truckCount,
          trailer: trailerCount,
          tanker: tankerCount,
        ),
        VehicleCategoryFilter(
          selectedCategory: _selectedCategory,
          onCategoryChanged: (category) {
            setState(() {
              _selectedCategory = category;
            });
          },
        ),
        Expanded(
          child: RefreshIndicator(
            color: AppColors.accent,
            backgroundColor: AppColors.surface,
            onRefresh: () async {
              _refreshVehicles();
            },
            child: filteredVehicles.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: const [
                      SizedBox(height: 300, child: _VehicleEmptyState()),
                    ],
                  )
                : ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
                    itemCount: filteredVehicles.length,
                    itemBuilder: (context, index) {
                      final vehicle = filteredVehicles[index];

                      return VehicleListCard(
                        vehicle: vehicle,
                        onTap: () => _openVehicleDetails(vehicle),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}

class _VehicleErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _VehicleErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.cloud_off_rounded,
                size: 40,
                color: AppColors.error,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Unable to load vehicles',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.textLight,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VehicleEmptyState extends StatelessWidget {
  const _VehicleEmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.07),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.local_shipping_outlined,
                size: 42,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'No vehicles found',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'No vehicles are available in this category.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
