// lib/models/student.dart

import 'package:cloud_firestore/cloud_firestore.dart';

class Student {
  final String id;
  final String rollNo;
  final String rollNoNormalized;
  final String name;
  final String sectionId;
  final String phoneNo;
  final DateTime createdAt;
  final DateTime updatedAt;

  Student({
    required this.id,
    required this.rollNo,
    required this.rollNoNormalized,
    required this.name,
    required this.sectionId,
    required this.phoneNo,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Student.fromMap(Map<String, dynamic> map, String documentId) {
    return Student(
      id: documentId,
      rollNo: map['rollNo'] ?? '',
      rollNoNormalized: map['rollNoNormalized'] ?? '',
      name: map['name'] ?? '',
      sectionId: map['sectionId'] ?? '',
      phoneNo: map['phoneNo'] ?? '',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'rollNo': rollNo,
      'rollNoNormalized': rollNoNormalized,
      'name': name,
      'sectionId': sectionId,
      'phoneNo': phoneNo,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  Student copyWith({
    String? id,
    String? rollNo,
    String? rollNoNormalized,
    String? name,
    String? sectionId,
    String? phoneNo,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Student(
      id: id ?? this.id,
      rollNo: rollNo ?? this.rollNo,
      rollNoNormalized: rollNoNormalized ?? this.rollNoNormalized,
      name: name ?? this.name,
      sectionId: sectionId ?? this.sectionId,
      phoneNo: phoneNo ?? this.phoneNo,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
