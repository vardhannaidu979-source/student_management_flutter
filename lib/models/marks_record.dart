// lib/models/marks_record.dart

import 'package:cloud_firestore/cloud_firestore.dart';

class MarksRecord {
  final String id;
  final String sectionId;
  final String studentId;
  final String assessmentLabel; // e.g. "Week 3 Test"
  final DateTime assessmentDate;
  final double marksObtained;
  final double maxMarks;
  final DateTime enteredAt;
  final DateTime updatedAt;

  MarksRecord({
    required this.id,
    required this.sectionId,
    required this.studentId,
    required this.assessmentLabel,
    required this.assessmentDate,
    required this.marksObtained,
    required this.maxMarks,
    required this.enteredAt,
    required this.updatedAt,
  });

  factory MarksRecord.fromMap(Map<String, dynamic> map, String documentId) {
    return MarksRecord(
      id: documentId,
      sectionId: map['sectionId'] ?? '',
      studentId: map['studentId'] ?? '',
      assessmentLabel: map['assessmentLabel'] ?? '',
      assessmentDate: (map['assessmentDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      marksObtained: (map['marksObtained'] ?? 0).toDouble(),
      maxMarks: (map['maxMarks'] ?? 0).toDouble(),
      enteredAt: (map['enteredAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'sectionId': sectionId,
      'studentId': studentId,
      'assessmentLabel': assessmentLabel,
      'assessmentDate': Timestamp.fromDate(assessmentDate),
      'marksObtained': marksObtained,
      'maxMarks': maxMarks,
      'enteredAt': Timestamp.fromDate(enteredAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  MarksRecord copyWith({
    String? id,
    String? sectionId,
    String? studentId,
    String? assessmentLabel,
    DateTime? assessmentDate,
    double? marksObtained,
    double? maxMarks,
    DateTime? enteredAt,
    DateTime? updatedAt,
  }) {
    return MarksRecord(
      id: id ?? this.id,
      sectionId: sectionId ?? this.sectionId,
      studentId: studentId ?? this.studentId,
      assessmentLabel: assessmentLabel ?? this.assessmentLabel,
      assessmentDate: assessmentDate ?? this.assessmentDate,
      marksObtained: marksObtained ?? this.marksObtained,
      maxMarks: maxMarks ?? this.maxMarks,
      enteredAt: enteredAt ?? this.enteredAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
