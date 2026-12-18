import 'package:flutter/material.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

/// Supported diagnostic lab test types across booking and reporting screens.
const List<String> kTestTypes = [
  'Complete Blood Count (CBC)',
  'Blood Sugar (Fasting)',
  'Blood Sugar (Random)',
  'HbA1c',
  'Lipid Profile',
  'Liver Function Test (LFT)',
  'Kidney Function Test (KFT)',
  'Thyroid Profile (T3/T4/TSH)',
  'Urine Routine',
  'COVID-19 RT-PCR',
  'Dengue NS1 Antigen',
  'Vitamin D',
  'Vitamin B12',
  'ECG',
  'X-Ray',
  'Ultrasound',
];

/// Available daily appointment time slots.
const List<String> kTimeSlots = [
  '8:00 AM',
  '8:30 AM',
  '9:00 AM',
  '9:30 AM',
  '10:00 AM',
  '10:30 AM',
  '11:00 AM',
  '11:30 AM',
  '12:00 PM',
  '12:30 PM',
  '2:00 PM',
  '2:30 PM',
  '3:00 PM',
  '3:30 PM',
  '4:00 PM',
  '4:30 PM',
  '5:00 PM',
];

/// Valid blood groups for patient registration.
const List<String> kBloodGroups = [
  'A+',
  'A-',
  'B+',
  'B-',
  'AB+',
  'AB-',
  'O+',
  'O-',
];

/// Valid genders for patient registration.
const List<String> kGenders = ['Male', 'Female', 'Other'];

/// Maps an [AppointmentStatus] to its display color.
Color appointmentStatusColor(AppointmentStatus status) {
  switch (status) {
    case AppointmentStatus.pending:
      return AppColors.warning;
    case AppointmentStatus.confirmed:
      return AppColors.primary;
    case AppointmentStatus.completed:
      return AppColors.success;
    case AppointmentStatus.cancelled:
      return AppColors.danger;
  }
}

/// Maps an [AppointmentStatus] to a capitalized label.
String appointmentStatusLabel(AppointmentStatus status) {
  final name = status.name;
  return name[0].toUpperCase() + name.substring(1);
}

/// Maps a [ResultStatus] to its display color.
Color resultStatusColor(ResultStatus status) {
  switch (status) {
    case ResultStatus.pending:
      return AppColors.warning;
    case ResultStatus.processing:
      return AppColors.primary;
    case ResultStatus.ready:
      return AppColors.success;
  }
}

/// Maps a [ResultStatus] to a capitalized label.
String resultStatusLabel(ResultStatus status) {
  final name = status.name;
  return name[0].toUpperCase() + name.substring(1);
}

/// Maps a [ResultStatus] to its status icon.
IconData resultStatusIcon(ResultStatus status) {
  switch (status) {
    case ResultStatus.pending:
      return Icons.hourglass_empty_rounded;
    case ResultStatus.processing:
      return Icons.science_outlined;
    case ResultStatus.ready:
      return Icons.check_circle_outline_rounded;
  }
}
