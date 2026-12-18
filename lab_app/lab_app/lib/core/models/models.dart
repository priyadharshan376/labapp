/// Safely parses ISO strings, DateTime objects, or Firestore Timestamp-like
/// objects without requiring a hard dependency on cloud_firestore.
DateTime _parseDateTime(dynamic value, DateTime fallback) {
  if (value == null) return fallback;
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value) ?? fallback;
  try {
    final result = (value as dynamic).toDate();
    if (result is DateTime) return result;
  } catch (_) {}
  return fallback;
}

DateTime? _parseNullableDateTime(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  try {
    final result = (value as dynamic).toDate();
    if (result is DateTime) return result;
  } catch (_) {}
  return null;
}

/// Normalizes a nested map from Firestore into `Map<String, dynamic>`.
Map<String, dynamic> normalizeResultValues(dynamic raw) {
  if (raw is! Map) return {};
  final normalized = <String, dynamic>{};
  raw.forEach((key, value) {
    final keyStr = key?.toString() ?? '';
    if (keyStr.isEmpty) return;
    if (value is Map) {
      normalized[keyStr] = Map<String, dynamic>.from(value);
    } else {
      normalized[keyStr] = value;
    }
  });
  return normalized;
}

// ─── User Model ────────────────────────────────────────────────────────────────

enum UserRole { admin, staff, patient }

class UserModel {
  final String id;
  final String name;
  final String email;
  final String phone;
  final UserRole role;
  final DateTime createdAt;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    required this.createdAt,
  });

  factory UserModel.fromMap(Map<String, dynamic> map, String id) {
    return UserModel(
      id: id,
      name: (map['name'] ?? '').toString(),
      email: (map['email'] ?? '').toString(),
      phone: (map['phone'] ?? '').toString(),
      role: UserRole.values.firstWhere(
        (r) => r.name == map['role'],
        orElse: () => UserRole.patient,
      ),
      createdAt: _parseDateTime(map['createdAt'], DateTime.now()),
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'email': email,
        'phone': phone,
        'role': role.name,
        'createdAt': createdAt.toIso8601String(),
      };

  UserModel copyWith({
    String? name,
    String? email,
    String? phone,
    UserRole? role,
  }) {
    return UserModel(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      createdAt: createdAt,
    );
  }
}

// ─── Patient Model ─────────────────────────────────────────────────────────────

class PatientModel {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String gender;
  final DateTime dateOfBirth;
  final String bloodGroup;
  final String address;
  final DateTime registeredAt;

  const PatientModel({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.gender,
    required this.dateOfBirth,
    required this.bloodGroup,
    required this.address,
    required this.registeredAt,
  });

  int get age {
    final now = DateTime.now();
    int age = now.year - dateOfBirth.year;
    if (now.month < dateOfBirth.month ||
        (now.month == dateOfBirth.month && now.day < dateOfBirth.day)) {
      age--;
    }
    return age < 0 ? 0 : age;
  }

  factory PatientModel.fromMap(Map<String, dynamic> map, String id) {
    return PatientModel(
      id: id,
      name: (map['name'] ?? '').toString(),
      email: (map['email'] ?? '').toString(),
      phone: (map['phone'] ?? '').toString(),
      gender: (map['gender'] ?? '').toString(),
      dateOfBirth: _parseDateTime(map['dateOfBirth'], DateTime(2000)),
      bloodGroup: (map['bloodGroup'] ?? '').toString(),
      address: (map['address'] ?? '').toString(),
      registeredAt: _parseDateTime(map['registeredAt'], DateTime.now()),
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'email': email,
        'phone': phone,
        'gender': gender,
        'dateOfBirth': dateOfBirth.toIso8601String(),
        'bloodGroup': bloodGroup,
        'address': address,
        'registeredAt': registeredAt.toIso8601String(),
      };

  PatientModel copyWith({
    String? name,
    String? email,
    String? phone,
    String? gender,
    DateTime? dateOfBirth,
    String? bloodGroup,
    String? address,
  }) {
    return PatientModel(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      gender: gender ?? this.gender,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      address: address ?? this.address,
      registeredAt: registeredAt,
    );
  }
}

// ─── Appointment Model ─────────────────────────────────────────────────────────

enum AppointmentStatus { pending, confirmed, completed, cancelled }

class AppointmentModel {
  final String id;
  final String patientId;
  final String patientName;
  final String? patientPhone;
  final String testType;
  final DateTime appointmentDate;
  final String timeSlot;
  final AppointmentStatus status;
  final String? notes;
  final DateTime createdAt;

  const AppointmentModel({
    required this.id,
    required this.patientId,
    required this.patientName,
    this.patientPhone,
    required this.testType,
    required this.appointmentDate,
    required this.timeSlot,
    required this.status,
    this.notes,
    required this.createdAt,
  });

