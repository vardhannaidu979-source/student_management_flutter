// lib/models/test_model.dart

import 'package:cloud_firestore/cloud_firestore.dart';

class TestModel {
  final String id;
  final String label;
  final double maxMarks;
  final DateTime createdAt;

  TestModel({
    required this.id,
    required this.label,
    required this.maxMarks,
    required this.createdAt,
  });

  factory TestModel.fromMap(Map<String, dynamic> map, String documentId) {
    return TestModel(
      id: documentId,
      label: map['label'] ?? '',
      maxMarks: (map['maxMarks'] ?? 0).toDouble(),
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'label': label,
      'maxMarks': maxMarks,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
