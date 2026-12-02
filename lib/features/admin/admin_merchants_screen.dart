import 'package:flutter/material.dart';
import 'package:savefood/core/constants/app_colors.dart';
import 'package:savefood/core/theme/app_typography.dart';
import 'package:savefood/features/admin/admin_service.dart';

class AdminMerchantsScreen extends StatefulWidget {
  const AdminMerchantsScreen({super.key});

  @override
  State<AdminMerchantsScreen> createState() => _AdminMerchantsScreenState();
}

class _AdminMerchantsScreenState extends State<AdminMerchantsScreen> {
  final AdminService _adminService = AdminService();

  List<AdminMerchantItem> _merchants = [];
  bool _isLoading = true;
  String? _error;
  bool? _verifiedFilter; // null = all, false = unverified, true = verified

  @override
  void initState() {
    super.initState();
    _loadMerchants();
  }

  Future<void> _loadMerchants() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final list = await _adminService.getMerchants(verified: _verifiedFilter);
      if (!mounted) return;
      setState(() => _merchants = list);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleVerify(AdminMerchantItem item) async {
    final targetState = !item.isVerified;
    final actionText = targetState ? 'Verify' : 'Revoke Verification';

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(actionText),
        content: Text(
          targetState
              ? 'Verify "${item.displayName}" as a trusted SaveFood merchant?'
              : 'Revoke verification for "${item.displayName}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              actionText,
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
      await _adminService.verifyMerchant(item.user.id, isVerified: targetState);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            targetState ? 'Merchant verified' : 'Verification revoked',
          ),
          backgroundColor: AppColors.forestGreen,
        ),
      );
      _loadMerchants();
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
        title: const Text('Merchants'),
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
                              onPressed: _loadMerchants,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    : _merchants.isEmpty
                        ? Center(
                            child: Text(
                              'No merchants found',
                              style: AppTypography.bodyMedium,
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _loadMerchants,
                            color: AppColors.forestGreen,
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                              itemCount: _merchants.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) =>
                                  _buildMerchantCard(_merchants[index]),
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    final options = <bool?, String>{
      null: 'All',
      false: 'Pending',
      true: 'Verified',
    };

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        children: options.entries.map((entry) {
          final isSelected = _verifiedFilter == entry.key;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(entry.value),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) {
                  setState(() => _verifiedFilter = entry.key);
                  _loadMerchants();
                }
              },
              selectedColor: AppColors.forestGreen,
              labelStyle: TextStyle(
                color: isSelected ? AppColors.white : AppColors.deepGreen,
                fontSize: 12,
              ),
              backgroundColor: AppColors.white,
              showCheckmark: false,
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildMerchantCard(AdminMerchantItem item) {
    final profile = item.user.merchantProfile;
    final verified = item.isVerified;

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
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.displayName, style: AppTypography.labelLarge),
                    const SizedBox(height: 2),
                    Text(
                      '${item.user.name} • ${item.user.email}',
                      style: AppTypography.bodySmall,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: verified
                      ? AppColors.forestGreen.withValues(alpha: 0.1)
                      : AppColors.accentOrange.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      verified ? Icons.verified : Icons.hourglass_empty,
                      size: 14,
                      color: verified
                          ? AppColors.forestGreen
                          : AppColors.accentOrange,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      verified ? 'Verified' : 'Pending',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: verified
                            ? AppColors.forestGreen
                            : AppColors.accentOrange,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (profile?.address != null && profile!.address!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.location_on_outlined,
                    size: 16, color: AppColors.secondaryText),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(profile.address!, style: AppTypography.bodySmall),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${item.foodListingsCount} listing${item.foodListingsCount == 1 ? '' : 's'}',
                style: AppTypography.labelMedium,
              ),
              if (verified)
                OutlinedButton(
                  onPressed: () => _toggleVerify(item),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: const BorderSide(color: AppColors.error),
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  child: const Text('Revoke'),
                )
              else
                ElevatedButton.icon(
                  onPressed: () => _toggleVerify(item),
                  icon: const Icon(Icons.check, size: 16),
                  label: const Text('Verify'),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
