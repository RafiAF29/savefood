import 'package:flutter/material.dart';
import 'package:savefood/core/constants/app_colors.dart';
import 'package:savefood/core/theme/app_typography.dart';
import 'package:savefood/features/merchant/merchant_service.dart';
import 'package:savefood/shared/models/feedback_model.dart';

class MerchantReviewsScreen extends StatefulWidget {
  const MerchantReviewsScreen({super.key});

  @override
  State<MerchantReviewsScreen> createState() => _MerchantReviewsScreenState();
}

class _MerchantReviewsScreenState extends State<MerchantReviewsScreen> {
  final MerchantService _service = MerchantService();

  double _avgRating = 0;
  int _reviewsCount = 0;
  List<MerchantReviewModel> _reviews = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadReviews();
  }

  Future<void> _loadReviews() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final data = await _service.getMyReviews();
      final list = data['reviews'] as List? ?? [];
      if (!mounted) return;
      setState(() {
        _avgRating = double.tryParse(data['avg_rating'].toString()) ?? 0;
        _reviewsCount = data['reviews_count'] ?? 0;
        _reviews = list.map((r) => MerchantReviewModel.fromJson(r)).toList();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softCream,
      appBar: AppBar(
        title: const Text('Customer Reviews'),
        backgroundColor: AppColors.forestGreen,
        foregroundColor: AppColors.white,
        automaticallyImplyLeading: false,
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
                        onPressed: _loadReviews,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadReviews,
                  color: AppColors.forestGreen,
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      _buildRatingSummary(),
                      const SizedBox(height: 20),
                      if (_reviews.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(28),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            children: [
                              Icon(Icons.rate_review_outlined,
                                  size: 48,
                                  color: AppColors.secondaryText
                                      .withValues(alpha: 0.5)),
                              const SizedBox(height: 12),
                              Text('No customer reviews yet',
                                  style: AppTypography.headingSmall),
                              const SizedBox(height: 4),
                              Text(
                                'Reviews from customers will appear here.',
                                style: AppTypography.bodySmall,
                              ),
                            ],
                          ),
                        )
                      else
                        ..._reviews.map(_buildReviewCard),
                    ],
                  ),
                ),
    );
  }

  Widget _buildRatingSummary() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.accentOrange.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.star,
                color: AppColors.accentOrange, size: 32),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _avgRating.toStringAsFixed(1),
                style: AppTypography.displayMedium.copyWith(
                  color: AppColors.deepGreen,
                ),
              ),
              Text(
                'Based on $_reviewsCount customer review${_reviewsCount == 1 ? '' : 's'}',
                style: AppTypography.bodySmall,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReviewCard(MerchantReviewModel review) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
              Text(review.customerName, style: AppTypography.labelLarge),
              Row(
                children: List.generate(
                  5,
                  (i) => Icon(
                    i < review.rating ? Icons.star : Icons.star_border,
                    color: AppColors.accentOrange,
                    size: 18,
                  ),
                ),
              ),
            ],
          ),
          if (review.comment != null && review.comment!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(review.comment!, style: AppTypography.bodyMedium),
          ],
          const SizedBox(height: 8),
          Text(
            '${review.createdAt.day}/${review.createdAt.month}/${review.createdAt.year}',
            style: AppTypography.bodySmall,
          ),
        ],
      ),
    );
  }
}
