import 'package:flutter/material.dart';
import 'package:savefood/core/constants/api_constants.dart';
import 'package:savefood/core/constants/app_colors.dart';
import 'package:savefood/core/theme/app_typography.dart';
import 'package:savefood/features/customer/customer_service.dart';
import 'package:savefood/features/food/food_detail_screen.dart';
import 'package:savefood/features/merchant/merchant_public_screen.dart';
import 'package:savefood/shared/models/feedback_model.dart';
import 'package:savefood/shared/widgets/food_card.dart';

class CustomerFavoritesScreen extends StatefulWidget {
  const CustomerFavoritesScreen({super.key});

  @override
  State<CustomerFavoritesScreen> createState() =>
      _CustomerFavoritesScreenState();
}

class _CustomerFavoritesScreenState extends State<CustomerFavoritesScreen>
    with SingleTickerProviderStateMixin {
  final CustomerService _customerService = CustomerService();
  late TabController _tabController;

  FavoritesData? _favorites;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadFavorites();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadFavorites() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final data = await _customerService.getFavorites();
      if (!mounted) return;
      setState(() => _favorites = data);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _removeMerchantFavorite(int merchantId) async {
    try {
      await _customerService.toggleMerchantFavorite(merchantId);
      _loadFavorites();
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
        title: const Text('My Favorites'),
        backgroundColor: AppColors.forestGreen,
        foregroundColor: AppColors.white,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.accentOrange,
          labelColor: AppColors.white,
          unselectedLabelColor: AppColors.white.withValues(alpha: 0.7),
          tabs: const [
            Tab(icon: Icon(Icons.fastfood_outlined), text: 'Foods'),
            Tab(icon: Icon(Icons.storefront_outlined), text: 'Merchants'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.forestGreen),
            )
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: _loadFavorites,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildFoodsTab(),
                    _buildMerchantsTab(),
                  ],
                ),
    );
  }

  Widget _buildFoodsTab() {
    final foods = _favorites?.foods ?? [];
    if (foods.isEmpty) {
      return _buildEmpty(
        Icons.favorite_border,
        'No favorite foods yet',
        'Tap the heart icon on any food detail to save it here.',
      );
    }

    return RefreshIndicator(
      onRefresh: _loadFavorites,
      color: AppColors.forestGreen,
      child: GridView.builder(
        padding: const EdgeInsets.all(20),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.72,
        ),
        itemCount: foods.length,
        itemBuilder: (context, index) {
          final food = foods[index];
          return FoodCard(
            name: food.name,
            merchantName:
                food.merchant?.businessName ?? food.merchant?.name ?? '',
            originalPrice: food.originalPrice,
            discountedPrice: food.discountedPrice,
            discountPercentage: food.discountPercentage,
            stock: food.stock,
            pickupTimeLeft: food.pickupTimeLeft,
            imageUrl: ApiConstants.resolveImageUrl(food.image),
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => FoodDetailScreen(foodId: food.id),
                ),
              );
              _loadFavorites();
            },
          );
        },
      ),
    );
  }

  Widget _buildMerchantsTab() {
    final merchants = _favorites?.merchants ?? [];
    if (merchants.isEmpty) {
      return _buildEmpty(
        Icons.storefront_outlined,
        'No favorite merchants yet',
        'Open a merchant page and tap the heart icon to follow them.',
      );
    }

    return RefreshIndicator(
      onRefresh: _loadFavorites,
      color: AppColors.forestGreen,
      child: ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: merchants.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final item = merchants[index];
          final profile = item.merchant.merchantProfile;
          final name = profile?.businessName ?? item.merchant.name;

          return InkWell(
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      MerchantPublicScreen(merchantId: item.merchant.id),
                ),
              );
              _loadFavorites();
            },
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
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.forestGreen.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.store,
                      color: AppColors.forestGreen,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                name,
                                style: AppTypography.labelLarge,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (profile?.isVerified == true) ...[
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.verified,
                                size: 16,
                                color: AppColors.forestGreen,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.star,
                                size: 14, color: AppColors.accentOrange),
                            const SizedBox(width: 4),
                            Text(
                              '${item.avgRating.toStringAsFixed(1)} (${item.reviewsCount}) • ${item.activeListingsCount} active',
                              style: AppTypography.bodySmall,
                            ),
                          ],
                        ),
                        if (profile?.address != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            profile!.address!,
                            style: AppTypography.bodySmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.favorite, color: AppColors.error),
                    onPressed: () => _removeMerchantFavorite(item.merchant.id),
                    tooltip: 'Remove favorite',
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmpty(IconData icon, String title, String subtitle) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 60, color: AppColors.secondaryText.withValues(alpha: 0.5)),
            const SizedBox(height: 16),
            Text(title, style: AppTypography.headingSmall),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: AppTypography.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
