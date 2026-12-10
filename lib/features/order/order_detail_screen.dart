import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:savefood/core/constants/api_constants.dart';
import 'package:savefood/core/constants/app_colors.dart';
import 'package:savefood/features/merchant/merchant_public_screen.dart';
import 'package:savefood/features/order/order_service.dart';
import 'package:savefood/shared/models/order_model.dart';
import 'package:savefood/shared/widgets/food_card.dart';

class OrderDetailScreen extends StatefulWidget {
  final int orderId;
  final bool isCustomer;

  const OrderDetailScreen({
    super.key,
    required this.orderId,
    required this.isCustomer,
  });

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  final OrderService _service = OrderService();
  OrderModel? _order;
  bool _isLoading = true;
  bool _isUploadingProof = false;
  String? _selectedProofPath;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadOrder();
  }

  Future<void> _loadOrder() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final order = widget.isCustomer
          ? await _service.getCustomerOrderDetail(widget.orderId)
          : await _service.getMerchantOrderDetail(widget.orderId);
      if (!mounted) return;
      setState(() => _order = order);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _pickAndUploadPaymentProof() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1280,
      maxHeight: 1280,
      imageQuality: 85,
    );

    if (image == null) return;

    setState(() {
      _selectedProofPath = image.path;
      _isUploadingProof = true;
    });

    try {
      final updatedOrder =
          await _service.uploadPaymentProof(widget.orderId, image.path);
      if (!mounted) return;
      setState(() {
        _order = updatedOrder;
        _isUploadingProof = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Payment proof uploaded! Waiting for merchant to accept order.'),
          backgroundColor: AppColors.forestGreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isUploadingProof = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Upload failed: $e')),
      );
    }
  }

  Future<void> _cancelOrder() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Order'),
        content: const Text('Are you sure you want to cancel this order?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child:
                const Text('Yes, Cancel', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _service.cancelOrder(widget.orderId);
        _loadOrder();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Order cancelled')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e')),
          );
        }
      }
    }
  }

  Future<void> _updateStatus(String newStatus) async {
    String? rejectionReason;

    if (newStatus == 'rejected') {
      rejectionReason = await showDialog<String>(
        context: context,
        builder: (ctx) {
          final controller = TextEditingController();
          return AlertDialog(
            title: const Text('Reject Order'),
            content: TextField(
              controller: controller,
              decoration: const InputDecoration(
                hintText: 'Reason for rejection...',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, controller.text),
                child:
                    const Text('Reject', style: TextStyle(color: Colors.red)),
              ),
            ],
          );
        },
      );

      if (rejectionReason == null) return;
    }

    try {
      await _service.updateOrderStatus(
        widget.orderId,
        newStatus,
        rejectionReason: rejectionReason,
      );
      _loadOrder();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Order $newStatus'),
            backgroundColor: AppColors.forestGreen,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softCream,
      appBar: AppBar(
        title:
            Text(_order != null ? '#${_order!.orderNumber}' : 'Order Detail'),
        backgroundColor: AppColors.forestGreen,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.forestGreen))
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(_error!),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadOrder,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadOrder,
                  color: AppColors.forestGreen,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildStatusBadge(),
                        if (widget.isCustomer && _order!.hasPickupBarcode) ...[
                          const SizedBox(height: 20),
                          _buildCustomerPickupBarcode(),
                        ],
                        if (!widget.isCustomer && _order!.hasPickupBarcode) ...[
                          const SizedBox(height: 20),
                          _buildMerchantPickupCodeCard(),
                        ],
                        const SizedBox(height: 20),
                        _buildPaymentSection(),
                        const SizedBox(height: 20),
                        _buildItems(),
                        const SizedBox(height: 20),
                        _buildContactInfo(),
                        const SizedBox(height: 20),
                        _buildPriceSummary(),
                        if (_order!.notes != null &&
                            _order!.notes!.isNotEmpty) ...[
                          const SizedBox(height: 20),
                          _buildNotes(),
                        ],
                        if (_order!.rejectionReason != null) ...[
                          const SizedBox(height: 20),
                          _buildRejectionReason(),
                        ],
                        const SizedBox(height: 24),
                        _buildActions(),
                        if (widget.isCustomer && _order!.merchant != null) ...[
                          const SizedBox(height: 12),
                          _buildMerchantFeedbackButton(),
                        ],
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildStatusBadge() {
    final order = _order!;
    final statusColors = {
      'pending': Colors.orange,
      'accepted': Colors.blue,
      'ready': AppColors.forestGreen,
      'picked_up': Colors.teal,
      'rejected': Colors.red,
      'cancelled': Colors.grey,
    };
    final color = statusColors[order.status] ?? Colors.grey;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Icon(_getStatusIcon(order.status), color: color, size: 40),
          const SizedBox(height: 8),
          Text(
            order.statusLabel,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _getStatusDescription(order),
            style: TextStyle(fontSize: 12, color: color.withValues(alpha: 0.85)),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildCustomerPickupBarcode() {
    final order = _order!;
    final code = order.pickupCode ?? order.orderNumber;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.forestGreen.withValues(alpha: 0.4)),
      ),
      child: Column(
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.qr_code_scanner, color: AppColors.forestGreen),
              SizedBox(width: 8),
              Text(
                'Order Accepted • Pickup Barcode',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.deepGreen,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[200]!),
            ),
            child: QrImageView(
              data: 'SAVEFOOD-PICKUP|$code|${order.orderNumber}',
              version: QrVersions.auto,
              size: 180,
              eyeStyle: const QrEyeStyle(
                eyeShape: QrEyeShape.square,
                color: AppColors.deepGreen,
              ),
              dataModuleStyle: const QrDataModuleStyle(
                dataModuleShape: QrDataModuleShape.square,
                color: AppColors.deepGreen,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.forestGreen.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              code,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.5,
                color: AppColors.forestGreen,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Show this barcode to the merchant when picking up your order.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildMerchantPickupCodeCard() {
    final code = _order!.pickupCode!;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.forestGreen.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.forestGreen.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.qr_code_2,
                color: AppColors.forestGreen, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pickup Verification Code',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.deepGreen,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  code,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                    color: AppColors.forestGreen,
                  ),
                ),
                Text(
                  'Match with customer barcode before confirming pickup',
                  style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentSection() {
    final order = _order!;
    final paymentColor = order.paymentStatus == 'paid'
        ? AppColors.forestGreen
        : order.paymentStatus == 'waiting_verification'
            ? Colors.blue
            : AppColors.accentOrange;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Payment',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.deepGreen,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[200]!),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        order.isQris ? Icons.qr_code_2 : Icons.payments_outlined,
                        color: AppColors.forestGreen,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        order.paymentMethodLabel,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppColors.deepGreen,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: paymentColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      order.paymentStatusLabel,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: paymentColor,
                      ),
                    ),
                  ),
                ],
              ),

              // Customer QRIS barcode + upload proof when pending
              if (widget.isCustomer &&
                  order.isQris &&
                  order.status == 'pending') ...[
                const Divider(height: 24),
                Center(
                  child: Column(
                    children: [
                      const Text(
                        'Scan QRIS Barcode to Pay',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.deepGreen,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        PriceFormatter.format(order.totalAmount),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.forestGreen,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey[300]!),
                        ),
                        child: QrImageView(
                          data:
                              'ID.CO.QRIS.SAVEFOOD|${order.orderNumber}|${order.totalAmount.toInt()}',
                          version: QrVersions.auto,
                          size: 180,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'After scanning & paying, upload your payment receipt so the merchant can accept your order.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                      const SizedBox(height: 14),
                      if (_selectedProofPath != null) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.file(
                            File(_selectedProofPath!),
                            height: 140,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(height: 10),
                      ] else if (order.hasPaymentProof) ...[
                        _buildNetworkProofPreview(order.paymentProof!),
                        const SizedBox(height: 10),
                      ],
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _isUploadingProof
                              ? null
                              : _pickAndUploadPaymentProof,
                          icon: _isUploadingProof
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.upload_file),
                          label: Text(
                            order.hasPaymentProof
                                ? 'Re-upload Payment Proof'
                                : 'Upload Payment Proof',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // Merchant view of QRIS proof
              if (!widget.isCustomer && order.isQris) ...[
                const Divider(height: 24),
                if (order.hasPaymentProof) ...[
                  const Text(
                    'Customer Payment Proof',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.deepGreen,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _buildNetworkProofPreview(order.paymentProof!),
                ] else if (order.status == 'pending') ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.accentOrange.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.info_outline,
                            color: AppColors.accentOrange, size: 18),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Waiting for customer to upload QRIS payment proof before you can accept.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.accentOrange,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNetworkProofPreview(String path) {
    final imageUrl = '${ApiConstants.storageBaseUrl}/$path';
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.network(
        imageUrl,
        height: 180,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Container(
          height: 90,
          width: double.infinity,
          color: Colors.grey[100],
          alignment: Alignment.center,
          child: Text(
            'Payment proof uploaded ($path)',
            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
          ),
        ),
      ),
    );
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'pending':
        return Icons.hourglass_top;
      case 'accepted':
        return Icons.thumb_up_outlined;
      case 'ready':
        return Icons.check_circle_outline;
      case 'picked_up':
        return Icons.shopping_bag_outlined;
      case 'rejected':
        return Icons.cancel_outlined;
      case 'cancelled':
        return Icons.block;
      default:
        return Icons.info_outline;
    }
  }

  String _getStatusDescription(OrderModel order) {
    if (widget.isCustomer) {
      switch (order.status) {
        case 'pending':
          if (order.isQris && order.paymentStatus == 'unpaid') {
            return 'Please scan QRIS & upload your payment proof below';
          }
          if (order.isQris && order.paymentStatus == 'waiting_verification') {
            return 'Payment proof sent! Waiting for merchant confirmation';
          }
          return 'Waiting for merchant to accept your order';
        case 'accepted':
          return 'Order accepted! Show your pickup barcode when collecting';
        case 'ready':
          return 'Your order is ready! Show your pickup barcode at store';
        case 'picked_up':
          return 'Order completed. Thank you for rescuing food!';
        case 'rejected':
          return 'Merchant rejected your order';
        case 'cancelled':
          return 'You cancelled this order';
        default:
          return '';
      }
    } else {
      switch (order.status) {
        case 'pending':
          if (order.isQris && order.paymentStatus == 'unpaid') {
            return 'Waiting for customer QRIS payment proof';
          }
          if (order.isQris && order.paymentStatus == 'waiting_verification') {
            return 'QRIS proof received — verify payment and accept order';
          }
          return 'New COD order — accept or reject';
        case 'accepted':
          return 'Prepare the order for pickup';
        case 'ready':
          return 'Waiting for customer to show barcode & pick up';
        case 'picked_up':
          return 'Order completed';
        case 'rejected':
          return 'You rejected this order';
        case 'cancelled':
          return 'Customer cancelled this order';
        default:
          return '';
      }
    }
  }

  Widget _buildItems() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Items',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.deepGreen,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[200]!),
          ),
          child: Column(
            children: _order!.items.map((item) {
              return Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: AppColors.forestGreen.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Center(
                        child: Text(
                          '${item.quantity}x',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: AppColors.forestGreen,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        item.foodName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w500,
                          color: AppColors.deepGreen,
                        ),
                      ),
                    ),
                    Text(
                      PriceFormatter.format(item.subtotal),
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.deepGreen,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildContactInfo() {
    final info = widget.isCustomer ? _order!.merchant : _order!.customer;
    if (info == null) return const SizedBox.shrink();

    final title = widget.isCustomer ? 'Pickup Location' : 'Customer';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.deepGreen,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[200]!),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    widget.isCustomer ? Icons.store : Icons.person_outline,
                    color: AppColors.forestGreen,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    info.businessName ?? info.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.deepGreen,
                    ),
                  ),
                ],
              ),
              if (info.address != null) ...[
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.location_on_outlined,
                        color: Colors.grey[500], size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        info.address!,
                        style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                      ),
                    ),
                  ],
                ),
              ],
              if (info.phone != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.phone_outlined,
                        color: Colors.grey[500], size: 18),
                    const SizedBox(width: 8),
                    Text(
                      info.phone!,
                      style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPriceSummary() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Total',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.deepGreen,
            ),
          ),
          Text(
            PriceFormatter.format(_order!.totalAmount),
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.forestGreen,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotes() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Notes',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.deepGreen,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[200]!),
          ),
          child: Text(
            _order!.notes!,
            style: TextStyle(fontSize: 13, color: Colors.grey[700]),
          ),
        ),
      ],
    );
  }

  Widget _buildRejectionReason() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline, color: Colors.red[700], size: 18),
              const SizedBox(width: 8),
              Text(
                'Rejection Reason',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Colors.red[700],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _order!.rejectionReason!,
            style: TextStyle(fontSize: 13, color: Colors.red[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildActions() {
    final order = _order!;

    if (widget.isCustomer) {
      if (order.canCancel) {
        return SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _cancelOrder,
            icon: const Icon(Icons.cancel_outlined, color: Colors.red),
            label:
                const Text('Cancel Order', style: TextStyle(color: Colors.red)),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Colors.red),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        );
      }
      return const SizedBox.shrink();
    }

    // Merchant actions
    final actions = <Widget>[];
    final awaitingQrisProof =
        order.isQris && order.paymentStatus == 'unpaid';

    if (order.status == 'pending') {
      actions.addAll([
        Expanded(
          child: OutlinedButton(
            onPressed: () => _updateStatus('rejected'),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Colors.red),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Reject', style: TextStyle(color: Colors.red)),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton(
            onPressed: awaitingQrisProof ? null : () => _updateStatus('accepted'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.forestGreen,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Accept'),
          ),
        ),
      ]);
    } else if (order.status == 'accepted') {
      actions.add(
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () => _updateStatus('ready'),
            icon: const Icon(Icons.check),
            label: const Text('Mark as Ready'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.forestGreen,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      );
    } else if (order.status == 'ready') {
      actions.add(
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () => _updateStatus('picked_up'),
            icon: const Icon(Icons.shopping_bag_outlined),
            label: const Text('Confirm Pickup'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.teal,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      );
    }

    if (actions.isEmpty) return const SizedBox.shrink();

    return Row(children: actions);
  }

  Widget _buildMerchantFeedbackButton() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => MerchantPublicScreen(
                merchantId: _order!.merchant!.id,
                orderId: _order!.id,
              ),
            ),
          );
        },
        icon: const Icon(Icons.rate_review_outlined,
            color: AppColors.forestGreen),
        label: const Text('Review or Report Merchant'),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}
