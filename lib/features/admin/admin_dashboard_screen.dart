import 'package:flutter/material.dart';
import 'package:savefood/core/constants/app_colors.dart';
import 'package:savefood/core/theme/app_typography.dart';
import 'package:savefood/features/admin/admin_service.dart';
import 'package:savefood/features/authentication/auth_service.dart';
import 'package:savefood/features/authentication/login_screen.dart';
import 'package:savefood/shared/widgets/food_card.dart';

class AdminDashboardScreen extends StatefulWidget {
  final ValueChanged<int>? onNavigateTab;

  const AdminDashboardScreen({super.key, this.onNavigateTab});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final AdminService _adminService = AdminService();
  final AuthService _authService = AuthService();

  AdminStats? _stats;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final stats = await _adminService.getDashboard();
      if (!mounted) return;
      setState(() => _stats = stats);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Logout', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _authService.logout();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softCream,
      appBar: AppBar(
        backgroundColor: AppColors.forestGreen,
        foregroundColor: AppColors.white,
        automaticallyImplyLeading: false,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'SaveFood Admin',
              style: AppTypography.headingSmall.copyWith(color: AppColors.white),
            ),
            Text(
              'Platform Management',
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.white.withValues(alpha: 0.8),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: _handleLogout,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.forestGreen),
            )
          : _error != null
              ? _buildError()
              : RefreshIndicator(
                  onRefresh: _loadStats,
                  color: AppColors.forestGreen,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_stats!.pendingReports > 0) ...[
                          _buildPendingReportsBanner(),
                          const SizedBox(height: 12),
                        ],
                        if (_stats!.unverifiedMerchants > 0) ...[
                          _buildVerificationBanner(),
                          const SizedBox(height: 20),
                        ],
                        Text('Platform Overview', style: AppTypography.headingSmall),
                        const SizedBox(height: 12),
                        _buildStatsGrid(),
                        const SizedBox(height: 24),
                        Text('Quick Actions', style: AppTypography.headingSmall),
                        const SizedBox(height: 12),
                        _buildQuickActions(),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 56, color: AppColors.secondaryText),
            const SizedBox(height: 12),
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadStats,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPendingReportsBanner() {
    final count = _stats!.pendingReports;
    return InkWell(
      onTap: () => widget.onNavigateTab?.call(2),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.error.withValues(alpha: 0.09),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColors.error.withValues(alpha: 0.35),
          ),
        ),
        child: Row(
          children: [
            const Icon(Icons.flag_outlined, color: AppColors.error, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$count Merchant Report${count > 1 ? 's' : ''} Pending',
                    style: AppTypography.labelLarge.copyWith(
                      color: AppColors.error,
                    ),
                  ),
                  Text(
                    'Tap to inspect customer reports & take action',
                    style: AppTypography.bodySmall,
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.error),
          ],
        ),
      ),
    );
  }

  Widget _buildVerificationBanner() {
    final count = _stats!.unverifiedMerchants;
    return InkWell(
      onTap: () => widget.onNavigateTab?.call(1),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.accentOrange.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColors.accentOrange.withValues(alpha: 0.4),
          ),
        ),
        child: Row(
          children: [
            const Icon(Icons.pending_actions, color: AppColors.accentOrange, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$count Merchant${count > 1 ? 's' : ''} Pending Verification',
                    style: AppTypography.labelLarge.copyWith(
                      color: AppColors.deepGreen,
                    ),
                  ),
                  Text(
                    'Tap to review and verify merchant accounts',
                    style: AppTypography.bodySmall,
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.accentOrange),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsGrid() {
    final stats = _stats!;
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _AdminStatCard(
                icon: Icons.people_outline,
                label: 'Total Users',
                value: '${stats.totalUsers}',
                subtitle: '${stats.totalCustomers} customers',
                color: AppColors.forestGreen,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _AdminStatCard(
                icon: Icons.storefront_outlined,
                label: 'Merchants',
                value: '${stats.totalMerchants}',
                subtitle: '${stats.verifiedMerchants} verified',
                color: AppColors.deepGreen,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _AdminStatCard(
                icon: Icons.fastfood_outlined,
                label: 'Food Listings',
                value: '${stats.totalListings}',
                subtitle: '${stats.activeListings} active now',
                color: AppColors.accentOrange,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _AdminStatCard(
                icon: Icons.receipt_long_outlined,
                label: 'Total Orders',
                value: '${stats.totalOrders}',
                subtitle: '${stats.completedOrders} picked up',
                color: const Color(0xFF2B6CB0),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.forestGreen.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.savings_outlined,
                  color: AppColors.forestGreen,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Completed Order Volume', style: AppTypography.bodySmall),
                    const SizedBox(height: 2),
                    Text(
                      PriceFormatter.format(stats.totalRevenue),
                      style: AppTypography.headingMedium.copyWith(
                        color: AppColors.forestGreen,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActions() {
    return Column(
      children: [
        _ActionRow(
          icon: Icons.flag_outlined,
          title: 'Inspect Merchant Reports',
          subtitle: 'Review customer reports against merchants (${_stats?.pendingReports ?? 0} pending)',
          onTap: () => widget.onNavigateTab?.call(2),
        ),
        const SizedBox(height: 10),
        _ActionRow(
          icon: Icons.verified_user_outlined,
          title: 'Verify Merchants',
          subtitle: 'Approve or revoke business verification',
          onTap: () => widget.onNavigateTab?.call(1),
        ),
        const SizedBox(height: 10),
        _ActionRow(
          icon: Icons.restaurant_menu_outlined,
          title: 'Moderate Food Listings',
          subtitle: 'Hide or remove inappropriate listings',
          onTap: () => widget.onNavigateTab?.call(3),
        ),
        const SizedBox(height: 10),
        _ActionRow(
          icon: Icons.manage_accounts_outlined,
          title: 'Manage Users',
          subtitle: 'Browse customers and merchant accounts',
          onTap: () => widget.onNavigateTab?.call(4),
        ),
      ],
    );
  }
}

class _AdminStatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String subtitle;
  final Color color;

  const _AdminStatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.subtitle,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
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
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const Spacer(),
              Text(
                value,
                style: AppTypography.headingLarge.copyWith(color: color),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(label, style: AppTypography.labelLarge),
          const SizedBox(height: 2),
          Text(subtitle, style: AppTypography.bodySmall),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ActionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.forestGreen, size: 24),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTypography.labelLarge),
                  Text(subtitle, style: AppTypography.bodySmall),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.secondaryText),
          ],
        ),
      ),
    );
  }
}
