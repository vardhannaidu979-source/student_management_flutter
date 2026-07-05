// lib/services/firestore_service.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/section.dart';
import '../models/student.dart';
import '../models/attendance_record.dart';
import '../models/marks_record.dart';
import '../models/test_model.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // --- Sections ---

  Stream<List<Section>> getSections() {
    return _db
        .collection('sections')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Section.fromMap(doc.data(), doc.id))
            .toList());
  }

  Future<void> addSection(String name) async {
    final now = DateTime.now();
    final data = {
      'name': name,
      'createdAt': Timestamp.fromDate(now),
      'updatedAt': Timestamp.fromDate(now),
    };
    await _db.collection('sections').add(data);
  }

  Future<void> updateSection(String sectionId, String newName) async {
    await _db.collection('sections').doc(sectionId).update({
      'name': newName,
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    });
  }

  // --- Students ---

  Stream<List<Student>> getStudentsForSection(String sectionId) {
    return _db
        .collection('students')
        .where('sectionId', isEqualTo: sectionId)
        .orderBy('name')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Student.fromMap(doc.data(), doc.id))
            .toList());
  }
  
  Future<List<Student>> getStudentsOnceForSection(String sectionId) async {
    final snapshot = await _db
        .collection('students')
        .where('sectionId', isEqualTo: sectionId)
        .orderBy('name')
        .get();
    return snapshot.docs.map((doc) => Student.fromMap(doc.data(), doc.id)).toList();
  }

  Future<String?> addStudent(Student student) async {
    // Uniqueness check for Roll No within section
    final query = await _db
        .collection('students')
        .where('sectionId', isEqualTo: student.sectionId)
        .where('rollNoNormalized', isEqualTo: student.rollNoNormalized)
        .get();

    if (query.docs.isNotEmpty) {
      return 'A student with this Roll Number already exists in this section.';
    }

    await _db.collection('students').add(student.toMap());
    return null;
  }

  Future<String?> updateStudent(Student student) async {
    // Uniqueness check excluding self
    final query = await _db
        .collection('students')
        .where('sectionId', isEqualTo: student.sectionId)
        .where('rollNoNormalized', isEqualTo: student.rollNoNormalized)
        .get();

    final docs = query.docs.where((d) => d.id != student.id).toList();
    if (docs.isNotEmpty) {
      return 'Another student with this Roll Number already exists in this section.';
    }

    await _db.collection('students').doc(student.id).update(student.toMap());
    return null;
  }

  // --- Attendance ---

  Stream<List<AttendanceRecord>> getAttendanceForSectionAndDate(String sectionId, DateTime date) {
    final normalizedDate = DateTime(date.year, date.month, date.day);
    return _db
        .collection('attendance')
        .where('sectionId', isEqualTo: sectionId)
        .where('date', isEqualTo: Timestamp.fromDate(normalizedDate))
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => AttendanceRecord.fromMap(doc.data(), doc.id))
            .toList());
  }

  Stream<List<AttendanceRecord>> getAttendanceHistoryForStudent(String studentId) {
    return _db
        .collection('attendance')
        .where('studentId', isEqualTo: studentId)
        .orderBy('date', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => AttendanceRecord.fromMap(doc.data(), doc.id))
            .toList());
  }

  Future<void> saveAttendanceBatch(List<AttendanceRecord> records) async {
    final batch = _db.batch();
    for (var record in records) {
      if (record.id.isEmpty) {
        final docRef = _db.collection('attendance').doc();
        batch.set(docRef, record.toMap());
      } else {
        final docRef = _db.collection('attendance').doc(record.id);
        batch.update(docRef, record.toMap());
      }
    }
    await batch.commit();
  }

  // --- Marks ---

  Stream<List<MarksRecord>> getMarksForSectionAndAssessment(String sectionId, String assessmentLabel) {
    return _db
        .collection('marks')
        .where('sectionId', isEqualTo: sectionId)
        .where('assessmentLabel', isEqualTo: assessmentLabel)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => MarksRecord.fromMap(doc.data(), doc.id))
            .toList());
  }

  Stream<List<MarksRecord>> getMarksHistoryForStudent(String studentId) {
    return _db
        .collection('marks')
        .where('studentId', isEqualTo: studentId)
        .orderBy('assessmentDate', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => MarksRecord.fromMap(doc.data(), doc.id))
            .toList());
  }

  Future<void> saveMarksBatch(List<MarksRecord> records) async {
    final batch = _db.batch();
    for (var record in records) {
      if (record.id.isEmpty) {
        final docRef = _db.collection('marks').doc();
        batch.set(docRef, record.toMap());
      } else {
        final docRef = _db.collection('marks').doc(record.id);
        batch.update(docRef, record.toMap());
      }
    }
    await batch.commit();
  }

  // --- Tests ---
  Stream<List<TestModel>> getTests() {
    return _db
        .collection('tests')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => TestModel.fromMap(doc.data(), doc.id))
            .toList());
  }

  Future<void> addTest(TestModel test) async {
    await _db.collection('tests').add(test.toMap());
  }

  Future<void> updateTest(TestModel test) async {
    await _db.collection('tests').doc(test.id).update(test.toMap());
  }

  Future<void> deleteTest(String testId) async {
    await _db.collection('tests').doc(testId).delete();
  }
}
