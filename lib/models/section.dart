// lib/models/section.dart

import 'package:cloud_firestore/cloud_firestore.dart';

class Section {
  final String id;
  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;

  Section({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Section.fromMap(Map<String, dynamic> map, String documentId) {
    return Section(
      id: documentId,
      name: map['name'] ?? '',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  Section copyWith({
    String? id,
    String? name,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Section(
      id: id ?? this.id,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
