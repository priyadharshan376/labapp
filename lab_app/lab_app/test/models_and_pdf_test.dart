import 'package:flutter_test/flutter_test.dart';
import 'package:lab_app/core/constants/lab_constants.dart';
import 'package:lab_app/core/models/models.dart';
import 'package:lab_app/core/services/pdf_service.dart';

void main() {
  group('Models', () {
    test('PatientModel calculates non-negative age and serializes cleanly', () {
      final now = DateTime.now();
      final dob = DateTime(now.year - 30, now.month, now.day);
      final patient = PatientModel(
        id: 'p1',
        name: 'Asha Rao',
        email: 'asha@example.com',
        phone: '9876543210',
        gender: 'Female',
        dateOfBirth: dob,
        bloodGroup: 'O+',
        address: '12 Lab Street',
        registeredAt: now,
      );

      expect(patient.age, 30);

      final roundTrip = PatientModel.fromMap(patient.toMap(), 'p1');
      expect(roundTrip.name, 'Asha Rao');
      expect(roundTrip.bloodGroup, 'O+');

      final futurePatient = patient.copyWith(
        dateOfBirth: now.add(const Duration(days: 5)),
      );
      expect(futurePatient.age, 0);
    });

    test('AppointmentModel preserves patientPhone and defaults missing fields', () {
      final appt = AppointmentModel(
        id: 'a1',
        patientId: 'p1',
        patientName: 'Ravi Kumar',
        patientPhone: '9998887776',
        testType: 'Complete Blood Count (CBC)',
        appointmentDate: DateTime(2026, 6, 10),
        timeSlot: '9:00 AM',
        status: AppointmentStatus.confirmed,
        notes: 'Fasting',
        createdAt: DateTime(2026, 6, 1),
      );

      final roundTrip = AppointmentModel.fromMap(appt.toMap(), 'a1');
      expect(roundTrip.patientPhone, '9998887776');
      expect(roundTrip.status, AppointmentStatus.confirmed);

      final fallback = AppointmentModel.fromMap({}, 'a2');
      expect(fallback.status, AppointmentStatus.pending);
      expect(fallback.patientName, '');
    });

    test('TestResultModel normalizes nested values maps and copyWith clears reportedAt', () {
      final result = TestResultModel.fromMap({
        'patientId': 'p1',
        'patientName': 'Ravi Kumar',
        'testType': 'HbA1c',
        'status': 'ready',
        'values': <dynamic, dynamic>{
          'HbA1c': <dynamic, dynamic>{'value': 5.8, 'unit': '%', 'range': '< 5.7'},
        },
        'collectedAt': DateTime(2026, 6, 1).toIso8601String(),
        'reportedAt': DateTime(2026, 6, 2).toIso8601String(),
      }, 'r1');

      expect(result.values['HbA1c'], isA<Map<String, dynamic>>());
      expect(result.reportedAt, isNotNull);

      final reverted = result.copyWith(
        status: ResultStatus.processing,
        clearReportedAt: true,
      );
      expect(reverted.status, ResultStatus.processing);
      expect(reverted.reportedAt, isNull);
    });
  });

  group('Constants', () {
    test('Test types and time slots are non-empty and unique', () {
      expect(kTestTypes.toSet().length, kTestTypes.length);
      expect(kTimeSlots.toSet().length, kTimeSlots.length);
      expect(kBloodGroups.contains('O+'), isTrue);
      expect(kGenders, containsAll(['Male', 'Female', 'Other']));
    });
  });

  group('PdfService', () {
    test('generateReportBytes handles short IDs, special characters, and numeric values', () async {
      final patient = PatientModel(
        id: 'p1',
        name: 'John / Jr.',
        email: '',
        phone: '',
        gender: '',
        dateOfBirth: DateTime(1992, 5, 14),
        bloodGroup: '',
        address: '',
        registeredAt: DateTime(2026, 6, 1),
      );
      final result = TestResultModel(
        id: 'abc',
        patientId: 'p1',
        patientName: 'John / Jr.',
        appointmentId: '',
        testType: 'Complete Blood Count (CBC)',
        status: ResultStatus.ready,
        values: {
          'Haemoglobin': {'value': 14.5, 'unit': 'g/dL', 'range': '12-17'},
          'WBC': {'value': '', 'unit': null, 'range': ''},
        },
        technicianNotes: 'Sample verified.',
        collectedAt: DateTime(2026, 6, 1),
        reportedAt: DateTime(2026, 6, 2),
      );

      final bytes = await PdfService.generateReportBytes(
        result: result,
        patient: patient,
      );
      expect(bytes, isNotEmpty);
    });
  });
}
