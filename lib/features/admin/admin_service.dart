import 'package:savefood/core/network/api_client.dart';
import 'package:savefood/shared/models/feedback_model.dart';
import 'package:savefood/shared/models/food_model.dart';
import 'package:savefood/shared/models/order_model.dart';
import 'package:savefood/shared/models/user_model.dart';

class AdminStats {
  final int totalUsers;
  final int totalCustomers;
  final int totalMerchants;
  final int verifiedMerchants;
  final int unverifiedMerchants;
  final int totalListings;
  final int activeListings;
  final int totalOrders;
  final int pendingOrders;
  final int completedOrders;
  final double totalRevenue;
  final int pendingReports;
  final int totalReports;

  AdminStats({
    required this.totalUsers,
    required this.totalCustomers,
    required this.totalMerchants,
    required this.verifiedMerchants,
    required this.unverifiedMerchants,
    required this.totalListings,
    required this.activeListings,
    required this.totalOrders,
    required this.pendingOrders,
    required this.completedOrders,
    required this.totalRevenue,
    this.pendingReports = 0,
    this.totalReports = 0,
  });

  factory AdminStats.fromJson(Map<String, dynamic> json) {
    return AdminStats(
      totalUsers: json['total_users'] ?? 0,
      totalCustomers: json['total_customers'] ?? 0,
      totalMerchants: json['total_merchants'] ?? 0,
      verifiedMerchants: json['verified_merchants'] ?? 0,
      unverifiedMerchants: json['unverified_merchants'] ?? 0,
      totalListings: json['total_listings'] ?? 0,
      activeListings: json['active_listings'] ?? 0,
      totalOrders: json['total_orders'] ?? 0,
      pendingOrders: json['pending_orders'] ?? 0,
      completedOrders: json['completed_orders'] ?? 0,
      totalRevenue: double.tryParse(json['total_revenue'].toString()) ?? 0,
      pendingReports: json['pending_reports'] ?? 0,
      totalReports: json['total_reports'] ?? 0,
    );
  }
}

class AdminMerchantItem {
  final UserModel user;
  final int foodListingsCount;

  AdminMerchantItem({
    required this.user,
    required this.foodListingsCount,
  });

  factory AdminMerchantItem.fromJson(Map<String, dynamic> json) {
    return AdminMerchantItem(
      user: UserModel.fromJson(json),
      foodListingsCount: json['food_listings_count'] ?? 0,
    );
  }

  bool get isVerified => user.merchantProfile?.isVerified ?? false;
  String get displayName => user.merchantProfile?.businessName ?? user.name;
}

class AdminService {
  final ApiClient _api = ApiClient();

  Future<AdminStats> getDashboard() async {
    final response = await _api.get('/admin/dashboard', auth: true);
    return AdminStats.fromJson(response['stats']);
  }

  Future<List<UserModel>> getUsers({String? role, String? search}) async {
    final params = <String>[];
    if (role != null && role.isNotEmpty) params.add('role=$role');
    if (search != null && search.isNotEmpty) {
      params.add('search=${Uri.encodeComponent(search)}');
    }

    var endpoint = '/admin/users';
    if (params.isNotEmpty) endpoint += '?${params.join('&')}';

    final response = await _api.get(endpoint, auth: true);
    final List list = response['users'] ?? [];
    return list.map((u) => UserModel.fromJson(u)).toList();
  }

  Future<void> deleteUser(int id) async {
    await _api.delete('/admin/users/$id', auth: true);
  }

  Future<List<AdminMerchantItem>> getMerchants({bool? verified}) async {
    var endpoint = '/admin/merchants';
    if (verified != null) {
      endpoint += '?verified=${verified ? '1' : '0'}';
    }

    final response = await _api.get(endpoint, auth: true);
    final List list = response['merchants'] ?? [];
    return list.map((m) => AdminMerchantItem.fromJson(m)).toList();
  }

  Future<UserModel> verifyMerchant(int id, {bool? isVerified}) async {
    final body = <String, dynamic>{};
    if (isVerified != null) {
      body['is_verified'] = isVerified;
    }

    final response = await _api.patch(
      '/admin/merchants/$id/verify',
      body: body.isEmpty ? null : body,
      auth: true,
    );
    return UserModel.fromJson(response['merchant']);
  }

  Future<List<FoodListingModel>> getFoods({
    String? search,
    bool? isActive,
  }) async {
    final params = <String>[];
    if (search != null && search.isNotEmpty) {
      params.add('search=${Uri.encodeComponent(search)}');
    }
    if (isActive != null) {
      params.add('is_active=${isActive ? '1' : '0'}');
    }

    var endpoint = '/admin/foods';
    if (params.isNotEmpty) endpoint += '?${params.join('&')}';

    final response = await _api.get(endpoint, auth: true);
    final List list = response['foods'] ?? [];
    return list.map((f) => FoodListingModel.fromJson(f)).toList();
  }

  Future<FoodListingModel> toggleFood(int id) async {
    final response = await _api.patch('/admin/foods/$id/toggle', auth: true);
    return FoodListingModel.fromJson(response['food']);
  }

  Future<void> deleteFood(int id) async {
    await _api.delete('/admin/foods/$id', auth: true);
  }

  Future<List<OrderModel>> getOrders({String? status}) async {
    var endpoint = '/admin/orders';
    if (status != null && status.isNotEmpty) {
      endpoint += '?status=$status';
    }

    final response = await _api.get(endpoint, auth: true);
    final List list = response['orders'] ?? [];
    return list.map((o) => OrderModel.fromJson(o)).toList();
  }

  Future<List<MerchantReportModel>> getReports({String? status}) async {
    var endpoint = '/admin/reports';
    if (status != null && status.isNotEmpty) {
      endpoint += '?status=$status';
    }

    final response = await _api.get(endpoint, auth: true);
    final List list = response['reports'] ?? [];
    return list.map((r) => MerchantReportModel.fromJson(r)).toList();
  }

  Future<MerchantReportModel> updateReportStatus(
    int id, {
    required String status,
    String? adminNotes,
  }) async {
    final body = <String, dynamic>{'status': status};
    if (adminNotes != null && adminNotes.trim().isNotEmpty) {
      body['admin_notes'] = adminNotes.trim();
    }

    final response =
        await _api.patch('/admin/reports/$id', body: body, auth: true);
    return MerchantReportModel.fromJson(response['report']);
  }
}
