import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/lab_constants.dart';
import '../../../core/models/models.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/firestore_service.dart';
import '../../../core/services/patient_service.dart';
import '../../../core/services/result_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../patients/screens/add_patient_screen.dart';
import '../../results/screens/add_result_screen.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  String _resolveDisplayName(WidgetRef ref) {
    final user = ref.watch(authStateProvider).valueOrNull ??
        ref.watch(firebaseAuthProvider).currentUser;
    final displayName = user?.displayName?.trim() ?? '';
    if (displayName.isNotEmpty) return displayName;
    final email = user?.email?.trim() ?? '';
    if (email.contains('@')) {
      final prefix = email.split('@').first.trim();
      if (prefix.isNotEmpty) return prefix;
    }
    return 'Admin';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final greeting = now.hour < 12
        ? 'Good Morning'
        : now.hour < 17
            ? 'Good Afternoon'
            : 'Good Evening';
    final displayName = _resolveDisplayName(ref);

    final patientsAsync = ref.watch(patientsStreamProvider);
    final appointmentsAsync = ref.watch(appointmentsStreamProvider);
    final resultsAsync = ref.watch(resultsStreamProvider);

    final patients = patientsAsync.valueOrNull ?? [];
    final allAppointments = appointmentsAsync.valueOrNull ?? [];
    final allResults = resultsAsync.valueOrNull ?? [];

    final todayAppointments = allAppointments.where((a) {
      final d = a.appointmentDate;
      return d.year == now.year && d.month == now.month && d.day == now.day;
    }).toList();

    final pendingResults =
        allResults.where((r) => r.status == ResultStatus.pending).toList();
    final readyCount =
        allResults.where((r) => r.status == ResultStatus.ready).length;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          ref.invalidate(patientsStreamProvider);
          ref.invalidate(appointmentsStreamProvider);
          ref.invalidate(resultsStreamProvider);
          await Future.delayed(const Duration(milliseconds: 400));
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Greeting header
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.primaryDark],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$greeting! 👋',
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 14,
                              color: Colors.white70,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            DateFormat('EEEE, MMM d yyyy').format(now),
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 12,
                              color: Colors.white60,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.biotech_rounded,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),
              const Text('Overview', style: AppTextStyles.h3),
              const SizedBox(height: 12),
              GridView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  mainAxisExtent: 136,
                ),
                children: [
                  _StatCard(
                    title: 'Total Patients',
                    value: patients.length.toString(),
                    icon: Iconsax.people,
                    color: AppColors.primary,
                    subtitle: 'Registered',
                  ),
                  _StatCard(
                    title: "Today's Appts",
                    value: todayAppointments
                        .where((a) => a.status != AppointmentStatus.cancelled)
                        .length
                        .toString(),
                    icon: Iconsax.calendar,
                    color: AppColors.secondary,
                    subtitle: 'Scheduled',
                  ),
                  _StatCard(
                    title: 'Pending Results',
                    value: pendingResults.length.toString(),
                    icon: Iconsax.timer,
                    color: AppColors.warning,
                    subtitle: 'Awaiting',
                  ),
                  _StatCard(
                    title: 'Ready Results',
                    value: readyCount.toString(),
                    icon: Iconsax.tick_circle,
                    color: AppColors.success,
                    subtitle: 'Completed',
                  ),
                ],
              ),

              const SizedBox(height: 20),
              _SectionHeader(
                title: "Today's Appointments",
                onViewAll: () => context.go(AppRoutes.appointments),
              ),
              const SizedBox(height: 8),
              _TodayAppointmentsSection(
                appointmentsAsync: appointmentsAsync,
                todayAppointments: todayAppointments,
              ),

              const SizedBox(height: 20),
              _SectionHeader(
                title: 'Pending Results',
                onViewAll: () => context.go(AppRoutes.results),
              ),
              const SizedBox(height: 8),
              _PendingResultsSection(
                resultsAsync: resultsAsync,
                pendingResults: pendingResults,
              ),

              const SizedBox(height: 20),
              const Text('Quick Actions', style: AppTextStyles.h3),
              const SizedBox(height: 12),
              GridView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  mainAxisExtent: 74,
                ),
                children: [
                  _QuickAction(
                    icon: Iconsax.calendar_add,
                    label: 'Book Appointment',
                    color: AppColors.primary,
                    onTap: () => context.go(AppRoutes.bookAppointment),
                  ),
                  _QuickAction(
                    icon: Iconsax.user_add,
                    label: 'Add Patient',
                    color: AppColors.secondary,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AddPatientScreen(),
                      ),
                    ),
                  ),
                  _QuickAction(
                    icon: Iconsax.document_upload,
                    label: 'Add Result',
                    color: AppColors.success,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AddResultScreen(),
                      ),
                    ),
                  ),
                  _QuickAction(
                    icon: Iconsax.chart,
                    label: 'View Results',
                    color: AppColors.warning,
                    onTap: () => context.go(AppRoutes.results),
                  ),
                ],
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final VoidCallback onViewAll;
  const _SectionHeader({required this.title, required this.onViewAll});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            title,
            style: AppTextStyles.h3,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        TextButton(
          onPressed: onViewAll,
          child: const Text(
            'View All',
            style: TextStyle(
              fontFamily: 'Poppins',
              color: AppColors.primary,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final String subtitle;
  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  subtitle,
                  style: AppTextStyles.caption,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: color,
                    height: 1.1,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TodayAppointmentsSection extends StatelessWidget {
  final AsyncValue<List<AppointmentModel>> appointmentsAsync;
  final List<AppointmentModel> todayAppointments;

  const _TodayAppointmentsSection({
    required this.appointmentsAsync,
    required this.todayAppointments,
  });

  @override
  Widget build(BuildContext context) {
    if (appointmentsAsync.hasError) {
      return const _InfoBanner(
        icon: Icons.error_outline_rounded,
        color: AppColors.danger,
        text: 'Unable to load appointments.',
      );
    }
    if (appointmentsAsync.isLoading && todayAppointments.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(12),
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }
    if (todayAppointments.isEmpty) {
      return _InfoBanner(
        icon: Icons.event_available_outlined,
        color: AppColors.textHint.withValues(alpha: 0.7),
        text: 'No appointments today',
        textColor: AppColors.textSecondary,
      );
    }
    return Column(
      children: todayAppointments.take(3).map((a) {
        final dotColor = appointmentStatusColor(a.status);
        return GestureDetector(
          onTap: () => context.go(AppRoutes.appointments),
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.divider),
            ),
            child: Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    a.timeSlot,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        a.patientName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        a.testType,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _PendingResultsSection extends StatelessWidget {
  final AsyncValue<List<TestResultModel>> resultsAsync;
  final List<TestResultModel> pendingResults;

  const _PendingResultsSection({
    required this.resultsAsync,
    required this.pendingResults,
  });

  @override
  Widget build(BuildContext context) {
    if (resultsAsync.hasError) {
      return const _InfoBanner(
        icon: Icons.error_outline_rounded,
        color: AppColors.danger,
        text: 'Unable to load pending results.',
      );
    }
    if (resultsAsync.isLoading && pendingResults.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(12),
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }
    if (pendingResults.isEmpty) {
      return _InfoBanner(
        icon: Icons.check_circle_outline,
        color: AppColors.success.withValues(alpha: 0.7),
        text: 'No pending results!',
        textColor: AppColors.success,
      );
    }
    return Column(
      children: pendingResults.take(3).map((r) {
        return GestureDetector(
          onTap: () => context.go('${AppRoutes.results}/${r.id}'),
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.divider),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.warningLight,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.hourglass_empty_rounded,
                    color: AppColors.warning,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r.patientName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        r.testType,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  DateFormat('MMM d').format(r.collectedAt),
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _InfoBanner extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;
  final Color? textColor;

  const _InfoBanner({
    required this.icon,
    required this.color,
    required this.text,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: AppTextStyles.bodyMedium.copyWith(
                color: textColor ?? color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.divider),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodySmall.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
