import 'package:flutter/material.dart';

import '../../models/business.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';

class AddBusinessScreen extends StatefulWidget {
  final ApiService? apiService;

  const AddBusinessScreen({super.key, this.apiService});

  @override
  State<AddBusinessScreen> createState() => _AddBusinessScreenState();
}

class _AddBusinessScreenState extends State<AddBusinessScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _cityController = TextEditingController();

  final _provinceController = TextEditingController(text: 'BC');

  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _websiteController = TextEditingController();

  late final ApiService _apiService;

  String? _selectedCategory;
  bool _isSubmitting = false;

  final List<String> _categories = [
    'Food',
    'Shopping',
    'Services',
    'Professional Services',
    'Education',
  ];

  @override
  void initState() {
    super.initState();

    _apiService = widget.apiService ?? ApiService();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _cityController.dispose();
    _provinceController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _websiteController.dispose();

    super.dispose();
  }

  Future<void> _submitBusiness() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedCategory == null) {
      _showMessage('Please select a category.');
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final business = await _apiService.createBusiness(
        name: _nameController.text.trim(),
        category: _selectedCategory!,
        description: _descriptionController.text.trim(),
        city: _cityController.text.trim(),
        province: _provinceController.text.trim(),
        phone: _phoneController.text.trim(),
        email: _emailController.text.trim(),
        website: _websiteController.text.trim(),
      );

      if (!mounted) return;

      _showSuccessDialog(business);
    } catch (e) {
      debugPrint('Create business error: $e');

      if (!mounted) return;

      _showMessage('Unable to submit business. Please try again.');
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          key: const Key('addBusinessMessageSnackBar'),
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _showSuccessDialog(Business business) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) {
        return AlertDialog(
          key: const Key('addBusinessSuccessDialog'),

          title: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.green),

              SizedBox(width: 10),

              Text('Submitted'),
            ],
          ),

          content: const Text(
            'Your business has been submitted successfully. '
            'It will be reviewed by our team before appearing '
            'in the directory.',
          ),

          actions: [
            TextButton(
              key: const Key('addBusinessSuccessDoneButton'),

              onPressed: () {
                Navigator.pop(context);
                Navigator.pop(context);
              },

              child: const Text('Done'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('addBusinessScreen'),
      backgroundColor: AppColors.background,

      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,

        title: const Text(
          'Add Your Business',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: SafeArea(
        child: Form(
          key: _formKey,

          child: SingleChildScrollView(
            key: const Key('addBusinessScrollView'),

            padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                _buildIntro(),

                const SizedBox(height: 24),

                // Business Information
                _buildSectionTitle('Business Information'),

                const SizedBox(height: 14),

                // Business Name
                _buildTextField(
                  key: const Key('addBusinessNameField'),
                  controller: _nameController,
                  label: 'Business Name',
                  hint: 'Enter business name',
                  icon: Icons.storefront_outlined,
                  required: true,
                ),

                const SizedBox(height: 16),

                // Category
                _buildCategoryDropdown(),

                const SizedBox(height: 16),

                // Description
                _buildTextField(
                  key: const Key('addBusinessDescriptionField'),
                  controller: _descriptionController,
                  label: 'Description',
                  hint: 'Tell people about your business',
                  icon: Icons.description_outlined,
                  maxLines: 4,
                ),

                const SizedBox(height: 28),

                // Location
                _buildSectionTitle('Location'),

                const SizedBox(height: 14),

                // City
                _buildTextField(
                  key: const Key('addBusinessCityField'),
                  controller: _cityController,
                  label: 'City',
                  hint: 'e.g. Surrey',
                  icon: Icons.location_city_outlined,
                  required: true,
                ),

                const SizedBox(height: 16),

                // Province
                _buildTextField(
                  key: const Key('addBusinessProvinceField'),
                  controller: _provinceController,
                  label: 'Province',
                  hint: 'e.g. BC',
                  icon: Icons.map_outlined,
                  required: true,
                ),

                const SizedBox(height: 28),

                // Contact Information
                _buildSectionTitle('Contact Information'),

                const SizedBox(height: 14),

                // Phone
                _buildTextField(
                  key: const Key('addBusinessPhoneField'),
                  controller: _phoneController,
                  label: 'Phone',
                  hint: '604-555-1234',
                  icon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                ),

                const SizedBox(height: 16),

                // Email
                _buildTextField(
                  key: const Key('addBusinessEmailField'),
                  controller: _emailController,
                  label: 'Email',
                  hint: 'business@example.com',
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                ),

                const SizedBox(height: 16),

                // Website
                _buildTextField(
                  key: const Key('addBusinessWebsiteField'),
                  controller: _websiteController,
                  label: 'Website',
                  hint: 'www.example.com',
                  icon: Icons.language,
                  keyboardType: TextInputType.url,
                ),

                const SizedBox(height: 30),

                // Submit Button
                SizedBox(
                  width: double.infinity,
                  height: 52,

                  child: ElevatedButton.icon(
                    key: const Key('addBusinessSubmitButton'),

                    onPressed: _isSubmitting ? null : _submitBusiness,

                    icon: _isSubmitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,

                            child: CircularProgressIndicator(
                              key: Key('addBusinessLoadingIndicator'),
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.send_outlined),

                    label: Text(
                      _isSubmitting ? 'Submitting...' : 'Submit Business',
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                const Center(
                  child: Text(
                    'Your business will be reviewed before approval.',
                    textAlign: TextAlign.center,

                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIntro() {
    return Container(
      key: const Key('addBusinessIntro'),
      width: double.infinity,

      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
      ),

      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Icon(
            Icons.business_center_outlined,
            color: AppColors.primary,
            size: 28,
          ),

          SizedBox(width: 14),

          Expanded(
            child: Text(
              'List your business on Sahyadri BConnect '
              'and help local customers discover you.',

              style: TextStyle(color: AppColors.textPrimary, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,

      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: AppColors.textPrimary,
      ),
    );
  }

  Widget _buildCategoryDropdown() {
    return DropdownButtonFormField<String>(
      key: const Key('addBusinessCategoryDropdown'),

      initialValue: _selectedCategory,

      decoration: InputDecoration(
        labelText: 'Category',
        hintText: 'Select category',

        prefixIcon: const Icon(Icons.category_outlined),

        filled: true,
        fillColor: AppColors.card,

        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppColors.border),
        ),

        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppColors.border),
        ),
      ),

      items: _categories
          .map(
            (category) => DropdownMenuItem(
              key: ValueKey('addBusinessCategory_$category'),
              value: category,
              child: Text(category),
            ),
          )
          .toList(),

      onChanged: _isSubmitting
          ? null
          : (value) {
              setState(() {
                _selectedCategory = value;
              });
            },
    );
  }

  Widget _buildTextField({
    required Key key,
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    bool required = false,
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return TextFormField(
      key: key,
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      enabled: !_isSubmitting,

      decoration: InputDecoration(
        labelText: label,
        hintText: hint,

        prefixIcon: Padding(
          padding: EdgeInsets.only(bottom: maxLines > 1 ? 60 : 0),

          child: Icon(icon),
        ),

        filled: true,
        fillColor: AppColors.card,

        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),

          borderSide: BorderSide(color: AppColors.border),
        ),

        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),

          borderSide: BorderSide(color: AppColors.border),
        ),
      ),

      validator: required
          ? (value) {
              if (value == null || value.trim().isEmpty) {
                return '$label is required';
              }

              return null;
            }
          : null,
    );
  }
}
