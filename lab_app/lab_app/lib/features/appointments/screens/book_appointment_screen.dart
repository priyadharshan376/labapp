import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/lab_constants.dart';
import '../../../core/models/models.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/firestore_service.dart';
import '../../../core/services/patient_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/state_views.dart';

class BookAppointmentScreen extends ConsumerStatefulWidget {
  const BookAppointmentScreen({super.key});

  @override
  ConsumerState<BookAppointmentScreen> createState() =>
      _BookAppointmentScreenState();
}

class _BookAppointmentScreenState extends ConsumerState<BookAppointmentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _notesController = TextEditingController();

  String? _selectedPatientId;
  DateTime _selectedDate = _todayNormalized();
  String? _selectedTimeSlot;
  String? _selectedTestType;
  List<String> _bookedSlots = [];
  bool _isLoading = false;
  bool _isSlotsLoading = false;
  String? _slotsError;

  static DateTime _todayNormalized() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void initState() {
    super.initState();
    _loadBookedSlots();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadBookedSlots() async {
    setState(() {
      _isSlotsLoading = true;
      _slotsError = null;
    });
    try {
      final slots = await ref
          .read(appointmentServiceProvider)
          .getBookedSlots(_selectedDate);
      if (mounted) {
        setState(() => _bookedSlots = slots);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _slotsError = 'Failed to load slots: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isSlotsLoading = false);
      }
    }
  }

  Future<void> _pickDate() async {
    final today = _todayNormalized();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate.isBefore(today) ? today : _selectedDate,
      firstDate: today,
      lastDate: today.add(const Duration(days: 90)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: AppColors.primary),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _selectedDate = DateTime(picked.year, picked.month, picked.day);
        _selectedTimeSlot = null;
      });
      _loadBookedSlots();
    }
  }

  void _onPatientSelected(String? patientId, List<PatientModel> patients) {
    setState(() {
      _selectedPatientId = patientId;
      if (patientId != null && patientId.isNotEmpty) {
        PatientModel? match;
        for (final p in patients) {
          if (p.id == patientId) {
            match = p;
            break;
          }
        }
        if (match != null) {
          _nameController.text = match.name;
          _phoneController.text = match.phone;
        }
      } else {
        _nameController.clear();
        _phoneController.clear();
      }
    });
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.danger),
    );
  }

  Future<void> _bookAppointment() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedTimeSlot == null) {
      _showError('Please select a time slot');
      return;
    }
    if (_selectedTestType == null) {
      _showError('Please select a test type');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final service = ref.read(appointmentServiceProvider);
      final latestBooked = await service.getBookedSlots(_selectedDate);
      if (latestBooked.contains(_selectedTimeSlot)) {
        if (mounted) {
          setState(() {
            _bookedSlots = latestBooked;
            _selectedTimeSlot = null;
          });
          _showError(
            'That time slot was just booked. Please select another slot.',
          );
        }
        return;
      }

      final appointment = AppointmentModel(
        id: '',
        patientId: _selectedPatientId ?? '',
        patientName: _nameController.text.trim(),
        patientPhone: _phoneController.text.trim(),
        testType: _selectedTestType!,
        appointmentDate: _selectedDate,
        timeSlot: _selectedTimeSlot!,
        status: AppointmentStatus.pending,
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
        createdAt: DateTime.now(),
      );

      await service.bookAppointment(appointment);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Appointment booked successfully!'),
            backgroundColor: AppColors.success,
          ),
        );
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(AppRoutes.appointments);
        }
      }
    } catch (e) {
      if (mounted) _showError('Error: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final patients = ref.watch(patientsStreamProvider).valueOrNull ?? [];
    final dropdownPatientId =
        patients.any((p) => p.id == _selectedPatientId)
            ? _selectedPatientId
            : null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Book Appointment'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.appointments);
            }
          },
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle(title: 'Patient Information'),
              const SizedBox(height: 12),
              if (patients.isNotEmpty) ...[
                DropdownButtonFormField<String?>(
                  value: dropdownPatientId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Registered Patient (Optional)',
                    prefixIcon: Icon(Icons.badge_outlined, size: 20),
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text(
                        'Walk-in / New Patient',
                        style: AppTextStyles.bodyMedium,
                      ),
                    ),
                    ...patients.map(
                      (p) => DropdownMenuItem<String?>(
                        value: p.id,
                        child: Text(
                          '${p.name} • ${p.phone}',
                          style: AppTextStyles.bodyMedium,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  onChanged: (v) => _onPatientSelected(v, patients),
                ),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: _nameController,
                readOnly: dropdownPatientId != null,
                decoration: const InputDecoration(
                  labelText: 'Patient Name',
                  prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Enter patient name' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phoneController,
                readOnly: dropdownPatientId != null,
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
              const SizedBox(height: 20),
              const SectionTitle(title: 'Test Type'),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _selectedTestType,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Select Test',
                  prefixIcon: Icon(Icons.science_outlined, size: 20),
                ),
                items: kTestTypes
                    .map(
                      (t) => DropdownMenuItem(
                        value: t,
                        child: Text(
                          t,
                          style: AppTextStyles.bodyMedium,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _selectedTestType = v),
                validator: (v) => v == null ? 'Select a test type' : null,
              ),
              const SizedBox(height: 20),
              const SectionTitle(title: 'Appointment Date'),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: _pickDate,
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
                        Icons.calendar_today_outlined,
                        color: AppColors.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          DateFormat('EEEE, MMM d, yyyy').format(_selectedDate),
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                          overflow: TextOverflow.ellipsis,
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
              const SectionTitle(title: 'Time Slot'),
              const SizedBox(height: 12),
              if (_isSlotsLoading)
                const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                )
              else if (_slotsError != null)
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _slotsError!,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.danger,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _loadBookedSlots,
                      child: const Text('Retry'),
                    ),
                  ],
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: kTimeSlots.map((slot) {
                    final isBooked = _bookedSlots.contains(slot);
                    final isSelected = _selectedTimeSlot == slot;
                    return GestureDetector(
                      onTap: isBooked
                          ? null
                          : () => setState(() => _selectedTimeSlot = slot),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: isBooked
                              ? AppColors.background
                              : isSelected
                                  ? AppColors.primary
                                  : AppColors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isBooked
                                ? AppColors.divider
                                : isSelected
                                    ? AppColors.primary
                                    : AppColors.divider,
                          ),
                        ),
                        child: Text(
                          slot,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 13,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: isBooked
                                ? AppColors.textHint
                                : isSelected
                                    ? Colors.white
                                    : AppColors.textPrimary,
                            decoration:
                                isBooked ? TextDecoration.lineThrough : null,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              const SizedBox(height: 20),
              const SectionTitle(title: 'Notes (Optional)'),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Additional notes',
                  prefixIcon: Icon(Icons.notes_outlined, size: 20),
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _bookAppointment,
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text('Book Appointment'),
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
