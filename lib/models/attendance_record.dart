// lib/models/attendance_record.dart

import 'package:cloud_firestore/cloud_firestore.dart';

enum AttendanceStatus { present, absent }

class AttendanceRecord {
  final String id;
  final String sectionId;
  final String studentId;
  final DateTime date; // Store as date with time truncated to 00:00:00
  final AttendanceStatus status;
  final bool locked;
  final DateTime markedAt;
  final int saveCount; // To track if it has been edited exactly once

  AttendanceRecord({
    required this.id,
    required this.sectionId,
    required this.studentId,
    required this.date,
    required this.status,
    this.locked = false,
    required this.markedAt,
    this.saveCount = 1,
  });

  factory AttendanceRecord.fromMap(Map<String, dynamic> map, String documentId) {
    return AttendanceRecord(
      id: documentId,
      sectionId: map['sectionId'] ?? '',
      studentId: map['studentId'] ?? '',
      date: (map['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      status: map['status'] == 'absent' ? AttendanceStatus.absent : AttendanceStatus.present,
      locked: map['locked'] ?? false,
      markedAt: (map['markedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      saveCount: map['saveCount'] ?? 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'sectionId': sectionId,
      'studentId': studentId,
      'date': Timestamp.fromDate(date),
      'status': status == AttendanceStatus.absent ? 'absent' : 'present',
      'locked': locked,
      'markedAt': Timestamp.fromDate(markedAt),
      'saveCount': saveCount,
    };
  }

  AttendanceRecord copyWith({
    String? id,
    String? sectionId,
    String? studentId,
    DateTime? date,
    AttendanceStatus? status,
    bool? locked,
    DateTime? markedAt,
    int? saveCount,
  }) {
    return AttendanceRecord(
      id: id ?? this.id,
      sectionId: sectionId ?? this.sectionId,
      studentId: studentId ?? this.studentId,
      date: date ?? this.date,
      status: status ?? this.status,
      locked: locked ?? this.locked,
      markedAt: markedAt ?? this.markedAt,
      saveCount: saveCount ?? this.saveCount,
    );
  }
}
