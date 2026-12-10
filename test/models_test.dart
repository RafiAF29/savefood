import 'package:flutter_test/flutter_test.dart';
import 'package:savefood/features/admin/admin_service.dart';
import 'package:savefood/shared/models/feedback_model.dart';
import 'package:savefood/shared/models/food_model.dart';
import 'package:savefood/shared/models/order_model.dart';
import 'package:savefood/shared/models/user_model.dart';
import 'package:savefood/shared/widgets/food_card.dart';

void main() {
  group('PriceFormatter', () {
    test('formats Indonesian Rupiah with thousand dot separators', () {
      expect(PriceFormatter.format(0), 'Rp 0');
      expect(PriceFormatter.format(15000), 'Rp 15.000');
      expect(PriceFormatter.format(1250000), 'Rp 1.250.000');
    });
  });

  group('UserModel', () {
    test('parses role helpers and merchant profile', () {
      final admin = UserModel.fromJson({
        'id': 1,
        'name': 'Admin',
        'email': 'admin@savefood.com',
        'role': 'admin',
      });
      expect(admin.isAdmin, isTrue);
      expect(admin.isMerchant, isFalse);
      expect(admin.isCustomer, isFalse);

      final merchant = UserModel.fromJson({
        'id': 2,
        'name': 'Rafi',
        'email': 'merchant@savefood.com',
        'role': 'merchant',
        'merchant_profile': {
          'id': 10,
          'business_name': 'Rafi Bakery',
          'address': 'Jl. Merdeka 10',
          'is_verified': true,
        },
      });
      expect(merchant.isMerchant, isTrue);
      expect(merchant.merchantProfile?.businessName, 'Rafi Bakery');
      expect(merchant.merchantProfile?.isVerified, isTrue);
    });
  });

  group('FoodListingModel', () {
    test('calculates discount percentage and expiration status', () {
      final futureDeadline =
          DateTime.now().add(const Duration(hours: 3)).toIso8601String();
      final food = FoodListingModel.fromJson({
        'id': 1,
        'merchant_id': 2,
        'category_id': 1,
        'name': 'Croissant Pack',
        'original_price': '50000.00',
        'discounted_price': '20000.00',
        'stock': 5,
        'pickup_deadline': futureDeadline,
        'is_active': true,
      });

      expect(food.discountPercentage, 60);
      expect(food.isExpired, isFalse);
      expect(food.pickupTimeLeft, contains('left'));
    });

    test('detects expired food listing', () {
      final pastDeadline =
          DateTime.now().subtract(const Duration(minutes: 30)).toIso8601String();
      final food = FoodListingModel.fromJson({
        'id': 2,
        'merchant_id': 2,
        'category_id': 1,
        'name': 'Expired Cake',
        'original_price': '40000.00',
        'discounted_price': '15000.00',
        'stock': 2,
        'pickup_deadline': pastDeadline,
        'is_active': true,
      });

      expect(food.isExpired, isTrue);
      expect(food.pickupTimeLeft, 'Expired');
    });
  });

  group('OrderModel', () {
    test('parses order, items, statusLabel, and status helpers', () {
      final order = OrderModel.fromJson({
        'id': 9,
        'order_number': 'SF-20261202-ABC123',
        'customer_id': 4,
        'merchant_id': 2,
        'status': 'ready',
        'total_amount': '35000.00',
        'created_at': '2026-12-02T10:00:00Z',
        'items': [
          {
            'id': 1,
            'food_listing_id': 3,
            'food_name': 'Roti Sobek',
            'quantity': 2,
            'unit_price': '17500.00',
            'subtotal': '35000.00',
          }
        ],
      });

      expect(order.statusLabel, 'Ready for Pickup');
      expect(order.canCancel, isFalse);
      expect(order.isActive, isTrue);
      expect(order.items.length, 1);
      expect(order.items.first.foodName, 'Roti Sobek');
    });

    test('parses QRIS payment fields and pickup barcode readiness', () {
      final order = OrderModel.fromJson({
        'id': 10,
        'order_number': 'SF-20261211-XYZ999',
        'customer_id': 4,
        'merchant_id': 2,
        'status': 'accepted',
        'total_amount': '25000.00',
        'payment_method': 'qris',
        'payment_status': 'paid',
        'payment_proof': 'payment-proofs/proof.jpg',
        'pickup_code': 'PU-1234ABCD',
        'created_at': '2026-12-11T00:00:00Z',
        'items': [],
      });

      expect(order.isQris, isTrue);
      expect(order.paymentMethodLabel, 'QRIS');
      expect(order.paymentStatusLabel, 'Paid');
      expect(order.hasPaymentProof, isTrue);
      expect(order.hasPickupBarcode, isTrue);
      expect(order.pickupCode, 'PU-1234ABCD');
    });
  });

  group('Feedback & Report Models', () {
    test('parses MerchantReviewModel and MerchantReportModel', () {
      final review = MerchantReviewModel.fromJson({
        'id': 1,
        'customer_id': 3,
        'merchant_id': 2,
        'rating': 5,
        'comment': 'Mantap!',
        'customer': {'id': 3, 'name': 'Budi'},
        'created_at': '2026-12-11T00:00:00Z',
      });
      expect(review.customerName, 'Budi');
      expect(review.rating, 5);

      final report = MerchantReportModel.fromJson({
        'id': 5,
        'customer_id': 3,
        'merchant_id': 2,
        'reason': 'Expired food',
        'description': 'Stale bread',
        'status': 'pending',
        'customer': {'id': 3, 'name': 'Budi', 'email': 'budi@test.com'},
        'merchant': {'id': 2, 'name': 'Bakery Owner'},
        'created_at': '2026-12-11T00:00:00Z',
      });
      expect(report.customer?.name, 'Budi');
      expect(report.merchant?.name, 'Bakery Owner');
      expect(report.statusLabel, 'Pending');
    });
  });

  group('AdminStats', () {
    test('parses dashboard numeric fields safely', () {
      final stats = AdminStats.fromJson({
        'total_users': 12,
        'total_customers': 8,
        'total_merchants': 3,
        'verified_merchants': 2,
        'unverified_merchants': 1,
        'total_listings': 20,
        'active_listings': 14,
        'total_orders': 9,
        'pending_orders': 2,
        'completed_orders': 6,
        'total_revenue': 245000,
      });

      expect(stats.totalUsers, 12);
      expect(stats.unverifiedMerchants, 1);
      expect(stats.totalRevenue, 245000.0);
    });
  });
}
