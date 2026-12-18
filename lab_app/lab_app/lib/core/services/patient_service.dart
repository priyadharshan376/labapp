import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import 'firestore_service.dart';

final patientServiceProvider = Provider<PatientService>((ref) {
  return PatientService(ref.watch(firestoreProvider));
});

/// Shared stream of all patients ordered by name.
final patientsStreamProvider = StreamProvider<List<PatientModel>>((ref) {
  return ref.watch(patientServiceProvider).getPatients();
});

/// Live stream for a single patient document.
final patientStreamProvider =
    StreamProvider.family<PatientModel?, String>((ref, id) {
  return ref.watch(patientServiceProvider).watchPatient(id);
});

class PatientService {
  final FirebaseFirestore _db;
  PatientService(this._db);

  CollectionReference<Map<String, dynamic>> get _patients =>
      _db.collection('patients');

  /// Stream all patients ordered alphabetically by name.
  Stream<List<PatientModel>> getPatients() {
    return _patients.orderBy('name').snapshots().map((snap) => snap.docs
        .map((doc) => PatientModel.fromMap(doc.data(), doc.id))
        .toList());
  }

  /// Live stream for a single patient so edits reflect immediately.
  Stream<PatientModel?> watchPatient(String id) {
    return _patients.doc(id).snapshots().map((doc) {
      final data = doc.data();
      if (!doc.exists || data == null) return null;
      return PatientModel.fromMap(data, doc.id);
    });
  }

  /// Fetch a single patient once.
  Future<PatientModel?> getPatient(String id) async {
    if (id.trim().isEmpty) return null;
    final doc = await _patients.doc(id).get();
    final data = doc.data();
    if (!doc.exists || data == null) return null;
    return PatientModel.fromMap(data, doc.id);
  }

  /// Add a new patient and return its document ID.
  Future<String> addPatient(PatientModel patient) async {
    final doc = await _patients.add(patient.toMap());
    return doc.id;
  }

  /// Update an existing patient.
  Future<void> updatePatient(PatientModel patient) async {
    await _patients.doc(patient.id).update(patient.toMap());
  }

  /// Delete a patient by ID.
  Future<void> deletePatient(String id) async {
    await _patients.doc(id).delete();
  }

  /// Search patients by name, phone, or email.
  Stream<List<PatientModel>> searchPatients(String query) {
    final trimmed = query.trim().toLowerCase();
    if (trimmed.isEmpty) return getPatients();
    return getPatients().map((patients) => patients
        .where((p) =>
            p.name.toLowerCase().contains(trimmed) ||
            p.phone.toLowerCase().contains(trimmed) ||
            p.email.toLowerCase().contains(trimmed))
        .toList());
  }

  /// Stream appointments for a patient (sorted client-side, no composite index needed).
  Stream<List<AppointmentModel>> getPatientAppointments(String patientId) {
    return _db
        .collection('appointments')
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
}
