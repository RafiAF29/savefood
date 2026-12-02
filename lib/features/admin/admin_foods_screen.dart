import 'package:flutter/material.dart';
import 'package:savefood/core/constants/app_colors.dart';
import 'package:savefood/core/theme/app_typography.dart';
import 'package:savefood/features/admin/admin_service.dart';
import 'package:savefood/shared/models/food_model.dart';
import 'package:savefood/shared/widgets/food_card.dart';

class AdminFoodsScreen extends StatefulWidget {
  const AdminFoodsScreen({super.key});

  @override
  State<AdminFoodsScreen> createState() => _AdminFoodsScreenState();
}

class _AdminFoodsScreenState extends State<AdminFoodsScreen> {
  final AdminService _adminService = AdminService();
  final TextEditingController _searchController = TextEditingController();

  List<FoodListingModel> _foods = [];
  bool _isLoading = true;
  String? _error;
  bool? _activeFilter;

  @override
  void initState() {
    super.initState();
    _loadFoods();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadFoods() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final list = await _adminService.getFoods(
        search: _searchController.text.trim(),
        isActive: _activeFilter,
      );
      if (!mounted) return;
      setState(() => _foods = list);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleFood(FoodListingModel food) async {
    try {
      await _adminService.toggleFood(food.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            food.isActive ? 'Listing hidden' : 'Listing activated',
          ),
        ),
      );
      _loadFoods();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  Future<void> _deleteFood(FoodListingModel food) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Listing'),
        content: Text('Permanently delete "${food.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await _adminService.deleteFood(food.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Listing removed')),
      );
      _loadFoods();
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
        title: const Text('Moderate Listings'),
        backgroundColor: AppColors.forestGreen,
        foregroundColor: AppColors.white,
        automaticallyImplyLeading: false,
      ),
      body: Column(
        children: [
          _buildSearchAndFilter(),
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
                              onPressed: _loadFoods,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    : _foods.isEmpty
                        ? Center(
                            child: Text(
                              'No listings found',
                              style: AppTypography.bodyMedium,
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _loadFoods,
                            color: AppColors.forestGreen,
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                              itemCount: _foods.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) =>
                                  _buildFoodTile(_foods[index]),
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilter() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
      child: Column(
        children: [
          TextField(
            controller: _searchController,
            onSubmitted: (_) => _loadFoods(),
            decoration: InputDecoration(
              hintText: 'Search food listings...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        _loadFoods();
                      },
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _filterChip('All', null),
              const SizedBox(width: 8),
              _filterChip('Active', true),
              const SizedBox(width: 8),
              _filterChip('Hidden', false),
            ],
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String label, bool? value) {
    final selected = _activeFilter == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (isSelected) {
        if (isSelected) {
          setState(() => _activeFilter = value);
          _loadFoods();
        }
      },
      selectedColor: AppColors.forestGreen,
      labelStyle: TextStyle(
        color: selected ? AppColors.white : AppColors.deepGreen,
        fontSize: 12,
      ),
      backgroundColor: AppColors.white,
      showCheckmark: false,
    );
  }

  Widget _buildFoodTile(FoodListingModel food) {
    final merchantName =
        food.merchant?.businessName ?? food.merchant?.name ?? 'Unknown merchant';

    return Container(
      padding: const EdgeInsets.all(14),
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
                    Text(food.name, style: AppTypography.labelLarge),
                    const SizedBox(height: 2),
                    Text(merchantName, style: AppTypography.bodySmall),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: food.isActive
                      ? AppColors.forestGreen.withValues(alpha: 0.1)
                      : Colors.grey.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  food.isActive ? 'Active' : 'Hidden',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: food.isActive
                        ? AppColors.forestGreen
                        : AppColors.secondaryText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${PriceFormatter.format(food.discountedPrice)} • Stock: ${food.stock} • ${food.pickupTimeLeft}',
            style: AppTypography.bodySmall,
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                onPressed: () => _toggleFood(food),
                icon: Icon(
                  food.isActive
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 16,
                ),
                label: Text(food.isActive ? 'Hide' : 'Show'),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: () => _deleteFood(food),
                icon: const Icon(Icons.delete_outline,
                    size: 16, color: AppColors.error),
                label: const Text('Delete',
                    style: TextStyle(color: AppColors.error)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
