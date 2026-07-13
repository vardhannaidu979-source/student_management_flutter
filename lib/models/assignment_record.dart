// lib/models/assignment_record.dart

import 'package:cloud_firestore/cloud_firestore.dart';

class AssignmentRecord {
  final String id;
  final String sectionId;
  final String studentId;
  final String assignmentLabel; // e.g. "Assignment 1"
  final DateTime dueDate;
  final bool isCompleted;
  final DateTime updatedAt;

  AssignmentRecord({
    required this.id,
    required this.sectionId,
    required this.studentId,
    required this.assignmentLabel,
    required this.dueDate,
    required this.isCompleted,
    required this.updatedAt,
  });

  factory AssignmentRecord.fromMap(Map<String, dynamic> map, String documentId) {
    return AssignmentRecord(
      id: documentId,
      sectionId: map['sectionId'] ?? '',
      studentId: map['studentId'] ?? '',
      assignmentLabel: map['assignmentLabel'] ?? '',
      dueDate: (map['dueDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isCompleted: map['isCompleted'] ?? false,
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'sectionId': sectionId,
      'studentId': studentId,
      'assignmentLabel': assignmentLabel,
      'dueDate': Timestamp.fromDate(dueDate),
      'isCompleted': isCompleted,
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  AssignmentRecord copyWith({
    String? id,
    String? sectionId,
    String? studentId,
    String? assignmentLabel,
    DateTime? dueDate,
    bool? isCompleted,
    DateTime? updatedAt,
  }) {
    return AssignmentRecord(
      id: id ?? this.id,
      sectionId: sectionId ?? this.sectionId,
      studentId: studentId ?? this.studentId,
      assignmentLabel: assignmentLabel ?? this.assignmentLabel,
      dueDate: dueDate ?? this.dueDate,
      isCompleted: isCompleted ?? this.isCompleted,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
