import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/lab_constants.dart';
import '../../../core/models/models.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/patient_service.dart';
import '../../../core/services/pdf_service.dart';
import '../../../core/services/result_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/state_views.dart';
import 'add_result_screen.dart';

class ResultDetailScreen extends ConsumerStatefulWidget {
  final String resultId;
  const ResultDetailScreen({super.key, required this.resultId});

  @override
  ConsumerState<ResultDetailScreen> createState() => _ResultDetailScreenState();
}

class _ResultDetailScreenState extends ConsumerState<ResultDetailScreen> {
  bool _isPdfBusy = false;

  Future<PatientModel> _resolvePatient(TestResultModel result) async {
    final patient =
        await ref.read(patientServiceProvider).getPatient(result.patientId);
    if (patient != null) return patient;
    return PatientModel(
      id: result.patientId,
      name: result.patientName,
      email: '',
      phone: '',
      gender: '',
      dateOfBirth: DateTime(2000),
      bloodGroup: '',
      address: '',
      registeredAt: result.collectedAt,
    );
  }

  Future<void> _previewPdf(TestResultModel result) async {
    if (_isPdfBusy) return;
    setState(() => _isPdfBusy = true);
    try {
      final patient = await _resolvePatient(result);
      if (mounted) {
        await PdfService.previewReport(
          result: result,
          patient: patient,
          context: context,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _isPdfBusy = false);
    }
  }

  Future<void> _sharePdf(TestResultModel result) async {
    if (_isPdfBusy) return;
    setState(() => _isPdfBusy = true);
    try {
      final patient = await _resolvePatient(result);
      await PdfService.generateAndShareReport(result: result, patient: patient);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _isPdfBusy = false);
    }
  }

  Future<void> _updateStatus(TestResultModel result, ResultStatus status) async {
    if (result.status == status) return;
    try {
      await ref.read(resultServiceProvider).updateStatus(result.id, status);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Status updated to ${resultStatusLabel(status)}'),
            backgroundColor: resultStatusColor(status),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update status: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  Future<void> _confirmDelete(TestResultModel result) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Result', style: AppTextStyles.h3),
        content: const Text(
          'Are you sure you want to delete this result? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      await ref.read(resultServiceProvider).deleteResult(result.id);
      if (mounted) {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(AppRoutes.results);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to delete result: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final resultAsync = ref.watch(resultStreamProvider(widget.resultId));

    return resultAsync.when(
      loading: () => const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(title: const Text('Test Result')),
        body: ErrorStateView(
          message: 'Failed to load result: $e',
          onRetry: () => ref.invalidate(resultStreamProvider(widget.resultId)),
        ),
      ),
      data: (result) {
        if (result == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Result')),
            body: const Center(child: Text('Result not found')),
          );
        }

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: const Text('Test Result'),
            actions: [
              IconButton(
                tooltip: 'Edit result',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AddResultScreen(existingResult: result),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Delete result',
                icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                onPressed: () => _confirmDelete(result),
              ),
            ],
          ),
          body: SingleChildScrollView(
            child: Column(
              children: [
                // Header
                Container(
                  width: double.infinity,
                  color: AppColors.white,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(result.patientName, style: AppTextStyles.h2),
                                const SizedBox(height: 4),
                                Text(
                                  result.testType,
                                  style: AppTextStyles.bodyMedium.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          _StatusBadge(status: result.status),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 16,
                        runSpacing: 8,
                        children: [
                          _InfoChip(
                            icon: Icons.calendar_today_outlined,
                            label: 'Collected',
                            value: DateFormat('MMM d, yyyy')
                                .format(result.collectedAt),
                          ),
                          if (result.reportedAt != null)
                            _InfoChip(
                              icon: Icons.check_circle_outline,
                              label: 'Reported',
                              value: DateFormat('MMM d, yyyy')
                                  .format(result.reportedAt!),
                              color: AppColors.success,
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed:
                                  _isPdfBusy ? null : () => _previewPdf(result),
                              icon: const Icon(
                                Icons.visibility_outlined,
                                size: 18,
                              ),
                              label: const Text('Preview'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.primary,
                                side: const BorderSide(color: AppColors.primary),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed:
                                  _isPdfBusy ? null : () => _sharePdf(result),
                              icon: const Icon(Icons.share_outlined, size: 18),
                              label: const Text('Share PDF'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // Result Values
                if (result.values.isNotEmpty)
                  Container(
                    width: double.infinity,
                    color: AppColors.white,
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Test Values', style: AppTextStyles.h3),
                        const SizedBox(height: 12),
                        const Divider(),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: Text(
                                  'Parameter',
                                  style: AppTextStyles.labelMedium,
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  'Value',
                                  style: AppTextStyles.labelMedium,
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  'Range',
                                  style: AppTextStyles.labelMedium,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Divider(),
                        ...result.values.entries.map((entry) {
                          final raw = entry.value;
                          final data = raw is Map
                              ? Map<String, dynamic>.from(raw)
                              : <String, dynamic>{'value': raw};
                          final valStr =
                              (data['value']?.toString().trim() ?? '');
                          final unitStr =
                              (data['unit']?.toString().trim() ?? '');
                          final rangeStr =
                              (data['range']?.toString().trim() ?? '');
                          final formattedVal = valStr.isEmpty
                              ? '-'
                              : unitStr.isEmpty
                                  ? valStr
                                  : '$valStr $unitStr';

                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: Text(
                                    entry.key,
                                    style: AppTextStyles.bodyMedium.copyWith(
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    formattedVal,
                                    style: AppTextStyles.bodyMedium.copyWith(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    rangeStr.isEmpty ? '-' : rangeStr,
                                    style: AppTextStyles.bodySmall,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),

                if (result.values.isNotEmpty) const SizedBox(height: 12),

                // Notes
                if (result.technicianNotes != null &&
                    result.technicianNotes!.isNotEmpty) ...[
                  Container(
                    width: double.infinity,
                    color: AppColors.white,
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Technician Notes', style: AppTextStyles.h3),
                        const SizedBox(height: 12),
                        const Divider(),
                        const SizedBox(height: 8),
                        Text(
                          result.technicianNotes!,
                          style: AppTextStyles.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                // Update Status
                Container(
                  width: double.infinity,
                  color: AppColors.white,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Update Status', style: AppTextStyles.h3),
                      const SizedBox(height: 12),
                      Row(
                        children: ResultStatus.values.map((status) {
                          final isSelected = result.status == status;
                          final color = resultStatusColor(status);
                          return Expanded(
                            child: GestureDetector(
                              onTap: () => _updateStatus(result, status),
                              child: Container(
                                margin: EdgeInsets.only(
                                  right: status == ResultStatus.values.last
                                      ? 0
                                      : 8,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected ? color : AppColors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color:
                                        isSelected ? color : AppColors.divider,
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
                    ],
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final ResultStatus status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final color = resultStatusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        resultStatusLabel(status),
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  const _InfoChip({
    required this.icon,
    required this.label,
    required this.value,
    this.color = AppColors.textSecondary,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppTextStyles.caption),
            Text(
              value,
              style: AppTextStyles.bodySmall.copyWith(
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
