import 'package:savefood/shared/models/food_model.dart';
import 'package:savefood/shared/models/user_model.dart';

class MerchantReviewModel {
  final int id;
  final int customerId;
  final int merchantId;
  final int? orderId;
  final int rating;
  final String? comment;
  final String customerName;
  final DateTime createdAt;

  MerchantReviewModel({
    required this.id,
    required this.customerId,
    required this.merchantId,
    this.orderId,
    required this.rating,
    this.comment,
    required this.customerName,
    required this.createdAt,
  });

  factory MerchantReviewModel.fromJson(Map<String, dynamic> json) {
    return MerchantReviewModel(
      id: json['id'],
      customerId: json['customer_id'],
      merchantId: json['merchant_id'],
      orderId: json['order_id'],
      rating: json['rating'] ?? 5,
      comment: json['comment'],
      customerName: json['customer']?['name'] ?? 'Customer',
      createdAt: DateTime.parse(json['created_at']),
    );
  }
}

class MerchantPublicDetail {
  final UserModel merchant;
  final double avgRating;
  final int reviewsCount;
  final bool isFavorited;
  final List<FoodListingModel> foods;
  final List<MerchantReviewModel> reviews;

  MerchantPublicDetail({
    required this.merchant,
    required this.avgRating,
    required this.reviewsCount,
    required this.isFavorited,
    required this.foods,
    required this.reviews,
  });

  factory MerchantPublicDetail.fromJson(Map<String, dynamic> json) {
    final foodsList = json['foods'] as List? ?? [];
    final reviewsList = json['reviews'] as List? ?? [];
    return MerchantPublicDetail(
      merchant: UserModel.fromJson(json['merchant']),
      avgRating: double.tryParse(json['avg_rating'].toString()) ?? 0,
      reviewsCount: json['reviews_count'] ?? 0,
      isFavorited: json['is_favorited'] ?? false,
      foods: foodsList.map((f) => FoodListingModel.fromJson(f)).toList(),
      reviews: reviewsList.map((r) => MerchantReviewModel.fromJson(r)).toList(),
    );
  }
}

class FavoriteMerchantModel {
  final UserModel merchant;
  final int activeListingsCount;
  final double avgRating;
  final int reviewsCount;

  FavoriteMerchantModel({
    required this.merchant,
    required this.activeListingsCount,
    required this.avgRating,
    required this.reviewsCount,
  });

  factory FavoriteMerchantModel.fromJson(Map<String, dynamic> json) {
    return FavoriteMerchantModel(
      merchant: UserModel.fromJson(json),
      activeListingsCount: json['food_listings_count'] ?? 0,
      avgRating:
          double.tryParse((json['reviews_received_avg_rating'] ?? 0).toString()) ?? 0,
      reviewsCount: json['reviews_received_count'] ?? 0,
    );
  }
}

class FavoritesData {
  final List<FoodListingModel> foods;
  final List<FavoriteMerchantModel> merchants;
  final Set<int> favoriteFoodIds;
  final Set<int> favoriteMerchantIds;

  FavoritesData({
    required this.foods,
    required this.merchants,
    required this.favoriteFoodIds,
    required this.favoriteMerchantIds,
  });

  factory FavoritesData.fromJson(Map<String, dynamic> json) {
    final foodsList = json['foods'] as List? ?? [];
    final merchantsList = json['merchants'] as List? ?? [];
    final foodIds = (json['favorite_food_ids'] as List? ?? [])
        .map((e) => int.parse(e.toString()))
        .toSet();
    final merchantIds = (json['favorite_merchant_ids'] as List? ?? [])
        .map((e) => int.parse(e.toString()))
        .toSet();

    return FavoritesData(
      foods: foodsList.map((f) => FoodListingModel.fromJson(f)).toList(),
      merchants:
          merchantsList.map((m) => FavoriteMerchantModel.fromJson(m)).toList(),
      favoriteFoodIds: foodIds,
      favoriteMerchantIds: merchantIds,
    );
  }
}

class MerchantReportModel {
  final int id;
  final int customerId;
  final int merchantId;
  final String reason;
  final String description;
  final String status;
  final String? adminNotes;
  final UserModel? customer;
  final UserModel? merchant;
  final String? reviewerName;
  final DateTime? reviewedAt;
  final DateTime createdAt;

  MerchantReportModel({
    required this.id,
    required this.customerId,
    required this.merchantId,
    required this.reason,
    required this.description,
    required this.status,
    this.adminNotes,
    this.customer,
    this.merchant,
    this.reviewerName,
    this.reviewedAt,
    required this.createdAt,
  });

  factory MerchantReportModel.fromJson(Map<String, dynamic> json) {
    return MerchantReportModel(
      id: json['id'],
      customerId: json['customer_id'],
      merchantId: json['merchant_id'],
      reason: json['reason'] ?? '',
      description: json['description'] ?? '',
      status: json['status'] ?? 'pending',
      adminNotes: json['admin_notes'],
      customer: json['customer'] != null
          ? UserModel.fromJson({
              ...json['customer'],
              'email': json['customer']['email'] ?? '',
              'role': json['customer']['role'] ?? 'customer',
            })
          : null,
      merchant: json['merchant'] != null
          ? UserModel.fromJson({
              ...json['merchant'],
              'email': json['merchant']['email'] ?? '',
              'role': json['merchant']['role'] ?? 'merchant',
            })
          : null,
      reviewerName: json['reviewer']?['name'],
      reviewedAt: json['reviewed_at'] != null
          ? DateTime.parse(json['reviewed_at'])
          : null,
      createdAt: DateTime.parse(json['created_at']),
    );
  }

  String get statusLabel {
    switch (status) {
      case 'pending':
        return 'Pending';
      case 'reviewed':
        return 'Reviewed';
      case 'resolved':
        return 'Resolved';
      case 'dismissed':
        return 'Dismissed';
      default:
        return status;
    }
  }
}
