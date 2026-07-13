// lib/models/section.dart

import 'package:cloud_firestore/cloud_firestore.dart';

class Section {
  final String id;
  final String yearId;
  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;

  Section({
    required this.id,
    this.yearId = '', // Default to empty for backward compatibility
    required this.name,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Section.fromMap(Map<String, dynamic> map, String documentId) {
    return Section(
      id: documentId,
      yearId: map['yearId'] ?? '',
      name: map['name'] ?? '',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'yearId': yearId,
      'name': name,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  Section copyWith({
    String? id,
    String? yearId,
    String? name,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Section(
      id: id ?? this.id,
      yearId: yearId ?? this.yearId,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
