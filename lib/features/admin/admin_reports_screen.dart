import 'package:flutter/material.dart';
import 'package:savefood/core/constants/app_colors.dart';
import 'package:savefood/core/theme/app_typography.dart';
import 'package:savefood/features/admin/admin_service.dart';
import 'package:savefood/shared/models/feedback_model.dart';

class AdminReportsScreen extends StatefulWidget {
  const AdminReportsScreen({super.key});

  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen> {
  final AdminService _adminService = AdminService();

  List<MerchantReportModel> _reports = [];
  bool _isLoading = true;
  String? _error;
  String? _statusFilter;

  @override
  void initState() {
    super.initState();
    _loadReports();
  }

  Future<void> _loadReports() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final list = await _adminService.getReports(status: _statusFilter);
      if (!mounted) return;
      setState(() => _reports = list);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _reviewReport(MerchantReportModel report) async {
    String selectedStatus = report.status == 'pending' ? 'reviewed' : report.status;
    final notesController = TextEditingController(text: report.adminNotes ?? '');
    bool isSaving = false;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Review Merchant Report'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Reported Merchant: ${report.merchant?.merchantProfile?.businessName ?? report.merchant?.name ?? '-'}',
                  style: AppTypography.labelMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'Reported by: ${report.customer?.name ?? '-'}',
                  style: AppTypography.bodySmall,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedStatus,
                  items: const [
                    DropdownMenuItem(value: 'pending', child: Text('Pending')),
                    DropdownMenuItem(value: 'reviewed', child: Text('Reviewed (Investigating)')),
                    DropdownMenuItem(value: 'resolved', child: Text('Resolved (Action Taken)')),
                    DropdownMenuItem(value: 'dismissed', child: Text('Dismissed')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => selectedStatus = v);
                  },
                  decoration: const InputDecoration(
                    labelText: 'Decision Status',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notesController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Admin Notes',
                    hintText: 'Investigation findings or decision notes...',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      setDialogState(() => isSaving = true);
                      try {
                        await _adminService.updateReportStatus(
                          report.id,
                          status: selectedStatus,
                          adminNotes: notesController.text,
                        );
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } catch (e) {
                        setDialogState(() => isSaving = false);
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(content: Text('Error: $e')),
                          );
                        }
                      }
                    },
              child: const Text('Save Decision'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Report status updated'),
          backgroundColor: AppColors.forestGreen,
        ),
      );
      _loadReports();
    }
  }

  Future<void> _toggleMerchantVerification(MerchantReportModel report) async {
    final merchant = report.merchant;
    if (merchant == null) return;
    final currentVerified = merchant.merchantProfile?.isVerified ?? false;
    final targetState = !currentVerified;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(targetState ? 'Verify Merchant' : 'Revoke Merchant Verification'),
        content: Text(
          targetState
              ? 'Restore verification for ${merchant.merchantProfile?.businessName ?? merchant.name}?'
              : 'Revoke verification for ${merchant.merchantProfile?.businessName ?? merchant.name} due to report issues?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              targetState ? 'Verify' : 'Revoke',
              style: TextStyle(
                color: targetState ? AppColors.forestGreen : AppColors.error,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await _adminService.verifyMerchant(merchant.id, isVerified: targetState);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            targetState ? 'Merchant verified' : 'Merchant verification revoked',
          ),
          backgroundColor: AppColors.forestGreen,
        ),
      );
      _loadReports();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softCream,
      appBar: AppBar(
        title: const Text('Merchant Reports'),
        backgroundColor: AppColors.forestGreen,
        foregroundColor: AppColors.white,
        automaticallyImplyLeading: false,
      ),
      body: Column(
        children: [
          _buildFilters(),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.forestGreen),
                  )
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(_error!),
                            const SizedBox(height: 12),
                            ElevatedButton(
                              onPressed: _loadReports,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    : _reports.isEmpty
                        ? Center(
                            child: Text(
                              'No merchant reports found',
                              style: AppTypography.bodyMedium,
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _loadReports,
                            color: AppColors.forestGreen,
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                              itemCount: _reports.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) =>
                                  _buildReportCard(_reports[index]),
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    final filters = <String?, String>{
      null: 'All',
      'pending': 'Pending',
      'reviewed': 'Reviewed',
      'resolved': 'Resolved',
      'dismissed': 'Dismissed',
    };

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: SizedBox(
        height: 36,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: filters.entries.map((entry) {
            final selected = _statusFilter == entry.key;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(entry.value),
                selected: selected,
                onSelected: (isSelected) {
                  if (isSelected) {
                    setState(() => _statusFilter = entry.key);
                    _loadReports();
                  }
                },
                selectedColor: AppColors.forestGreen,
                labelStyle: TextStyle(
                  color: selected ? AppColors.white : AppColors.deepGreen,
                  fontSize: 12,
                ),
                backgroundColor: AppColors.white,
                showCheckmark: false,
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildReportCard(MerchantReportModel report) {
    final statusColors = {
      'pending': AppColors.accentOrange,
      'reviewed': const Color(0xFF2B6CB0),
      'resolved': AppColors.forestGreen,
      'dismissed': AppColors.secondaryText,
    };
    final statusColor = statusColors[report.status] ?? AppColors.secondaryText;

    final customerName = report.customer?.name ?? 'Customer #${report.customerId}';
    final customerEmail = report.customer?.email ?? '';
    final merchantName = report.merchant?.merchantProfile?.businessName ??
        report.merchant?.name ??
        'Merchant #${report.merchantId}';
    final merchantVerified = report.merchant?.merchantProfile?.isVerified ?? false;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  report.reason,
                  style: AppTypography.labelLarge.copyWith(color: AppColors.error),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  report.statusLabel,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Reporter (Customer) & Target (Merchant)
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.softCream,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.person_outline,
                        size: 16, color: AppColors.forestGreen),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'From Customer: $customerName${customerEmail.isNotEmpty ? ' ($customerEmail)' : ''}',
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.primaryText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.storefront_outlined,
                        size: 16, color: AppColors.accentOrange),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Target Merchant: $merchantName (${merchantVerified ? 'Verified' : 'Unverified'})',
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.primaryText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(report.description, style: AppTypography.bodyMedium),
          if (report.adminNotes != null && report.adminNotes!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.forestGreen.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Admin Notes: ${report.adminNotes}',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.deepGreen,
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (report.merchant != null)
                TextButton(
                  onPressed: () => _toggleMerchantVerification(report),
                  child: Text(
                    merchantVerified ? 'Revoke Verify' : 'Verify Merchant',
                    style: TextStyle(
                      color: merchantVerified
                          ? AppColors.error
                          : AppColors.forestGreen,
                    ),
                  ),
                ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () => _reviewReport(report),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                child: const Text('Update Decision'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
