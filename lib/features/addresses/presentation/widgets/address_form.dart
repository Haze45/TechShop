import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

import '../../domain/entities/address_entity.dart';
import '../viewmodels/address_viewmodel.dart';

class AddressForm extends ConsumerStatefulWidget {
  final AddressEntity? address;

  const AddressForm({super.key, this.address});

  bool get isEditing => address != null;

  @override
  ConsumerState<AddressForm> createState() => _AddressFormState();
}

class _AddressFormState extends ConsumerState<AddressForm> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _address1Controller;
  late final TextEditingController _address2Controller;
  late final TextEditingController _cityController;
  late final TextEditingController _stateController;
  late final TextEditingController _postalCodeController;
  late final TextEditingController _countryController;

  bool _isGettingLocation = false;

  @override
  void initState() {
    super.initState();

    final address = widget.address;

    _nameController = TextEditingController(text: address?.fullName ?? '');
    _phoneController = TextEditingController(text: address?.phone ?? '');
    _address1Controller = TextEditingController(
      text: address?.addressLine1 ?? '',
    );
    _address2Controller = TextEditingController(
      text: address?.addressLine2 ?? '',
    );
    _cityController = TextEditingController(text: address?.city ?? '');
    _stateController = TextEditingController(text: address?.state ?? '');
    _postalCodeController = TextEditingController(
      text: address?.postalCode ?? '',
    );
    _countryController = TextEditingController(
      text: address?.country ?? 'India',
    );

    _addressType = address?.addressType ?? 'home';
  }

  String _addressType = 'home';
  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _address1Controller.dispose();
    _address2Controller.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _postalCodeController.dispose();
    _countryController.dispose();
    super.dispose();
  }

  String? _requiredValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'This field is required';
    }
    return null;
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isGettingLocation = true);

    try {
      // Check whether location services are enabled.
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        throw Exception('Location services are disabled. Please enable GPS.');
      }

      // Check location permission.
      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        throw Exception('Location permission was denied.');
      }

      if (permission == LocationPermission.deniedForever) {
        throw Exception(
          'Location permission is permanently denied. '
          'Please enable it in app settings.',
        );
      }

      // Get current device location.
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      // Convert coordinates into a readable address.
      final geocoding = Geocoding();

      final placemarks = await geocoding.placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (placemarks.isEmpty) {
        throw Exception('Unable to find an address for this location.');
      }

      final place = placemarks.first;

      // Build address line without duplicate or empty values.
      final List<String?> rawAddressParts = [
        place.name,
        place.street,
        place.subLocality,
      ];

      final addressParts = rawAddressParts
          .whereType<String>()
          .map((part) => part.trim())
          .where((part) => part.isNotEmpty)
          .toSet();

      final addressLine = addressParts.join(', ');

      if (!mounted) return;

      setState(() {
        if (addressLine.isNotEmpty) {
          _address1Controller.text = addressLine;
        }

        _cityController.text =
            place.locality ?? place.subAdministrativeArea ?? '';

        _stateController.text = place.administrativeArea ?? '';

        _postalCodeController.text = place.postalCode ?? '';

        _countryController.text = place.country ?? 'India';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Current location fetched successfully.')),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to get current location: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _isGettingLocation = false);
      }
    }
  }

  Future<void> _saveAddress() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final viewModel = ref.read(addressViewModelProvider.notifier);

      if (widget.isEditing) {
        await viewModel.updateAddress(
          addressId: widget.address!.id,
          fullName: _nameController.text.trim(),
          phone: _phoneController.text.trim(),
          addressLine1: _address1Controller.text.trim(),
          addressLine2: _address2Controller.text.trim().isEmpty
              ? null
              : _address2Controller.text.trim(),
          city: _cityController.text.trim(),
          stateName: _stateController.text.trim(),
          postalCode: _postalCodeController.text.trim(),
          country: _countryController.text.trim(),
          addressType: _addressType,
        );
      } else {
        await viewModel.addAddress(
          fullName: _nameController.text.trim(),
          phone: _phoneController.text.trim(),
          addressLine1: _address1Controller.text.trim(),
          addressLine2: _address2Controller.text.trim().isEmpty
              ? null
              : _address2Controller.text.trim(),
          city: _cityController.text.trim(),
          stateName: _stateController.text.trim(),
          postalCode: _postalCodeController.text.trim(),
          country: _countryController.text.trim(),
          addressType: _addressType,
        );
      }

      if (!mounted) return;

      Navigator.of(context).pop();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isEditing
                ? 'Address updated successfully.'
                : 'Address added successfully.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unable to save address: $error')));
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        validator: validator ?? _requiredValidator,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _isGettingLocation ? null : _getCurrentLocation,
                icon: _isGettingLocation
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location),
                label: Text(
                  _isGettingLocation
                      ? 'Fetching Current Location...'
                      : 'Use Current Location',
                ),
              ),
            ),

            const SizedBox(height: 16),
            _buildField(controller: _nameController, label: 'Full Name'),
            _buildField(
              controller: _phoneController,
              label: 'Phone Number',
              keyboardType: TextInputType.phone,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Phone number is required';
                }
                if (!RegExp(r'^\+?[0-9]{10,15}$').hasMatch(value.trim())) {
                  return 'Enter a valid phone number';
                }
                return null;
              },
            ),
            _buildField(
              controller: _address1Controller,
              label: 'Address Line 1',
            ),
            _buildField(
              controller: _address2Controller,
              label: 'Address Line 2 (Optional)',
              validator: (_) => null,
            ),
            _buildField(controller: _cityController, label: 'City'),
            _buildField(controller: _stateController, label: 'State'),
            _buildField(
              controller: _postalCodeController,
              label: 'Postal Code',
              keyboardType: TextInputType.number,
            ),
            _buildField(controller: _countryController, label: 'Country'),
            DropdownButtonFormField<String>(
              initialValue: _addressType,
              decoration: const InputDecoration(
                labelText: 'Address Type',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'home', child: Text('Home')),
                DropdownMenuItem(value: 'work', child: Text('Work')),
                DropdownMenuItem(value: 'other', child: Text('Other')),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => _addressType = value);
                }
              },
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _isSaving ? null : _saveAddress,
                child: _isSaving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        widget.isEditing ? 'Update Address' : 'Save Address',
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
