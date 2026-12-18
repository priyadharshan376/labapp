import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';

final firestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

final appointmentServiceProvider = Provider<AppointmentService>((ref) {
  return AppointmentService(ref.watch(firestoreProvider));
});

/// Shared stream of all appointments ordered by date ascending.
final appointmentsStreamProvider =
    StreamProvider<List<AppointmentModel>>((ref) {
  return ref.watch(appointmentServiceProvider).getAppointments();
});

/// Stream of appointments for a specific normalized calendar day.
final appointmentsByDateProvider =
    StreamProvider.family<List<AppointmentModel>, DateTime>((ref, date) {
  final normalized = DateTime(date.year, date.month, date.day);
  return ref.watch(appointmentServiceProvider).getAppointmentsByDate(normalized);
});

/// Stream of appointments belonging to a specific patient.
final patientAppointmentsProvider =
    StreamProvider.family<List<AppointmentModel>, String>((ref, patientId) {
  return ref
      .watch(appointmentServiceProvider)
      .getAppointmentsByPatient(patientId);
});

class AppointmentService {
  final FirebaseFirestore _db;
  AppointmentService(this._db);

  CollectionReference<Map<String, dynamic>> get _appointments =>
      _db.collection('appointments');

  /// Stream all appointments ordered by appointmentDate ascending.
  Stream<List<AppointmentModel>> getAppointments() {
    return _appointments
        .orderBy('appointmentDate', descending: false)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => AppointmentModel.fromMap(doc.data(), doc.id))
            .toList());
  }

  /// Stream appointments for a specific calendar date.
  Stream<List<AppointmentModel>> getAppointmentsByDate(DateTime date) {
    final start = DateTime(date.year, date.month, date.day);
    final end = start.add(const Duration(days: 1));
    return _appointments
        .where(
          'appointmentDate',
          isGreaterThanOrEqualTo: start.toIso8601String(),
        )
        .where('appointmentDate', isLessThan: end.toIso8601String())
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((doc) => AppointmentModel.fromMap(doc.data(), doc.id))
          .toList();
      list.sort((a, b) => a.appointmentDate.compareTo(b.appointmentDate));
      return list;
    });
  }

  /// Stream appointments for a given patient without requiring a composite index.
  Stream<List<AppointmentModel>> getAppointmentsByPatient(String patientId) {
    return _appointments
        .where('patientId', isEqualTo: patientId)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((doc) => AppointmentModel.fromMap(doc.data(), doc.id))
          .toList();
      list.sort((a, b) => b.appointmentDate.compareTo(a.appointmentDate));
      return list;
    });
  }

  /// Book a new appointment.
  Future<String> bookAppointment(AppointmentModel appointment) async {
    final doc = await _appointments.add(appointment.toMap());
    return doc.id;
  }

  /// Update appointment status.
  Future<void> updateStatus(String id, AppointmentStatus status) async {
    await _appointments.doc(id).update({'status': status.name});
  }

  /// Delete an appointment.
  Future<void> deleteAppointment(String id) async {
    await _appointments.doc(id).delete();
  }

  /// Returns non-cancelled booked time slots for [date] without needing a
  /// composite Firestore index.
  Future<List<String>> getBookedSlots(DateTime date) async {
    final start = DateTime(date.year, date.month, date.day);
    final end = start.add(const Duration(days: 1));
    final snap = await _appointments
        .where(
          'appointmentDate',
          isGreaterThanOrEqualTo: start.toIso8601String(),
        )
        .where('appointmentDate', isLessThan: end.toIso8601String())
        .get();

    return snap.docs
        .where((doc) => doc.data()['status'] != AppointmentStatus.cancelled.name)
        .map((doc) => (doc.data()['timeSlot'] ?? '').toString())
        .where((slot) => slot.isNotEmpty)
        .toList();
  }
}
