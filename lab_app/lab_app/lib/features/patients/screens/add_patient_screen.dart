import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/lab_constants.dart';
import '../../../core/models/models.dart';
import '../../../core/services/patient_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/state_views.dart';

class AddPatientScreen extends ConsumerStatefulWidget {
  final PatientModel? existingPatient;
  const AddPatientScreen({super.key, this.existingPatient});

  @override
  ConsumerState<AddPatientScreen> createState() => _AddPatientScreenState();
}

class _AddPatientScreenState extends ConsumerState<AddPatientScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();

  String? _selectedGender;
  String? _selectedBloodGroup;
  DateTime _dateOfBirth = DateTime(1990, 1, 1);
  bool _isLoading = false;

  bool get _isEditing => widget.existingPatient != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      final p = widget.existingPatient!;
      _nameController.text = p.name;
      _emailController.text = p.email;
      _phoneController.text = p.phone;
      _addressController.text = p.address;
      _selectedGender = kGenders.contains(p.gender) ? p.gender : null;
      _selectedBloodGroup =
          kBloodGroups.contains(p.bloodGroup) ? p.bloodGroup : null;
      _dateOfBirth = p.dateOfBirth;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _pickDOB() async {
    final now = DateTime.now();
    final minDate = DateTime(1900);
    var initial = _dateOfBirth;
    if (initial.isBefore(minDate)) initial = minDate;
    if (initial.isAfter(now)) initial = now;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: minDate,
      lastDate: now,
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primary),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _dateOfBirth = picked);
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.danger),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedGender == null) {
      _showError('Please select gender');
      return;
    }
    if (_selectedBloodGroup == null) {
      _showError('Please select blood group');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final patient = PatientModel(
        id: _isEditing ? widget.existingPatient!.id : '',
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        phone: _phoneController.text.trim(),
        gender: _selectedGender!,
        dateOfBirth: _dateOfBirth,
        bloodGroup: _selectedBloodGroup!,
        address: _addressController.text.trim(),
        registeredAt: _isEditing
            ? widget.existingPatient!.registeredAt
            : DateTime.now(),
      );

      if (_isEditing) {
        await ref.read(patientServiceProvider).updatePatient(patient);
      } else {
        await ref.read(patientServiceProvider).addPatient(patient);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEditing
                  ? 'Patient updated successfully!'
                  : 'Patient added successfully!',
            ),
            backgroundColor: AppColors.success,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) _showError('Error: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Patient' : 'Add Patient'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle(title: 'Personal Information'),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Full Name',
                  prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Enter full name' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone Number',
                  prefixIcon: Icon(Icons.phone_outlined, size: 20),
                ),
                validator: (v) {
                  final trimmed = v?.trim() ?? '';
                  if (trimmed.isEmpty) return 'Enter phone number';
                  if (trimmed.length < 7) return 'Enter a valid phone number';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email Address (Optional)',
                  prefixIcon: Icon(Icons.mail_outline_rounded, size: 20),
                ),
                validator: (v) {
                  final trimmed = v?.trim() ?? '';
                  if (trimmed.isEmpty) return null;
                  if (!trimmed.contains('@') || !trimmed.contains('.')) {
                    return 'Enter a valid email address';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              const SectionTitle(title: 'Medical Information'),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _selectedGender,
                decoration: const InputDecoration(
                  labelText: 'Gender',
                  prefixIcon: Icon(Icons.wc_outlined, size: 20),
                ),
                items: kGenders
                    .map(
                      (g) => DropdownMenuItem(
                        value: g,
                        child: Text(g, style: AppTextStyles.bodyMedium),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _selectedGender = v),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _selectedBloodGroup,
                decoration: const InputDecoration(
                  labelText: 'Blood Group',
                  prefixIcon: Icon(Icons.water_drop_outlined, size: 20),
                ),
                items: kBloodGroups
                    .map(
                      (b) => DropdownMenuItem(
                        value: b,
                        child: Text(b, style: AppTextStyles.bodyMedium),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _selectedBloodGroup = v),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: _pickDOB,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.cake_outlined,
                        color: AppColors.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Date of Birth', style: AppTextStyles.caption),
                            const SizedBox(height: 2),
                            Text(
                              '${_dateOfBirth.day.toString().padLeft(2, '0')}/'
                              '${_dateOfBirth.month.toString().padLeft(2, '0')}/'
                              '${_dateOfBirth.year}',
                              style: AppTextStyles.bodyMedium.copyWith(
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const SectionTitle(title: 'Address'),
              const SizedBox(height: 12),
              TextFormField(
                controller: _addressController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Full Address (Optional)',
                  prefixIcon: Icon(Icons.location_on_outlined, size: 20),
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _save,
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(_isEditing ? 'Update Patient' : 'Add Patient'),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}
