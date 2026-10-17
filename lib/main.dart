import 'dart:developer';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vahan_setu/core/repository/audit_log_repo/audit_log_repository.dart';
import 'package:vahan_setu/core/repository/auth_repo/register_repository.dart';
import 'package:vahan_setu/core/repository/dashboard_repo/dashboard_repository.dart';
import 'package:vahan_setu/core/repository/doc_repo/document_repository.dart';
import 'package:vahan_setu/core/repository/expense_repo/expense_repository.dart';
import 'package:vahan_setu/core/repository/tanker_repo/tanker_report_repository.dart';
import 'package:vahan_setu/core/repository/tax_repo/tax_repository.dart';
import 'package:vahan_setu/core/repository/vehicle_repo/vehicle_repository.dart';
import 'package:vahan_setu/features/aduit_logs/presentation/bloc/audit_log_bloc.dart';
import 'package:vahan_setu/firebase_options.dart';

import 'core/network/custom_http_client.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/bloc/register_bloc.dart';
import 'features/auth/presentation/pages/splash_screen.dart';
import 'features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'features/documents/presentation/bloc/document_bloc.dart';
import 'features/expenses/presentation/bloc/expense_bloc.dart';
import 'features/tanker_reports/presentation/bloc/tanker_report_bloc.dart';
import 'features/taxes/presentation/bloc/tax_bloc.dart';
import 'features/vehicles/presentation/bloc/vehicle_bloc.dart';
import 'service/notification_service.dart';
import 'core/repository/notification_repo/notification_repository.dart';
import 'features/notifications/presentation/bloc/notification_bloc.dart';

// Handles messages received while the app is in the background.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  log('Background FCM message: ${message.messageId}');

  await NotificationService.recordBackgroundMessage(message);
}

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize the existing Firebase project.
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Register the background handler before runApp().
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  // Initialize notification listeners and FCM diagnostics.
  await NotificationService().initialize();

  // Existing system UI configuration.
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: AppColors.primaryDark,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppColors.background,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  runApp(const VahanSetuApp());
}

class VahanSetuApp extends StatelessWidget {
  const VahanSetuApp({super.key});

  @override
  Widget build(BuildContext context) {
    final httpClient = CustomHttpClient();

    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<VehicleRepository>(
          create: (_) => VehicleRepository(httpClient),
        ),
        RepositoryProvider<AuthRepository>(
          create: (_) => AuthRepository(httpClient),
        ),
        RepositoryProvider<DashboardRepository>(
          create: (_) => DashboardRepository(httpClient),
        ),
        RepositoryProvider<TaxRepository>(
          create: (_) => TaxRepository(httpClient),
        ),
        RepositoryProvider<DocumentRepository>(
          create: (_) => DocumentRepository(httpClient),
        ),
        RepositoryProvider<TankerReportRepository>(
          create: (_) => TankerReportRepository(httpClient),
        ),
        RepositoryProvider<ExpenseRepository>(
          create: (_) => ExpenseRepository(httpClient),
        ),
        RepositoryProvider<AuditLogRepository>(
          create: (_) => AuditLogRepository(httpClient),
        ),
        RepositoryProvider<NotificationRepository>(
          create: (_) => NotificationRepository(httpClient),
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>(
            create: (context) => AuthBloc(context.read<AuthRepository>()),
          ),
          BlocProvider<VehicleBloc>(
            create: (context) => VehicleBloc(context.read<VehicleRepository>()),
          ),
          BlocProvider<DashboardBloc>(
            create: (context) =>
                DashboardBloc(context.read<DashboardRepository>()),
          ),
          BlocProvider<TaxBloc>(
            create: (context) => TaxBloc(context.read<TaxRepository>()),
          ),
          BlocProvider<DocumentBloc>(
            create: (context) =>
                DocumentBloc(context.read<DocumentRepository>()),
          ),
          BlocProvider<TankerReportBloc>(
            create: (context) =>
                TankerReportBloc(context.read<TankerReportRepository>()),
          ),
          BlocProvider<ExpenseBloc>(
            create: (context) => ExpenseBloc(context.read<ExpenseRepository>()),
          ),
          BlocProvider<AuditLogBloc>(
            create: (context) =>
                AuditLogBloc(context.read<AuditLogRepository>()),
          ),
          BlocProvider<NotificationBloc>(
            create: (context) =>
                NotificationBloc(context.read<NotificationRepository>()),
          ),
        ],
        child: MaterialApp(
          title: 'Vahan Setu',
          debugShowCheckedModeBanner: false,
          navigatorKey: navigatorKey,
          theme: AppTheme.lightTheme,
          home: const SplashScreen(),
        ),
      ),
    );
  }
}