  factory AppointmentModel.fromMap(Map<String, dynamic> map, String id) {
    return AppointmentModel(
      id: id,
      patientId: (map['patientId'] ?? '').toString(),
      patientName: (map['patientName'] ?? '').toString(),
      patientPhone: map['patientPhone']?.toString(),
      testType: (map['testType'] ?? '').toString(),
      appointmentDate: _parseDateTime(map['appointmentDate'], DateTime.now()),
      timeSlot: (map['timeSlot'] ?? '').toString(),
      status: AppointmentStatus.values.firstWhere(
        (s) => s.name == map['status'],
        orElse: () => AppointmentStatus.pending,
      ),
      notes: map['notes']?.toString(),
      createdAt: _parseDateTime(map['createdAt'], DateTime.now()),
    );
  }

  Map<String, dynamic> toMap() => {
        'patientId': patientId,
        'patientName': patientName,
        'patientPhone': patientPhone,
        'testType': testType,
        'appointmentDate': appointmentDate.toIso8601String(),
        'timeSlot': timeSlot,
        'status': status.name,
        'notes': notes,
        'createdAt': createdAt.toIso8601String(),
      };

  AppointmentModel copyWith({
    String? patientId,
    String? patientName,
    String? patientPhone,
    String? testType,
    DateTime? appointmentDate,
    String? timeSlot,
    AppointmentStatus? status,
    String? notes,
  }) {
    return AppointmentModel(
      id: id,
      patientId: patientId ?? this.patientId,
      patientName: patientName ?? this.patientName,
      patientPhone: patientPhone ?? this.patientPhone,
      testType: testType ?? this.testType,
      appointmentDate: appointmentDate ?? this.appointmentDate,
      timeSlot: timeSlot ?? this.timeSlot,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      createdAt: createdAt,
    );
  }
}

// ─── Test Result Model ─────────────────────────────────────────────────────────

enum ResultStatus { pending, processing, ready }

class TestResultModel {
  final String id;
  final String patientId;
  final String patientName;
  final String appointmentId;
  final String testType;
  final ResultStatus status;
  final Map<String, dynamic> values;
  final String? reportUrl;
  final String? technicianNotes;
  final DateTime collectedAt;
  final DateTime? reportedAt;

  const TestResultModel({
    required this.id,
    required this.patientId,
    required this.patientName,
    required this.appointmentId,
    required this.testType,
    required this.status,
    required this.values,
    this.reportUrl,
    this.technicianNotes,
    required this.collectedAt,
    this.reportedAt,
  });

  factory TestResultModel.fromMap(Map<String, dynamic> map, String id) {
    return TestResultModel(
      id: id,
      patientId: (map['patientId'] ?? '').toString(),
      patientName: (map['patientName'] ?? '').toString(),
      appointmentId: (map['appointmentId'] ?? '').toString(),
      testType: (map['testType'] ?? '').toString(),
      status: ResultStatus.values.firstWhere(
        (s) => s.name == map['status'],
        orElse: () => ResultStatus.pending,
      ),
      values: normalizeResultValues(map['values']),
      reportUrl: map['reportUrl']?.toString(),
      technicianNotes: map['technicianNotes']?.toString(),
      collectedAt: _parseDateTime(map['collectedAt'], DateTime.now()),
      reportedAt: _parseNullableDateTime(map['reportedAt']),
    );
  }

  Map<String, dynamic> toMap() => {
        'patientId': patientId,
        'patientName': patientName,
        'appointmentId': appointmentId,
        'testType': testType,
        'status': status.name,
        'values': values,
        'reportUrl': reportUrl,
        'technicianNotes': technicianNotes,
        'collectedAt': collectedAt.toIso8601String(),
        'reportedAt': reportedAt?.toIso8601String(),
      };

  TestResultModel copyWith({
    String? patientId,
    String? patientName,
    String? appointmentId,
    String? testType,
    ResultStatus? status,
    Map<String, dynamic>? values,
    String? reportUrl,
    String? technicianNotes,
    DateTime? collectedAt,
    DateTime? reportedAt,
    bool clearReportedAt = false,
  }) {
    return TestResultModel(
      id: id,
      patientId: patientId ?? this.patientId,
      patientName: patientName ?? this.patientName,
      appointmentId: appointmentId ?? this.appointmentId,
      testType: testType ?? this.testType,
      status: status ?? this.status,
      values: values ?? this.values,
      reportUrl: reportUrl ?? this.reportUrl,
      technicianNotes: technicianNotes ?? this.technicianNotes,
      collectedAt: collectedAt ?? this.collectedAt,
      reportedAt: clearReportedAt ? null : (reportedAt ?? this.reportedAt),
    );
  }
}
