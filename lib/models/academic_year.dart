// lib/models/academic_year.dart

import 'package:cloud_firestore/cloud_firestore.dart';

class AcademicYear {
  final String id;
  final String name;
  final DateTime createdAt;

  AcademicYear({
    required this.id,
    required this.name,
    required this.createdAt,
  });

  factory AcademicYear.fromMap(Map<String, dynamic> map, String documentId) {
    return AcademicYear(
      id: documentId,
      name: map['name'] ?? '',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
