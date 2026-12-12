import 'package:flutter/material.dart';
import 'package:savefood/core/constants/api_constants.dart';
import 'package:savefood/core/constants/app_colors.dart';
import 'package:savefood/core/theme/app_typography.dart';
import 'package:savefood/features/customer/customer_service.dart';
import 'package:savefood/features/food/food_detail_screen.dart';
import 'package:savefood/shared/models/feedback_model.dart';
import 'package:savefood/shared/widgets/food_card.dart';

class MerchantPublicScreen extends StatefulWidget {
  final int merchantId;
  final int? orderId;

  const MerchantPublicScreen({
    super.key,
    required this.merchantId,
    this.orderId,
  });

  @override
  State<MerchantPublicScreen> createState() => _MerchantPublicScreenState();
}

class _MerchantPublicScreenState extends State<MerchantPublicScreen> {
  final CustomerService _customerService = CustomerService();

  MerchantPublicDetail? _detail;
  bool _isFavorited = false;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadMerchant();
  }

  Future<void> _loadMerchant() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final detail =
          await _customerService.getMerchantPublicDetail(widget.merchantId);
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _isFavorited = detail.isFavorited;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleFavorite() async {
    try {
      final fav =
          await _customerService.toggleMerchantFavorite(widget.merchantId);
      if (!mounted) return;
      setState(() => _isFavorited = fav);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            fav ? 'Added merchant to favorites' : 'Removed from favorites',
          ),
          backgroundColor: AppColors.forestGreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  Future<void> _showReviewDialog() async {
    int selectedRating = 5;
    final commentController = TextEditingController();
    bool isSubmitting = false;

    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Review Merchant'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('How was your experience with this merchant?'),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) {
                  final star = index + 1;
                  return IconButton(
                    icon: Icon(
                      star <= selectedRating ? Icons.star : Icons.star_border,
                      color: AppColors.accentOrange,
                      size: 32,
                    ),
                    onPressed: () =>
                        setDialogState(() => selectedRating = star),
                  );
                }),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: commentController,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Write your review (optional)...',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: isSubmitting ? null : () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: isSubmitting
                  ? null
                  : () async {
                      setDialogState(() => isSubmitting = true);
                      try {
                        await _customerService.submitReview(
                          merchantId: widget.merchantId,
                          rating: selectedRating,
                          comment: commentController.text,
                          orderId: widget.orderId,
                        );
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } catch (e) {
                        setDialogState(() => isSubmitting = false);
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(content: Text('Error: $e')),
                          );
                        }
                      }
                    },
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );

    if (submitted == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Thank you! Your review has been sent.'),
          backgroundColor: AppColors.forestGreen,
        ),
      );
      _loadMerchant();
    }
  }

  Future<void> _showReportDialog() async {
    final reasons = [
      'Food quality / expired item',
      'Merchant closed during pickup hours',
      'Misleading price or description',
      'Unprofessional behavior',
      'Other issue',
    ];
    String selectedReason = reasons.first;
    final descController = TextEditingController();
    bool isSubmitting = false;

    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Report Merchant'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Reports are sent directly to SaveFood Admin for investigation.',
                  style: AppTypography.bodySmall,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedReason,
                  isExpanded: true,
                  items: reasons
                      .map((r) => DropdownMenuItem(
                            value: r,
                            child: Text(r, style: const TextStyle(fontSize: 13)),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => selectedReason = v);
                  },
                  decoration: const InputDecoration(
                    labelText: 'Reason',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descController,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Details',
                    hintText: 'Describe the issue you experienced...',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSubmitting ? null : () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: AppColors.white,
              ),
              onPressed: isSubmitting
                  ? null
                  : () async {
                      if (descController.text.trim().isEmpty) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(
                              content: Text('Please provide report details.')),
                        );
                        return;
                      }
                      setDialogState(() => isSubmitting = true);
                      try {
                        await _customerService.submitReport(
                          merchantId: widget.merchantId,
                          reason: selectedReason,
                          description: descController.text.trim(),
                        );
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } catch (e) {
                        setDialogState(() => isSubmitting = false);
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(content: Text('Error: $e')),
                          );
                        }
                      }
                    },
              child: const Text('Send Report'),
            ),
          ],
        ),
      ),
    );

    if (submitted == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Report submitted to Admin.'),
          backgroundColor: AppColors.forestGreen,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = _detail?.merchant.merchantProfile;
    final storeName = profile?.businessName ?? _detail?.merchant.name ?? 'Merchant';

    return Scaffold(
      backgroundColor: AppColors.softCream,
      appBar: AppBar(
        title: Text(storeName),
        backgroundColor: AppColors.forestGreen,
        foregroundColor: AppColors.white,
        actions: _detail != null
            ? [
                IconButton(
                  onPressed: _toggleFavorite,
                  icon: Icon(
                    _isFavorited ? Icons.favorite : Icons.favorite_border,
                    color: _isFavorited ? AppColors.accentOrange : AppColors.white,
                  ),
                  tooltip: 'Favorite Merchant',
                ),
                IconButton(
                  onPressed: _showReportDialog,
                  icon: const Icon(Icons.flag_outlined),
                  tooltip: 'Report Merchant',
                ),
              ]
            : null,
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
                        onPressed: _loadMerchant,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadMerchant,
                  color: AppColors.forestGreen,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildMerchantInfoCard(storeName),
                        const SizedBox(height: 20),
                        _buildActionButtons(),
                        const SizedBox(height: 24),
                        Text('Available Foods', style: AppTypography.headingSmall),
                        const SizedBox(height: 12),
                        _buildFoodsSection(),
                        const SizedBox(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Customer Reviews (${_detail!.reviewsCount})',
                              style: AppTypography.headingSmall,
                            ),
                            TextButton.icon(
                              onPressed: _showReviewDialog,
                              icon: const Icon(Icons.rate_review_outlined,
                                  size: 18),
                              label: const Text('Add Review'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _buildReviewsSection(),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildMerchantInfoCard(String storeName) {
    final profile = _detail!.merchant.merchantProfile;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.forestGreen.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.store,
                    color: AppColors.forestGreen, size: 28),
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
                            storeName,
                            style: AppTypography.headingSmall,
                          ),
                        ),
                        if (profile?.isVerified == true) ...[
                          const SizedBox(width: 6),
                          const Icon(Icons.verified,
                              color: AppColors.forestGreen, size: 18),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.star,
                            color: AppColors.accentOrange, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          '${_detail!.avgRating.toStringAsFixed(1)} • ${_detail!.reviewsCount} reviews',
                          style: AppTypography.bodySmall,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (profile?.businessDescription != null &&
              profile!.businessDescription!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(profile.businessDescription!, style: AppTypography.bodyMedium),
          ],
          if (profile?.address != null && profile!.address!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.location_on_outlined,
                    size: 16, color: AppColors.forestGreen),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(profile.address!, style: AppTypography.bodySmall),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _showReviewDialog,
            icon: const Icon(Icons.star_outline, color: AppColors.forestGreen),
            label: const Text('Give Review'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _showReportDialog,
            icon: const Icon(Icons.flag_outlined, color: AppColors.error),
            label: const Text(
              'Report',
              style: TextStyle(color: AppColors.error),
            ),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.error),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFoodsSection() {
    final foods = _detail!.foods;
    if (foods.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Text(
          'No active food listings from this merchant right now.',
          style: AppTypography.bodySmall,
          textAlign: TextAlign.center,
        ),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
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
          merchantName: food.merchant?.businessName ?? food.merchant?.name ?? '',
          originalPrice: food.originalPrice,
          discountedPrice: food.discountedPrice,
          discountPercentage: food.discountPercentage,
          stock: food.stock,
          pickupTimeLeft: food.pickupTimeLeft,
          imageUrl: ApiConstants.resolveImageUrl(food.image),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => FoodDetailScreen(foodId: food.id),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildReviewsSection() {
    final reviews = _detail!.reviews;
    if (reviews.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Text(
          'No reviews yet. Be the first to review!',
          style: AppTypography.bodySmall,
          textAlign: TextAlign.center,
        ),
      );
    }

    return Column(
      children: reviews.map((review) {
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 10),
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
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(review.customerName, style: AppTypography.labelMedium),
                  Row(
                    children: List.generate(
                      5,
                      (i) => Icon(
                        i < review.rating ? Icons.star : Icons.star_border,
                        color: AppColors.accentOrange,
                        size: 16,
                      ),
                    ),
                  ),
                ],
              ),
              if (review.comment != null && review.comment!.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(review.comment!, style: AppTypography.bodyMedium),
              ],
            ],
          ),
        );
      }).toList(),
    );
  }
}
