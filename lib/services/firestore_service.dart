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

  Future<List<Section>> getAllSectionsOnce() async {
    final snapshot = await _db.collection('sections').get();
    return snapshot.docs.map((doc) => Section.fromMap(doc.data(), doc.id)).toList();
  }

  Future<Section?> getSectionById(String sectionId) async {
    final doc = await _db.collection('sections').doc(sectionId).get();
    if (doc.exists) {
      return Section.fromMap(doc.data()!, doc.id);
    }
    return null;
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
  
  Stream<List<Student>> getAllStudents() {
    return _db
        .collection('students')
        .orderBy('name')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Student.fromMap(doc.data(), doc.id))
            .toList());
  }

  Future<List<Student>> getAllStudentsOnce() async {
    final snapshot = await _db.collection('students').get();
    return snapshot.docs.map((doc) => Student.fromMap(doc.data(), doc.id)).toList();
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

  Future<List<AttendanceRecord>> getAllAttendanceForSection(String sectionId) async {
    final snapshot = await _db
        .collection('attendance')
        .where('sectionId', isEqualTo: sectionId)
        .get();
    return snapshot.docs
        .map((doc) => AttendanceRecord.fromMap(doc.data(), doc.id))
        .toList();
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

  Future<List<MarksRecord>> getAllMarksForSection(String sectionId) async {
    final snapshot = await _db
        .collection('marks')
        .where('sectionId', isEqualTo: sectionId)
        .get();
    return snapshot.docs
        .map((doc) => MarksRecord.fromMap(doc.data(), doc.id))
        .toList();
  }

  Future<List<MarksRecord>> getAllMarks() async {
    final snapshot = await _db.collection('marks').get();
    return snapshot.docs
        .map((doc) => MarksRecord.fromMap(doc.data(), doc.id))
        .toList();
  }

  Stream<List<MarksRecord>> getAllMarksStream() {
    return _db.collection('marks').snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => MarksRecord.fromMap(doc.data(), doc.id)).toList());
  }

  Stream<List<Student>> getAllStudentsStream() {
    return _db.collection('students').snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => Student.fromMap(doc.data(), doc.id)).toList());
  }

  Stream<List<Section>> getAllSectionsStream() {
    return _db.collection('sections').snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => Section.fromMap(doc.data(), doc.id)).toList());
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
  Stream<List<TestModel>> getTestsForSection(String sectionId) {
    return _db
        .collection('tests')
        .where('sectionId', isEqualTo: sectionId)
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

  // --- Activities ---
  Future<List<Map<String, dynamic>>> getRecentActivities() async {
    List<Map<String, dynamic>> activities = [];

    try {
      final sectionsSnap = await _db.collection('sections').orderBy('updatedAt', descending: true).limit(5).get();
      for (var doc in sectionsSnap.docs) {
        final data = doc.data();
        final dt = (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now();
        activities.add({
          'type': 'class',
          'title': 'Class Updated',
          'description': 'Class "${data['name']}" was created or updated.',
          'timestamp': dt,
          'section': Section.fromMap(data, doc.id),
        });
      }

      final studentsSnap = await _db.collection('students').orderBy('updatedAt', descending: true).limit(5).get();
      for (var doc in studentsSnap.docs) {
        final data = doc.data();
        final dt = (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now();
        activities.add({
          'type': 'student',
          'title': 'Student Updated',
          'description': 'Student "${data['name']}" (${data['rollNo']}) was created or updated.',
          'timestamp': dt,
          'student': Student.fromMap(data, doc.id),
        });
      }

      final marksSnap = await _db.collection('marks').orderBy('updatedAt', descending: true).limit(5).get();
      for (var doc in marksSnap.docs) {
        final data = doc.data();
        final dt = (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now();
        activities.add({
          'type': 'marks',
          'title': 'Marks Updated',
          'description': 'Marks for "${data['assessmentLabel']}" were entered or updated.',
          'timestamp': dt,
          'sectionId': data['sectionId'],
        });
      }

      final attSnap = await _db.collection('attendance').orderBy('markedAt', descending: true).limit(5).get();
      for (var doc in attSnap.docs) {
        final data = doc.data();
        final dt = (data['markedAt'] as Timestamp?)?.toDate() ?? DateTime.now();
        final status = data['status'] == 'absent' ? 'Absent' : 'Present';
        activities.add({
          'type': 'attendance_$status',
          'title': 'Attendance Marked',
          'description': 'A student was marked $status.',
          'timestamp': dt,
          'sectionId': data['sectionId'],
        });
      }

      activities.sort((a, b) => (b['timestamp'] as DateTime).compareTo(a['timestamp'] as DateTime));
      
      return activities.take(10).toList();
    } catch (e) {
      print('Error fetching activities: $e');
      return [];
    }
  }
}
