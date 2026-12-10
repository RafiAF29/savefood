import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:savefood/core/constants/api_constants.dart';
import 'package:savefood/core/constants/app_colors.dart';
import 'package:savefood/features/food/food_service.dart';
import 'package:savefood/features/merchant/merchant_service.dart';
import 'package:savefood/shared/models/food_model.dart';
import 'package:savefood/shared/widgets/sf_button.dart';
import 'package:savefood/shared/widgets/sf_text_field.dart';

class MerchantFoodFormScreen extends StatefulWidget {
  final FoodListingModel? food; // null = create, non-null = edit

  const MerchantFoodFormScreen({super.key, this.food});

  @override
  State<MerchantFoodFormScreen> createState() => _MerchantFoodFormScreenState();
}

class _MerchantFoodFormScreenState extends State<MerchantFoodFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final MerchantService _merchantService = MerchantService();
  final FoodService _foodService = FoodService();

  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _originalPriceController = TextEditingController();
  final _discountedPriceController = TextEditingController();
  final _stockController = TextEditingController();
  final _allergenController = TextEditingController();

  List<FoodCategoryModel> _categories = [];
  int? _selectedCategoryId;
  DateTime _pickupDeadline = DateTime.now().add(const Duration(hours: 6));
  String? _imagePath;
  bool _isLoading = false;
  bool _isCategoriesLoading = true;
  String? _categoriesError;

  bool get _isEditing => widget.food != null;

  @override
  void initState() {
    super.initState();
    _loadCategories();

    if (_isEditing) {
      final food = widget.food!;
      _nameController.text = food.name;
      _descriptionController.text = food.description ?? '';
      _originalPriceController.text = food.originalPrice.toStringAsFixed(0);
      _discountedPriceController.text = food.discountedPrice.toStringAsFixed(0);
      _stockController.text = food.stock.toString();
      _allergenController.text = food.allergenInfo ?? '';
      _selectedCategoryId = food.categoryId;
      _pickupDeadline = food.pickupDeadline.toLocal();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _originalPriceController.dispose();
    _discountedPriceController.dispose();
    _stockController.dispose();
    _allergenController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    setState(() {
      _isCategoriesLoading = true;
      _categoriesError = null;
    });

    try {
      final cats = await _foodService.getCategories();
      if (!mounted) return;
      setState(() {
        _categories = cats;
        _isCategoriesLoading = false;
        if (_selectedCategoryId != null &&
            !cats.any((c) => c.id == _selectedCategoryId)) {
          _selectedCategoryId = null;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isCategoriesLoading = false;
        _categoriesError = 'Failed to load categories. Tap to retry.';
      });
    }
  }

  Future<void> _showImageSourceSheet() async {
    FocusScope.of(context).unfocus();
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const ListTile(
                title: Text(
                  'Select Product Photo',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.deepGreen,
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined,
                    color: AppColors.forestGreen),
                title: const Text('Choose from Gallery'),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined,
                    color: AppColors.forestGreen),
                title: const Text('Take Photo with Camera'),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
            ],
          ),
        ),
      ),
    );

    if (source == null || !mounted) return;

    try {
      final picker = ImagePicker();
      final image = await picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 80,
      );

      if (image != null && mounted) {
        setState(() => _imagePath = image.path);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not pick image: $e')),
        );
      }
    }
  }

  Future<void> _pickDeadline() async {
    FocusScope.of(context).unfocus();

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final lastDate = today.add(const Duration(days: 30));

    final currentDateOnly = DateTime(
      _pickupDeadline.year,
      _pickupDeadline.month,
      _pickupDeadline.day,
    );
    DateTime safeInitialDate = currentDateOnly;
    if (safeInitialDate.isBefore(today)) {
      safeInitialDate = today;
    } else if (safeInitialDate.isAfter(lastDate)) {
      safeInitialDate = lastDate;
    }

    final date = await showDatePicker(
      context: context,
      initialDate: safeInitialDate,
      firstDate: today,
      lastDate: lastDate,
    );

    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_pickupDeadline),
    );

    if (time == null || !mounted) return;

    final picked = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );

    if (!picked.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pickup deadline must be in the future.'),
        ),
      );
      return;
    }

    setState(() => _pickupDeadline = picked);
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a category')),
      );
      return;
    }

    final original = double.tryParse(_originalPriceController.text) ?? 0;
    final discounted = double.tryParse(_discountedPriceController.text) ?? 0;
    if (discounted > original) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Discounted price cannot exceed original price.'),
        ),
      );
      return;
    }

    if (!_pickupDeadline.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please set a pickup deadline in the future.'),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final deadline = _pickupDeadline.toUtc().toIso8601String();

      if (_isEditing) {
        await _merchantService.updateFood(
          id: widget.food!.id,
          categoryId: _selectedCategoryId,
          name: _nameController.text.trim(),
          description: _descriptionController.text.trim(),
          originalPrice: original,
          discountedPrice: discounted,
          stock: int.parse(_stockController.text),
          allergenInfo: _allergenController.text.trim().isEmpty
              ? null
              : _allergenController.text.trim(),
          pickupDeadline: deadline,
          imagePath: _imagePath,
        );
      } else {
        await _merchantService.createFood(
          categoryId: _selectedCategoryId!,
          name: _nameController.text.trim(),
          description: _descriptionController.text.trim(),
          originalPrice: original,
          discountedPrice: discounted,
          stock: int.parse(_stockController.text),
          allergenInfo: _allergenController.text.trim().isEmpty
              ? null
              : _allergenController.text.trim(),
          pickupDeadline: deadline,
          imagePath: _imagePath,
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEditing ? 'Listing updated!' : 'Listing created!',
            ),
            backgroundColor: AppColors.forestGreen,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softCream,
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Listing' : 'Add New Listing'),
        backgroundColor: AppColors.forestGreen,
        foregroundColor: Colors.white,
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.translucent,
        child: _isCategoriesLoading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.forestGreen),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Image picker
                      _buildImagePicker(),
                      const SizedBox(height: 20),

                      // Category
                      _buildLabel('Category'),
                      const SizedBox(height: 8),
                      _buildCategoryDropdown(),
                      const SizedBox(height: 16),

                      // Name
                      _buildLabel('Food Name'),
                      const SizedBox(height: 8),
                      SfTextField(
                        controller: _nameController,
                        hintText: 'e.g. Croissant Pack (3 pcs)',
                        textCapitalization: TextCapitalization.sentences,
                        textInputAction: TextInputAction.next,
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Name is required'
                            : null,
                      ),
                      const SizedBox(height: 16),

                      // Description
                      _buildLabel('Description'),
                      const SizedBox(height: 8),
                      SfTextField(
                        controller: _descriptionController,
                        hintText: 'Describe the food...',
                        maxLines: 3,
                        textCapitalization: TextCapitalization.sentences,
                        textInputAction: TextInputAction.next,
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Description is required'
                            : null,
                      ),
                      const SizedBox(height: 16),

                      // Prices
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildLabel('Original Price'),
                                const SizedBox(height: 8),
                                SfTextField(
                                  controller: _originalPriceController,
                                  hintText: '45000',
                                  keyboardType: TextInputType.number,
                                  textInputAction: TextInputAction.next,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  validator: (v) => v == null || v.isEmpty
                                      ? 'Required'
                                      : null,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildLabel('Discounted Price'),
                                const SizedBox(height: 8),
                                SfTextField(
                                  controller: _discountedPriceController,
                                  hintText: '20000',
                                  keyboardType: TextInputType.number,
                                  textInputAction: TextInputAction.next,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  validator: (v) => v == null || v.isEmpty
                                      ? 'Required'
                                      : null,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Stock
                      _buildLabel('Stock'),
                      const SizedBox(height: 8),
                      SfTextField(
                        controller: _stockController,
                        hintText: '5',
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        validator: (v) => v == null || v.isEmpty
                            ? 'Stock is required'
                            : null,
                      ),
                      const SizedBox(height: 16),

                      // Allergen info
                      _buildLabel('Allergen Info (optional)'),
                      const SizedBox(height: 8),
                      SfTextField(
                        controller: _allergenController,
                        hintText: 'e.g. Contains: wheat, dairy, eggs',
                        textInputAction: TextInputAction.done,
                      ),
                      const SizedBox(height: 16),

                      // Pickup deadline
                      _buildLabel('Pickup Deadline'),
                      const SizedBox(height: 8),
                      _buildDeadlinePicker(),
                      const SizedBox(height: 8),
                      _buildQuickDurationChips(),
                      const SizedBox(height: 32),

                      // Submit
                      SfButton(
                        text: _isEditing ? 'Update Listing' : 'Create Listing',
                        onPressed: _submit,
                        isLoading: _isLoading,
                        width: double.infinity,
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.deepGreen,
      ),
    );
  }

  Widget _buildImagePicker() {
    final existingUrl = _isEditing
        ? ApiConstants.resolveImageUrl(widget.food?.image)
        : null;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: _showImageSourceSheet,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 180,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[300]!),
          ),
          child: _imagePath != null
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.file(File(_imagePath!), fit: BoxFit.cover),
                      Positioned(
                        bottom: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'Tap to change',
                            style: TextStyle(color: Colors.white, fontSize: 11),
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : existingUrl != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        existingUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _buildPhotoPlaceholder(),
                      ),
                    )
                  : _buildPhotoPlaceholder(),
        ),
      ),
    );
  }

  Widget _buildPhotoPlaceholder() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.add_a_photo_outlined, size: 40, color: Colors.grey[400]),
        const SizedBox(height: 8),
        Text(
          'Tap to add photo (Gallery / Camera)',
          style: TextStyle(color: Colors.grey[600], fontSize: 14),
        ),
        Text(
          'JPEG or PNG, max 2 MB',
          style: TextStyle(color: Colors.grey[400], fontSize: 11),
        ),
      ],
    );
  }

  Widget _buildCategoryDropdown() {
    if (_categoriesError != null) {
      return InkWell(
        onTap: _loadCategories,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.error.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.error.withValues(alpha: 0.4)),
          ),
          child: Row(
            children: [
              const Icon(Icons.refresh, color: AppColors.error, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _categoriesError!,
                  style: const TextStyle(color: AppColors.error, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return DropdownButtonFormField<int>(
      initialValue: _selectedCategoryId,
      isExpanded: true,
      hint: Text(
        'Select category',
        style: TextStyle(color: Colors.grey[400]),
      ),
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
      ),
      items: _categories.map((cat) {
        return DropdownMenuItem<int>(
          value: cat.id,
          child: Text(cat.name),
        );
      }).toList(),
      onChanged: (value) {
        setState(() => _selectedCategoryId = value);
      },
      validator: (value) => value == null ? 'Please select a category' : null,
    );
  }

  Widget _buildDeadlinePicker() {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: _pickDeadline,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[300]!),
          ),
          child: Row(
            children: [
              const Icon(Icons.access_time, color: AppColors.forestGreen),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '${_pickupDeadline.day.toString().padLeft(2, '0')}/'
                  '${_pickupDeadline.month.toString().padLeft(2, '0')}/'
                  '${_pickupDeadline.year}  '
                  '${_pickupDeadline.hour.toString().padLeft(2, '0')}:'
                  '${_pickupDeadline.minute.toString().padLeft(2, '0')}',
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.primaryText,
                  ),
                ),
              ),
              const Icon(Icons.edit_calendar,
                  color: AppColors.forestGreen, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickDurationChips() {
    final presets = {
      '+3h': const Duration(hours: 3),
      '+6h': const Duration(hours: 6),
      '+12h': const Duration(hours: 12),
      '+1d': const Duration(days: 1),
    };

    return Wrap(
      spacing: 8,
      children: presets.entries.map((entry) {
        return ActionChip(
          label: Text(entry.key, style: const TextStyle(fontSize: 12)),
          backgroundColor: Colors.white,
          side: BorderSide(color: Colors.grey[300]!),
          onPressed: () {
            setState(() {
              _pickupDeadline = DateTime.now().add(entry.value);
            });
          },
        );
      }).toList(),
    );
  }
}
