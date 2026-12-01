import 'package:flutter/material.dart';

import '../../models/business.dart';
import '../../services/business_service.dart';

class EditBusinessScreen extends StatefulWidget {
  final Business business;

  const EditBusinessScreen({super.key, required this.business});

  @override
  State<EditBusinessScreen> createState() => _EditBusinessScreenState();
}

class _EditBusinessScreenState extends State<EditBusinessScreen> {
  final BusinessService _businessService = BusinessService();

  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _categoryController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _cityController;
  late final TextEditingController _provinceController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _websiteController;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    final business = widget.business;

    _nameController = TextEditingController(text: business.name);

    _categoryController = TextEditingController(text: business.category);

    _descriptionController = TextEditingController(text: business.description);

    _cityController = TextEditingController(text: business.city);

    _provinceController = TextEditingController(text: business.province);

    _phoneController = TextEditingController(text: business.phone);

    _emailController = TextEditingController(text: business.email);

    _websiteController = TextEditingController(text: business.website);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _categoryController.dispose();
    _descriptionController.dispose();
    _cityController.dispose();
    _provinceController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _websiteController.dispose();

    super.dispose();
  }

  Future<void> _saveBusiness() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final updatedBusiness = await _businessService.updateBusiness(
        id: widget.business.id,
        name: _nameController.text.trim(),
        category: _categoryController.text.trim(),
        description: _descriptionController.text.trim(),
        city: _cityController.text.trim(),
        province: _provinceController.text.trim(),
        phone: _phoneController.text.trim(),
        email: _emailController.text.trim(),
        website: _websiteController.text.trim(),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          key: Key('editBusinessSuccessSnackBar'),
          content: Text('Business updated successfully'),
        ),
      );

      Navigator.pop(context, updatedBusiness);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          key: const Key('editBusinessErrorSnackBar'),
          content: Text('Unable to update business: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('editBusinessScreen'),
      appBar: AppBar(title: const Text('Edit Business')),
      body: Form(
        key: _formKey,
        child: ListView(
          key: const Key('editBusinessScrollView'),
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              key: const Key('editBusinessNameField'),
              controller: _nameController,
              decoration: _inputDecoration('Business Name'),
              textInputAction: TextInputAction.next,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Business name is required';
                }
                return null;
              },
            ),

            const SizedBox(height: 16),

            TextFormField(
              key: const Key('editBusinessCategoryField'),
              controller: _categoryController,
              decoration: _inputDecoration('Category'),
              textInputAction: TextInputAction.next,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Category is required';
                }
                return null;
              },
            ),

            const SizedBox(height: 16),

            TextFormField(
              key: const Key('editBusinessDescriptionField'),
              controller: _descriptionController,
              decoration: _inputDecoration('Description'),
              maxLines: 3,
            ),

            const SizedBox(height: 16),

            TextFormField(
              key: const Key('editBusinessCityField'),
              controller: _cityController,
              decoration: _inputDecoration('City'),
              textInputAction: TextInputAction.next,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'City is required';
                }
                return null;
              },
            ),

            const SizedBox(height: 16),

            TextFormField(
              key: const Key('editBusinessProvinceField'),
              controller: _provinceController,
              decoration: _inputDecoration('Province'),
              textInputAction: TextInputAction.next,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Province is required';
                }
                return null;
              },
            ),

            const SizedBox(height: 16),

            TextFormField(
              key: const Key('editBusinessPhoneField'),
              controller: _phoneController,
              decoration: _inputDecoration('Phone'),
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
            ),

            const SizedBox(height: 16),

            TextFormField(
              key: const Key('editBusinessEmailField'),
              controller: _emailController,
              decoration: _inputDecoration('Email'),
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              validator: (value) {
                if (value != null &&
                    value.trim().isNotEmpty &&
                    !value.contains('@')) {
                  return 'Enter a valid email';
                }

                return null;
              },
            ),

            const SizedBox(height: 16),

            TextFormField(
              key: const Key('editBusinessWebsiteField'),
              controller: _websiteController,
              decoration: _inputDecoration('Website'),
              keyboardType: TextInputType.url,
            ),

            const SizedBox(height: 28),

            SizedBox(
              height: 50,
              child: ElevatedButton(
                key: const Key('editBusinessSaveButton'),
                onPressed: _isSaving ? null : _saveBusiness,
                child: _isSaving
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          key: Key('editBusinessLoadingIndicator'),
                          strokeWidth: 2,
                        ),
                      )
                    : const Text(
                        'Save Changes',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
