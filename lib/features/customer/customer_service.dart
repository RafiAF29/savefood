import 'package:savefood/core/network/api_client.dart';
import 'package:savefood/shared/models/feedback_model.dart';

class CustomerService {
  final ApiClient _api = ApiClient();

  Future<FavoritesData> getFavorites() async {
    final response = await _api.get('/customer/favorites', auth: true);
    return FavoritesData.fromJson(response);
  }

  Future<bool> toggleFoodFavorite(int foodId) async {
    final response =
        await _api.post('/customer/favorites/foods/$foodId', auth: true);
    return response['is_favorited'] ?? false;
  }

  Future<bool> toggleMerchantFavorite(int merchantId) async {
    final response =
        await _api.post('/customer/favorites/merchants/$merchantId', auth: true);
    return response['is_favorited'] ?? false;
  }

  Future<MerchantPublicDetail> getMerchantPublicDetail(int merchantId) async {
    final response = await _api.get('/merchants/$merchantId', auth: true);
    return MerchantPublicDetail.fromJson(response);
  }

  Future<MerchantReviewModel> submitReview({
    required int merchantId,
    required int rating,
    String? comment,
    int? orderId,
  }) async {
    final body = <String, dynamic>{
      'rating': rating,
    };
    if (comment != null && comment.trim().isNotEmpty) {
      body['comment'] = comment.trim();
    }
    if (orderId != null) {
      body['order_id'] = orderId;
    }

    final response = await _api.post(
      '/customer/merchants/$merchantId/reviews',
      body: body,
      auth: true,
    );
    return MerchantReviewModel.fromJson(response['review']);
  }

  Future<MerchantReportModel> submitReport({
    required int merchantId,
    required String reason,
    required String description,
  }) async {
    final response = await _api.post(
      '/customer/merchants/$merchantId/reports',
      body: {
        'reason': reason,
        'description': description,
      },
      auth: true,
    );
    return MerchantReportModel.fromJson(response['report']);
  }
}
