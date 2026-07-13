// lib/models/daily_note.dart

import 'package:cloud_firestore/cloud_firestore.dart';

class DailyNote {
  final String id;
  final DateTime date;
  final String note;
  final DateTime updatedAt;

  DailyNote({
    required this.id,
    required this.date,
    required this.note,
    required this.updatedAt,
  });

  factory DailyNote.fromMap(Map<String, dynamic> map, String documentId) {
    return DailyNote(
      id: documentId,
      date: (map['date'] as Timestamp).toDate(),
      note: map['note'] ?? '',
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'date': Timestamp.fromDate(date),
      'note': note,
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}
