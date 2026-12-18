import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import 'firestore_service.dart';

final resultServiceProvider = Provider<ResultService>((ref) {
  return ResultService(ref.watch(firestoreProvider));
});

/// Shared stream of all test results ordered by collection date descending.
final resultsStreamProvider = StreamProvider<List<TestResultModel>>((ref) {
  return ref.watch(resultServiceProvider).getResults();
});

/// Live stream for a single test result document.
final resultStreamProvider =
    StreamProvider.family<TestResultModel?, String>((ref, id) {
  return ref.watch(resultServiceProvider).watchResult(id);
});

/// Stream of test results for a specific patient.
final patientResultsProvider =
    StreamProvider.family<List<TestResultModel>, String>((ref, patientId) {
  return ref.watch(resultServiceProvider).getResultsByPatient(patientId);
});

class ResultService {
  final FirebaseFirestore _db;
  ResultService(this._db);

  CollectionReference<Map<String, dynamic>> get _results =>
      _db.collection('results');

  /// Stream all results ordered by collectedAt descending.
  Stream<List<TestResultModel>> getResults() {
    return _results
        .orderBy('collectedAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => TestResultModel.fromMap(doc.data(), doc.id))
            .toList());
  }

  /// Stream results filtered by [status] without requiring a composite index.
  Stream<List<TestResultModel>> getResultsByStatus(ResultStatus status) {
    return _results
        .where('status', isEqualTo: status.name)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((doc) => TestResultModel.fromMap(doc.data(), doc.id))
          .toList();
      list.sort((a, b) => b.collectedAt.compareTo(a.collectedAt));
      return list;
    });
  }

  /// Stream results belonging to a given patient.
  Stream<List<TestResultModel>> getResultsByPatient(String patientId) {
    return _results
        .where('patientId', isEqualTo: patientId)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((doc) => TestResultModel.fromMap(doc.data(), doc.id))
          .toList();
      list.sort((a, b) => b.collectedAt.compareTo(a.collectedAt));
      return list;
    });
  }

  /// Live stream for a single result so edits/status updates reflect immediately.
  Stream<TestResultModel?> watchResult(String id) {
    return _results.doc(id).snapshots().map((doc) {
      final data = doc.data();
      if (!doc.exists || data == null) return null;
      return TestResultModel.fromMap(data, doc.id);
    });
  }

  /// Fetch a single result once.
  Future<TestResultModel?> getResult(String id) async {
    if (id.trim().isEmpty) return null;
    final doc = await _results.doc(id).get();
    final data = doc.data();
    if (!doc.exists || data == null) return null;
    return TestResultModel.fromMap(data, doc.id);
  }

  /// Add a new test result and return its document ID.
  Future<String> addResult(TestResultModel result) async {
    final doc = await _results.add(result.toMap());
    return doc.id;
  }

  /// Update an existing test result.
  Future<void> updateResult(TestResultModel result) async {
    await _results.doc(result.id).update(result.toMap());
  }

  /// Update status and sync [reportedAt] cleanly.
  Future<void> updateStatus(String id, ResultStatus status) async {
    final update = <String, dynamic>{
      'status': status.name,
      'reportedAt':
          status == ResultStatus.ready ? DateTime.now().toIso8601String() : null,
    };
    await _results.doc(id).update(update);
  }

  /// Delete a test result.
  Future<void> deleteResult(String id) async {
    await _results.doc(id).delete();
  }
}
