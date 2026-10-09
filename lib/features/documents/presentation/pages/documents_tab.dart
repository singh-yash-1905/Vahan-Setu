import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart'; // ADDED
import 'package:vahan_setu/features/dashboard/presentation/widgets/admin_app_drawer.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fleet_page_header.dart';

import '../bloc/document_bloc.dart';
import '../bloc/document_event.dart';
import '../bloc/document_state.dart';
import '../widgets/document_summary.dart';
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
      if (!mounted) return;
      _fetchCurrentDocuments();
    });
  }

  void _fetchCurrentDocuments() {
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
    if (_currentTabIndex == index) return;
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
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
            child: DocumentTabSwitcher(
              selectedIndex: _currentTabIndex,
              onChanged: _onTabChanged,
            ),
          ),

          Expanded(
            child: BlocConsumer<DocumentBloc, DocumentState>(
              listener: (context, state) async {
                // ADDED: Listens for the secure URL and launches it
                if (state is DocumentFileReady) {
                  final uri = Uri.parse(state.fileUrl);
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  } else {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Could not open document.'),
                          backgroundColor: AppColors.error,
                        ),
                      );
                    }
                  }
                }

                if (state is DocumentActionSuccess) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(state.message),
                      backgroundColor: AppColors.success,
                    ),
                  );
                  _fetchCurrentDocuments();
                }

                if (state is DocumentError) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(state.message),
                      backgroundColor: AppColors.error,
                    ),
                  );
                }
              },
              // Prevents rebuilding the list when clicking "Open File"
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
                        : ListView.builder(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                            itemCount: documents.length,
                            itemBuilder: (context, index) {
                              return _buildDocumentCard(documents[index]);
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

  Widget _buildEmptyState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.45,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _currentTabIndex == 0
                        ? Icons.description_outlined
                        : _currentTabIndex == 1
                        ? Icons.event_available_rounded
                        : Icons.upload_file_rounded,
                    size: 42,
                    color: _getStatusColor().withValues(alpha: 0.55),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _getEmptyMessage(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 15,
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
    final bool isReupload = _currentTabIndex == 2;
    final Color statusColor = _getStatusColor();
    final String documentTitle = document.documentType
        .replaceAll('_', ' ')
        .trim()
        .toUpperCase();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: statusColor.withValues(alpha: 0.18)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: 0.035),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  '$documentTitle - ${document.vehicleNumber}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    height: 1.25,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    document.status,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: statusColor,
                      fontWeight: FontWeight.w800,
                      fontSize: 10.5,
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: AppColors.cardGreyBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              children: [
                _buildInfoRow(
                  icon: Icons.numbers_rounded,
                  label: 'Document No.',
                  value: document.documentNumber,
                ),
                if (document.expiryDate != null) ...[
                  const SizedBox(height: 8),
                  _buildInfoRow(
                    icon: Icons.event_rounded,
                    label: 'Expiry',
                    value: document.expiryDate.toString().split(
                      ' ',
                    )[0], // Cleaner formatting
                    valueColor: _currentTabIndex == 1
                        ? AppColors.error
                        : AppColors.textPrimary,
                    valueWeight: _currentTabIndex == 1
                        ? FontWeight.w700
                        : FontWeight.w600,
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Action Buttons Bottom Row
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              // VIEW DOCUMENT BUTTON (ADDED FOR ALL DOCUMENTS)
              if (document.fileName != null &&
                  document.fileName.toString().isNotEmpty)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: BorderSide(
                      color: AppColors.primary.withValues(alpha: 0.35),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: const Text('View Doc'),
                  onPressed: () {
                    context.read<DocumentBloc>().add(
                      OpenDocumentFileEvent(document.fileName),
                    );
                  },
                ),

              if (isReupload) ...[
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: BorderSide(
                      color: AppColors.error.withValues(alpha: 0.35),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.close_rounded, size: 16),
                  label: const Text('Reject'),
                  onPressed: () {
                    context.read<DocumentBloc>().add(
                      RejectReuploadEvent(document.id),
                    );
                  },
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.check_rounded, size: 16),
                  label: const Text('Approve'),
                  onPressed: () {
                    context.read<DocumentBloc>().add(
                      AllowReuploadEvent(document.id),
                    );
                  },
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
    FontWeight? valueWeight,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppColors.textSecondary),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value.isEmpty ? 'N/A' : value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 12,
              fontWeight: valueWeight ?? FontWeight.w600,
              color: valueColor ?? AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
