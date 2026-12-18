import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/lab_constants.dart';
import '../../../core/models/models.dart';
import '../../../core/services/patient_service.dart';
import '../../../core/services/result_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/state_views.dart';

class AddResultScreen extends ConsumerStatefulWidget {
  final TestResultModel? existingResult;
  const AddResultScreen({super.key, this.existingResult});

  @override
  ConsumerState<AddResultScreen> createState() => _AddResultScreenState();
}

class _AddResultScreenState extends ConsumerState<AddResultScreen> {
  final _formKey = GlobalKey<FormState>();
  final _notesController = TextEditingController();

  String? _selectedPatientId;
  String? _selectedPatientName;
  String? _selectedTestType;
  ResultStatus _status = ResultStatus.pending;
  bool _isLoading = false;

  final List<Map<String, TextEditingController>> _fields = [];

  bool get _isEditing => widget.existingResult != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingResult;
    if (existing != null) {
      _selectedPatientId =
          existing.patientId.isNotEmpty ? existing.patientId : null;
      _selectedPatientName = existing.patientName;
      _selectedTestType =
          existing.testType.isNotEmpty ? existing.testType : null;
      _status = existing.status;
      _notesController.text = existing.technicianNotes ?? '';
      existing.values.forEach((key, raw) {
        final data = raw is Map
            ? Map<String, dynamic>.from(raw)
            : <String, dynamic>{'value': raw};
        _fields.add({
          'name': TextEditingController(text: key),
          'value': TextEditingController(
            text: (data['value'] ?? '').toString(),
          ),
          'unit': TextEditingController(text: (data['unit'] ?? '').toString()),
          'range': TextEditingController(
            text: (data['range'] ?? '').toString(),
          ),
        });
      });
    }
  }

  void _addField() {
    setState(() {
      _fields.add({
        'name': TextEditingController(),
        'value': TextEditingController(),
        'unit': TextEditingController(),
        'range': TextEditingController(),
      });
    });
  }

  void _removeField(int index) {
    setState(() {
      _fields[index].forEach((_, c) => c.dispose());
      _fields.removeAt(index);
    });
  }

  @override
  void dispose() {
    _notesController.dispose();
    for (final field in _fields) {
      field.forEach((_, c) => c.dispose());
    }
    super.dispose();
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.danger),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedPatientId == null || _selectedPatientName == null) {
      _showError('Please select a patient');
      return;
    }
    if (_selectedTestType == null) {
      _showError('Please select a test type');
      return;
    }

    final values = <String, dynamic>{};
    for (var i = 0; i < _fields.length; i++) {
      final field = _fields[i];
      final name = field['name']!.text.trim();
      final val = field['value']!.text.trim();
      if (name.isEmpty) {
        _showError('Enter parameter name for Field ${i + 1}');
        return;
      }
      if (values.containsKey(name)) {
        _showError('Duplicate parameter name: "$name"');
        return;
      }
      values[name] = {
        'value': val,
        'unit': field['unit']!.text.trim(),
        'range': field['range']!.text.trim(),
      };
    }

    setState(() => _isLoading = true);

    try {
      final now = DateTime.now();
      final existing = widget.existingResult;
      final reportedAt = _status == ResultStatus.ready
          ? (existing?.reportedAt ?? now)
          : null;

      final result = TestResultModel(
        id: existing?.id ?? '',
        patientId: _selectedPatientId!,
        patientName: _selectedPatientName!,
        appointmentId: existing?.appointmentId ?? '',
        testType: _selectedTestType!,
        status: _status,
        values: values,
        reportUrl: existing?.reportUrl,
        technicianNotes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
        collectedAt: existing?.collectedAt ?? now,
        reportedAt: reportedAt,
      );

      final service = ref.read(resultServiceProvider);
      if (_isEditing) {
        await service.updateResult(result);
      } else {
        await service.addResult(result);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEditing
                  ? 'Result updated successfully!'
                  : 'Result added successfully!',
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
    final patientsAsync = ref.watch(patientsStreamProvider);
    final patients = patientsAsync.valueOrNull ?? [];
    final validPatientId =
        patients.any((p) => p.id == _selectedPatientId)
            ? _selectedPatientId
            : null;

    final availableTests = [
      ...kTestTypes,
      if (_selectedTestType != null && !kTestTypes.contains(_selectedTestType))
        _selectedTestType!,
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Test Result' : 'Add Test Result'),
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
              const SectionTitle(title: 'Patient'),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: validPatientId,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: patientsAsync.isLoading
                      ? 'Loading patients...'
                      : 'Select Patient',
                  prefixIcon: const Icon(Icons.person_outline_rounded, size: 20),
                ),
                items: patients
                    .map(
                      (p) => DropdownMenuItem(
                        value: p.id,
                        child: Text(
                          '${p.name} • ${p.phone}',
                          style: AppTextStyles.bodyMedium,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  PatientModel? selected;
                  for (final p in patients) {
                    if (p.id == v) {
                      selected = p;
                      break;
                    }
                  }
                  setState(() {
                    _selectedPatientId = v;
                    _selectedPatientName = selected?.name;
                  });
                },
              ),

              const SizedBox(height: 16),
              const SectionTitle(title: 'Test Type'),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _selectedTestType,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Select Test',
                  prefixIcon: Icon(Icons.science_outlined, size: 20),
                ),
                items: availableTests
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
              ),

              const SizedBox(height: 16),
              const SectionTitle(title: 'Status'),
              const SizedBox(height: 12),
              Row(
                children: ResultStatus.values.map((status) {
                  final isSelected = _status == status;
                  final color = resultStatusColor(status);
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _status = status),
                      child: Container(
                        margin: EdgeInsets.only(
                          right: status == ResultStatus.values.last ? 0 : 8,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: isSelected ? color : AppColors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSelected ? color : AppColors.divider,
                          ),
                        ),
                        child: Text(
                          resultStatusLabel(status),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? Colors.white
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),

              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const SectionTitle(title: 'Result Values'),
                  TextButton.icon(
                    onPressed: _addField,
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Add Field'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              if (_fields.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: const Center(
                    child: Text(
                      'Tap "Add Field" to add result values\ne.g. Haemoglobin: 14.5 g/dL',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodySmall,
                    ),
                  ),
                ),

              ..._fields.asMap().entries.map((entry) {
                final i = entry.key;
                final field = entry.value;
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Text(
                            'Field ${i + 1}',
                            style: AppTextStyles.labelMedium,
                          ),
                          const Spacer(),
                          IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              color: AppColors.danger,
                              size: 18,
                            ),
                            onPressed: () => _removeField(i),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: field['name'],
                        decoration: const InputDecoration(
                          labelText: 'Test Name (e.g. Haemoglobin)',
                          isDense: true,
                        ),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Enter parameter name'
                            : null,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: field['value'],
                              decoration: const InputDecoration(
                                labelText: 'Value',
                                isDense: true,
                              ),
                              validator: (v) => v == null || v.trim().isEmpty
                                  ? 'Enter value'
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: field['unit'],
                              decoration: const InputDecoration(
                                labelText: 'Unit (e.g. g/dL)',
                                isDense: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: field['range'],
                        decoration: const InputDecoration(
                          labelText: 'Normal Range (e.g. 12-17)',
                          isDense: true,
                        ),
                      ),
                    ],
                  ),
                );
              }),

              const SizedBox(height: 16),
              const SectionTitle(title: 'Technician Notes (Optional)'),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Notes or observations',
                  prefixIcon: Icon(Icons.notes_outlined, size: 20),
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
                      : Text(_isEditing ? 'Update Result' : 'Save Result'),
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
