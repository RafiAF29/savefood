import 'package:flutter/material.dart';
import 'package:savefood/core/constants/app_colors.dart';
import 'package:savefood/core/theme/app_typography.dart';
import 'package:savefood/features/authentication/auth_service.dart';
import 'package:savefood/features/authentication/login_screen.dart';
import 'package:savefood/features/customer/customer_favorites_screen.dart';
import 'package:savefood/features/order/order_detail_screen.dart';
import 'package:savefood/features/order/order_history_screen.dart';
import 'package:savefood/features/order/order_service.dart';
import 'package:savefood/shared/models/order_model.dart';
import 'package:savefood/shared/models/user_model.dart';
import 'package:savefood/shared/widgets/food_card.dart';
import 'package:savefood/shared/widgets/sf_button.dart';
import 'package:savefood/shared/widgets/sf_text_field.dart';

class CustomerProfileScreen extends StatefulWidget {
  const CustomerProfileScreen({super.key});

  @override
  State<CustomerProfileScreen> createState() => _CustomerProfileScreenState();
}

class _CustomerProfileScreenState extends State<CustomerProfileScreen> {
  final AuthService _authService = AuthService();
  final OrderService _orderService = OrderService();

  UserModel? _user;
  List<OrderModel> _recentOrders = [];
  bool _isLoading = true;
  bool _profileUpdated = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        _authService.getUser(),
        _orderService.getCustomerOrders().catchError((_) => <OrderModel>[]),
      ]);

      if (!mounted) return;
      setState(() {
        _user = results[0] as UserModel?;
        _recentOrders = (results[1] as List<OrderModel>).take(3).toList();
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _showEditProfileDialog() async {
    if (_user == null) return;
    final nameController = TextEditingController(text: _user!.name);
    final phoneController = TextEditingController(text: _user!.phone ?? '');
    final formKey = GlobalKey<FormState>();
    bool isSaving = false;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.softCream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            24,
            24,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Edit Profile', style: AppTypography.headingMedium),
                const SizedBox(height: 16),
                SfTextField(
                  label: 'Full Name',
                  hintText: 'Enter your full name',
                  controller: nameController,
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Name is required' : null,
                ),
                const SizedBox(height: 16),
                SfTextField(
                  label: 'Phone Number',
                  hintText: '08xxxxxxxxxx',
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 24),
                SfButton(
                  text: 'Save Changes',
                  isLoading: isSaving,
                  width: double.infinity,
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    setModalState(() => isSaving = true);
                    try {
                      final updated = await _authService.updateProfile(
                        name: nameController.text.trim(),
                        phone: phoneController.text.trim(),
                      );
                      if (mounted) {
                        setState(() {
                          _user = updated;
                          _profileUpdated = true;
                        });
                      }
                      if (ctx.mounted) Navigator.pop(ctx, true);
                    } catch (e) {
                      setModalState(() => isSaving = false);
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(content: Text('Error: $e')),
                        );
                      }
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile updated successfully'),
          backgroundColor: AppColors.forestGreen,
        ),
      );
    }
  }

  Future<void> _handleLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log Out'),
        content: const Text('Are you sure you want to log out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child:
                const Text('Log Out', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _authService.logout();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.pop(context, _profileUpdated);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.softCream,
        appBar: AppBar(
          title: const Text('My Profile'),
          backgroundColor: AppColors.forestGreen,
          foregroundColor: AppColors.white,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context, _profileUpdated),
          ),
        ),
        body: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.forestGreen),
              )
            : RefreshIndicator(
                onRefresh: _loadData,
                color: AppColors.forestGreen,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildProfileCard(),
                      const SizedBox(height: 24),
                      _buildMenuSection(),
                      const SizedBox(height: 24),
                      _buildRecentOrders(),
                      const SizedBox(height: 32),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _handleLogout,
                          icon: const Icon(Icons.logout, color: AppColors.error),
                          label: const Text(
                            'Log Out',
                            style: TextStyle(
                              color: AppColors.error,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.error),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildProfileCard() {
    final name = _user?.name ?? 'Customer';
    final email = _user?.email ?? '-';
    final phone = _user?.phone;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: AppColors.forestGreen.withValues(alpha: 0.12),
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : 'C',
              style: AppTypography.headingMedium.copyWith(
                color: AppColors.forestGreen,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: AppTypography.headingSmall),
                const SizedBox(height: 2),
                Text(email, style: AppTypography.bodySmall),
                if (phone != null && phone.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(phone, style: AppTypography.bodySmall),
                ],
              ],
            ),
          ),
          IconButton(
            onPressed: _showEditProfileDialog,
            icon: const Icon(Icons.edit_outlined, color: AppColors.forestGreen),
            tooltip: 'Edit Profile',
          ),
        ],
      ),
    );
  }

  Widget _buildMenuSection() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          _buildMenuTile(
            icon: Icons.person_outline,
            title: 'Edit Profile',
            subtitle: 'Update your name and phone number',
            onTap: _showEditProfileDialog,
          ),
          const Divider(height: 1, color: AppColors.border),
          _buildMenuTile(
            icon: Icons.receipt_long_outlined,
            title: 'Order History',
            subtitle: 'Track pickup status, QRIS payment & barcodes',
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const OrderHistoryScreen(isCustomer: true),
                ),
              );
              _loadData();
            },
          ),
          const Divider(height: 1, color: AppColors.border),
          _buildMenuTile(
            icon: Icons.favorite_outline,
            title: 'Favorites',
            subtitle: 'Saved surplus foods and favorite merchants',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const CustomerFavoritesScreen(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMenuTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.forestGreen.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: AppColors.forestGreen, size: 22),
      ),
      title: Text(title, style: AppTypography.labelLarge),
      subtitle: Text(subtitle, style: AppTypography.bodySmall),
      trailing:
          const Icon(Icons.chevron_right, color: AppColors.secondaryText),
    );
  }

  Widget _buildRecentOrders() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Recent Orders', style: AppTypography.headingSmall),
            TextButton(
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const OrderHistoryScreen(isCustomer: true),
                  ),
                );
                _loadData();
              },
              child: const Text('See All'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_recentOrders.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              'You have not placed any orders yet.',
              style: AppTypography.bodySmall,
              textAlign: TextAlign.center,
            ),
          )
        else
          ..._recentOrders.map((order) {
            final merchantName = order.merchant?.businessName ??
                order.merchant?.name ??
                'Merchant';
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: ListTile(
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => OrderDetailScreen(
                        orderId: order.id,
                        isCustomer: true,
                      ),
                    ),
                  );
                  _loadData();
                },
                title: Text('#${order.orderNumber}',
                    style: AppTypography.labelMedium),
                subtitle: Text(
                  '$merchantName • ${order.statusLabel}',
                  style: AppTypography.bodySmall,
                ),
                trailing: Text(
                  PriceFormatter.format(order.totalAmount),
                  style: AppTypography.labelMedium.copyWith(
                    color: AppColors.forestGreen,
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }
}
