// lib/models/student.dart

import 'package:cloud_firestore/cloud_firestore.dart';

class Student {
  final String id;
  final String rollNo;
  final String rollNoNormalized;
  final String name;
  final String sectionId;
  final String phoneNo;
  final String department;
  final String year;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String email;
  final String role;
  final String? authUid;
  final String plainPassword;
  final bool requiresPasswordChange;

  Student({
    required this.id,
    required this.rollNo,
    required this.rollNoNormalized,
    required this.name,
    required this.sectionId,
    required this.phoneNo,
    this.department = '',
    this.year = '',
    required this.createdAt,
    required this.updatedAt,
    this.email = '',
    this.role = 'student',
    this.authUid,
    this.plainPassword = '',
    this.requiresPasswordChange = true,
  });

  factory Student.fromMap(Map<String, dynamic> map, String documentId) {
    return Student(
      id: documentId,
      rollNo: map['rollNo'] ?? '',
      rollNoNormalized: map['rollNoNormalized'] ?? '',
      name: map['name'] ?? '',
      sectionId: map['sectionId'] ?? '',
      phoneNo: map['phoneNo'] ?? '',
      department: map['department'] ?? '',
      year: map['year'] ?? '',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      email: map['email'] ?? '',
      role: map['role'] ?? 'student',
      authUid: map['authUid'],
      plainPassword: map['plainPassword'] ?? '',
      requiresPasswordChange: map['requiresPasswordChange'] ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'rollNo': rollNo,
      'rollNoNormalized': rollNoNormalized,
      'name': name,
      'sectionId': sectionId,
      'phoneNo': phoneNo,
      'department': department,
      'year': year,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'email': email,
      'role': role,
      'authUid': authUid,
      'plainPassword': plainPassword,
      'requiresPasswordChange': requiresPasswordChange,
    };
  }

  Student copyWith({
    String? id,
    String? rollNo,
    String? rollNoNormalized,
    String? name,
    String? sectionId,
    String? phoneNo,
    String? department,
    String? year,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? email,
    String? role,
    String? authUid,
    String? plainPassword,
    bool? requiresPasswordChange,
  }) {
    return Student(
      id: id ?? this.id,
      rollNo: rollNo ?? this.rollNo,
      rollNoNormalized: rollNoNormalized ?? this.rollNoNormalized,
      name: name ?? this.name,
      sectionId: sectionId ?? this.sectionId,
      phoneNo: phoneNo ?? this.phoneNo,
      department: department ?? this.department,
      year: year ?? this.year,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      email: email ?? this.email,
      role: role ?? this.role,
      authUid: authUid ?? this.authUid,
      plainPassword: plainPassword ?? this.plainPassword,
      requiresPasswordChange: requiresPasswordChange ?? this.requiresPasswordChange,
    );
  }
}
