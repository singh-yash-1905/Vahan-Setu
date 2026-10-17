import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vahan_setu/features/dashboard/presentation/widgets/admin_app_drawer.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fleet_page_header.dart';
import '../bloc/document_bloc.dart';
import '../bloc/document_event.dart';
import '../bloc/document_state.dart';
import '../widgets/document_tab_switcher.dart';

class DocumentsTab extends StatefulWidget {
  final int initialTabIndex;

  const DocumentsTab({super.key, this.initialTabIndex = 0});

  @override
  State<DocumentsTab> createState() => _DocumentsTabState();
}

class _DocumentsTabState extends State<DocumentsTab> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  late int _currentTabIndex;

  @override
  void initState() {
    super.initState();
    _currentTabIndex = widget.initialTabIndex.clamp(0, 2);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _fetchCurrentDocuments();
      }
    });
  }

  void _fetchCurrentDocuments() {
    if (!mounted) return;

    final bloc = context.read<DocumentBloc>();

    switch (_currentTabIndex) {
      case 0:
        bloc.add(FetchExpiringDocuments());
        break;
      case 1:
        bloc.add(FetchExpiredDocuments());
        break;
      case 2:
        bloc.add(FetchReuploadRequests());
        break;
    }
  }

  void _onTabChanged(int index) {
    if (index < 0 || index > 2 || index == _currentTabIndex) {
      return;
    }

    setState(() {
      _currentTabIndex = index;
    });

    _fetchCurrentDocuments();
  }

  String _getEmptyMessage() {
    switch (_currentTabIndex) {
      case 0:
        return 'No documents expiring soon.';
      case 1:
        return 'No expired documents found.';
      case 2:
        return 'No pending reupload requests.';
      default:
        return 'No documents found.';
    }
  }

  Color _getStatusColor() {
    switch (_currentTabIndex) {
      case 0:
        return AppColors.warning;
      case 1:
        return AppColors.error;
      case 2:
        return AppColors.warning;
      default:
        return AppColors.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.background,
      drawer: const AdminAppDrawer(currentIndex: 4, isRoot: false),
      body: Column(
        children: [
          FleetPageHeader(
            title: 'Document Management',
            subtitle: 'Manage fleet documents',
            onMenuTap: () {
              _scaffoldKey.currentState?.openDrawer();
            },
            onRefresh: _fetchCurrentDocuments,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            child: DocumentTabSwitcher(
              selectedIndex: _currentTabIndex,
              onChanged: _onTabChanged,
            ),
          ),
          Expanded(
            child: BlocConsumer<DocumentBloc, DocumentState>(
              listener: (context, state) async {
                if (state is DocumentFileReady) {
                  final uri = Uri.tryParse(state.fileUrl);

                  if (uri == null) {
                    _showMessage('Invalid document URL.', isError: true);
                    return;
                  }

                  try {
                    final launched = await launchUrl(
                      uri,
                      mode: LaunchMode.externalApplication,
                    );

                    if (!launched && mounted) {
                      _showMessage('Could not open document.', isError: true);
                    }
                  } catch (e) {
                    if (mounted) {
                      _showMessage(
                        'Could not open document: $e',
                        isError: true,
                      );
                    }
                  }
                }

                if (state is DocumentActionSuccess) {
                  _showMessage(state.message);
                }

                if (state is DocumentError) {
                  _showMessage(state.message, isError: true);
                }
              },
              buildWhen: (previous, current) =>
                  current is! DocumentFileReady &&
                  current is! DocumentActionSuccess,
              builder: (context, state) {
                if (state is DocumentLoading) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.accent),
                  );
                }

                if (state is DocumentsLoaded) {
                  final documents = state.documents;

                  return RefreshIndicator(
                    color: AppColors.accent,
                    onRefresh: () async {
                      _fetchCurrentDocuments();
                    },
                    child: documents.isEmpty
                        ? _buildEmptyState()
                        : ListView.separated(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
                            itemCount: documents.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              return _buildDocumentCard(documents[index]);
                            },
                          ),
                  );
                }

                if (state is DocumentError) {
                  return _buildErrorState(state.message);
                }

                if (state is DocumentInitial) {
                  return const Center(
                    child: Text(
                      'Loading documents...',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  );
                }

                return const Center(
                  child: CircularProgressIndicator(color: AppColors.accent),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? AppColors.error : AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Widget _buildErrorState(String message) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline_rounded, size: 44, color: AppColors.error),
            const SizedBox(height: 12),
            const Text(
              'Unable to load documents',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _fetchCurrentDocuments,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Try Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                minimumSize: const Size(120, 44),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final icon = _currentTabIndex == 0
        ? Icons.description_outlined
        : _currentTabIndex == 1
        ? Icons.event_available_rounded
        : Icons.upload_file_rounded;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.42,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 44,
                    color: _getStatusColor().withValues(alpha: 0.65),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _getEmptyMessage(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDocumentCard(dynamic document) {
    final isReupload = _currentTabIndex == 2;
    final statusColor = _getStatusColor();

    final documentTitle = document.documentType
        .toString()
        .replaceAll('_', ' ')
        .trim()
        .toUpperCase();

    final vehicleNumber = document.vehicleNumber.toString();
    final documentNumber = document.documentNumber.toString();
    final fileName = document.fileName.toString();
    final status = document.status.toString();

    final expiryDate = document.expiryDate == null
        ? null
        : document.expiryDate.toString().split(' ')[0];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.8)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: 0.035),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Document title and status have their own rows to avoid
          // cramped text or overlapping badges on narrow screens.
          Text(
            documentTitle.isEmpty ? 'DOCUMENT' : documentTitle,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              height: 1.3,
              color: AppColors.primaryDark,
            ),
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              const Icon(
                Icons.local_shipping_outlined,
                size: 15,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  vehicleNumber,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    status,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.cardGreyBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              children: [
                _buildInfoRow(
                  icon: Icons.numbers_rounded,
                  label: 'Document No.',
                  value: documentNumber,
                ),
                if (expiryDate != null) ...[
                  const SizedBox(height: 9),
                  _buildInfoRow(
                    icon: Icons.calendar_month_rounded,
                    label: 'Expiry Date',
                    value: expiryDate,
                    valueColor: _currentTabIndex == 1
                        ? AppColors.error
                        : AppColors.textPrimary,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (isReupload)
            Row(
              children: [
                if (fileName.trim().isNotEmpty) ...[
                  Expanded(child: _buildViewButton(document.fileName)),
                  const SizedBox(width: 7),
                ],
                Expanded(child: _buildRejectButton(document.id)),
                const SizedBox(width: 7),
                Expanded(child: _buildApproveButton(document.id)),
              ],
            )
          else if (fileName.trim().isNotEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: _buildViewButton(document.fileName),
            ),
        ],
      ),
    );
  }

  Widget _buildViewButton(String fileName) {
    return OutlinedButton.icon(
      onPressed: () {
        context.read<DocumentBloc>().add(OpenDocumentFileEvent(fileName));
      },
      icon: const Icon(Icons.open_in_new_rounded, size: 15),
      label: const Text(
        'View Doc',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        side: BorderSide(color: AppColors.primary.withValues(alpha: 0.35)),
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 10),
        minimumSize: const Size(0, 42),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
        textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
      ),
    );
  }

  Widget _buildRejectButton(int documentId) {
    return OutlinedButton.icon(
      onPressed: () {
        context.read<DocumentBloc>().add(RejectReuploadEvent(documentId));
      },
      icon: const Icon(Icons.close_rounded, size: 15),
      label: const Text('Reject', maxLines: 1, overflow: TextOverflow.ellipsis),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.error,
        side: BorderSide(color: AppColors.error.withValues(alpha: 0.4)),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
        minimumSize: const Size(0, 42),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
        textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
      ),
    );
  }

  Widget _buildApproveButton(int documentId) {
    return ElevatedButton.icon(
      onPressed: () {
        context.read<DocumentBloc>().add(AllowReuploadEvent(documentId));
      },
      icon: const Icon(Icons.check_rounded, size: 15),
      label: const Text(
        'Approve',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.success,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
        minimumSize: const Size(0, 42),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
        textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15, color: AppColors.textSecondary),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          flex: 2,
          child: Text(
            value.trim().isEmpty ? 'N/A' : value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: valueColor ?? AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
