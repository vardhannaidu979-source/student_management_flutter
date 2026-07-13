// lib/services/firestore_service.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/section.dart';
import '../models/student.dart';
import '../models/attendance_record.dart';
import '../models/marks_record.dart';
import '../models/test_model.dart';
import '../models/assignment_record.dart';
import '../models/daily_note.dart';
import '../models/academic_year.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _userCollection(String collectionPath) {
    return _db.collection(collectionPath);
  }

  // --- Academic Years ---

  Stream<List<AcademicYear>> getAcademicYears() {
    return _userCollection('academic_years')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => AcademicYear.fromMap(doc.data(), doc.id))
            .toList());
  }

  Future<void> addAcademicYear(String name) async {
    final now = DateTime.now();
    await _userCollection('academic_years').add({
      'name': name,
      'createdAt': Timestamp.fromDate(now),
    });
  }

  Future<void> updateAcademicYear(String yearId, String newName) async {
    await _userCollection('academic_years').doc(yearId).update({
      'name': newName,
    });
  }

  Future<void> deleteAcademicYear(String yearId) async {
    await _userCollection('academic_years').doc(yearId).delete();
  }

  // --- Assignments ---
  
  Stream<List<AssignmentRecord>> getAssignmentsForSection(String sectionId, String assignmentLabel) {
    return _userCollection('assignments')
        .where('sectionId', isEqualTo: sectionId)
        .where('assignmentLabel', isEqualTo: assignmentLabel)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => AssignmentRecord.fromMap(doc.data(), doc.id))
            .toList());
  }

  Future<List<AssignmentRecord>> getAllAssignmentsForSection(String sectionId) async {
    final snapshot = await _userCollection('assignments')
        .where('sectionId', isEqualTo: sectionId)
        .get();
    return snapshot.docs
        .map((doc) => AssignmentRecord.fromMap(doc.data(), doc.id))
        .toList();
  }

  Stream<List<AssignmentRecord>> getAssignmentsHistoryForStudent(String studentId) {
    return _userCollection('assignments')
        .where('studentId', isEqualTo: studentId)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => AssignmentRecord.fromMap(doc.data(), doc.id))
          .toList();
      list.sort((a, b) => a.dueDate.compareTo(b.dueDate));
      return list;
    });
  }

  Future<void> saveAssignmentsBatch(List<AssignmentRecord> records) async {
    final batch = _db.batch();
    for (var record in records) {
      if (record.id.isEmpty) {
        final docRef = _userCollection('assignments').doc();
        batch.set(docRef, record.toMap());
      } else {
        final docRef = _userCollection('assignments').doc(record.id);
        batch.update(docRef, record.toMap());
      }
    }
    await batch.commit();
  }

  // --- Sections ---

  Stream<List<Section>> getSectionsForYear(String yearId) {
    return _userCollection('sections')
        .where('yearId', isEqualTo: yearId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Section.fromMap(doc.data(), doc.id))
            .toList());
  }
  
  Stream<List<Section>> getSections() {
    return _userCollection('sections')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Section.fromMap(doc.data(), doc.id))
            .toList());
  }

  Future<List<Section>> getAllSectionsOnce() async {
    final snapshot = await _userCollection('sections').get();
    return snapshot.docs.map((doc) => Section.fromMap(doc.data(), doc.id)).toList();
  }

  Future<Section?> getSectionById(String sectionId) async {
    final doc = await _userCollection('sections').doc(sectionId).get();
    if (doc.exists) {
      return Section.fromMap(doc.data()!, doc.id);
    }
    return null;
  }

  Future<void> addSection(String yearId, String name) async {
    final now = DateTime.now();
    final data = {
      'yearId': yearId,
      'name': name,
      'createdAt': Timestamp.fromDate(now),
      'updatedAt': Timestamp.fromDate(now),
    };
    await _userCollection('sections').add(data);
  }

  Future<void> updateSection(String sectionId, String newName) async {
    await _userCollection('sections').doc(sectionId).update({
      'name': newName,
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    });
  }

  Future<void> deleteSection(String sectionId) async {
    await _userCollection('sections').doc(sectionId).delete();
  }

  // --- Students ---

  Stream<List<Student>> getStudentsForSection(String sectionId) {
    return _userCollection('students')
        .where('sectionId', isEqualTo: sectionId)
        .orderBy('name')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Student.fromMap(doc.data(), doc.id))
            .toList());
  }
  
  Stream<List<Student>> getAllStudents() {
    return _userCollection('students')
        .orderBy('name')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Student.fromMap(doc.data(), doc.id))
            .toList());
  }

  Future<List<Student>> getAllStudentsOnce() async {
    final snapshot = await _userCollection('students').get();
    return snapshot.docs.map((doc) => Student.fromMap(doc.data(), doc.id)).toList();
  }
  
  Future<List<Student>> getStudentsOnceForSection(String sectionId) async {
    final snapshot = await _userCollection('students')
        .where('sectionId', isEqualTo: sectionId)
        .orderBy('name')
        .get();
    return snapshot.docs.map((doc) => Student.fromMap(doc.data(), doc.id)).toList();
  }

  Future<String?> addStudent(Student student) async {
    // Uniqueness check for Roll No within section
    final query = await _userCollection('students')
        .where('sectionId', isEqualTo: student.sectionId)
        .where('rollNoNormalized', isEqualTo: student.rollNoNormalized)
        .get();

    if (query.docs.isNotEmpty) {
      return 'A student with this Roll Number already exists in this section.';
    }

    await _userCollection('students').add(student.toMap());
    return null;
  }

  Future<String?> updateStudent(Student student) async {
    // Uniqueness check excluding self
    final query = await _userCollection('students')
        .where('sectionId', isEqualTo: student.sectionId)
        .where('rollNoNormalized', isEqualTo: student.rollNoNormalized)
        .get();

    final docs = query.docs.where((d) => d.id != student.id).toList();
    if (docs.isNotEmpty) {
      return 'Another student with this Roll Number already exists in this section.';
    }

    await _userCollection('students').doc(student.id).update(student.toMap());
    return null;
  }

  // --- Attendance ---

  Stream<List<AttendanceRecord>> getAttendanceForSectionAndDate(String sectionId, DateTime date) {
    final normalizedDate = DateTime(date.year, date.month, date.day);
    return _userCollection('attendance')
        .where('sectionId', isEqualTo: sectionId)
        .where('date', isEqualTo: Timestamp.fromDate(normalizedDate))
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => AttendanceRecord.fromMap(doc.data(), doc.id))
            .toList());
  }

  Future<List<AttendanceRecord>> getAllAttendanceForSection(String sectionId) async {
    final snapshot = await _userCollection('attendance')
        .where('sectionId', isEqualTo: sectionId)
        .get();
    return snapshot.docs
        .map((doc) => AttendanceRecord.fromMap(doc.data(), doc.id))
        .toList();
  }

  Stream<List<AttendanceRecord>> getAttendanceHistoryForStudent(String studentId) {
    return _userCollection('attendance')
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
        final docRef = _userCollection('attendance').doc();
        batch.set(docRef, record.toMap());
      } else {
        final docRef = _userCollection('attendance').doc(record.id);
        batch.update(docRef, record.toMap());
      }
    }
    await batch.commit();
  }

  // --- Marks ---

  Stream<List<MarksRecord>> getMarksForSectionAndAssessment(String sectionId, String assessmentLabel) {
    return _userCollection('marks')
        .where('sectionId', isEqualTo: sectionId)
        .where('assessmentLabel', isEqualTo: assessmentLabel)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => MarksRecord.fromMap(doc.data(), doc.id))
            .toList());
  }

  Future<List<MarksRecord>> getAllMarksForSection(String sectionId) async {
    final snapshot = await _userCollection('marks')
        .where('sectionId', isEqualTo: sectionId)
        .get();
    return snapshot.docs
        .map((doc) => MarksRecord.fromMap(doc.data(), doc.id))
        .toList();
  }

  Future<List<MarksRecord>> getAllMarks() async {
    final snapshot = await _userCollection('marks').get();
    return snapshot.docs
        .map((doc) => MarksRecord.fromMap(doc.data(), doc.id))
        .toList();
  }

  Stream<List<MarksRecord>> getAllMarksStream() {
    return _userCollection('marks').snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => MarksRecord.fromMap(doc.data(), doc.id)).toList());
  }

  Stream<List<Student>> getAllStudentsStream() {
    return _userCollection('students').snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => Student.fromMap(doc.data(), doc.id)).toList());
  }

  Stream<List<Section>> getAllSectionsStream() {
    return _userCollection('sections').snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => Section.fromMap(doc.data(), doc.id)).toList());
  }



  Stream<List<MarksRecord>> getMarksHistoryForStudent(String studentId) {
    return _userCollection('marks')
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
        final docRef = _userCollection('marks').doc();
        batch.set(docRef, record.toMap());
      } else {
        final docRef = _userCollection('marks').doc(record.id);
        batch.update(docRef, record.toMap());
      }
    }
    await batch.commit();
  }

  // --- Tests ---
  Stream<List<TestModel>> getTestsForSection(String sectionId) {
    return _userCollection('tests')
        .where('sectionId', isEqualTo: sectionId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => TestModel.fromMap(doc.data(), doc.id))
            .toList());
  }

  Future<void> addTest(TestModel test) async {
    await _userCollection('tests').add(test.toMap());
  }

  Future<void> updateTest(TestModel test) async {
    await _userCollection('tests').doc(test.id).update(test.toMap());
  }

  Future<void> deleteTest(String testId) async {
    final testDoc = await _userCollection('tests').doc(testId).get();
    if (!testDoc.exists) return;
    
    final sectionId = testDoc.data()?['sectionId'] as String?;
    final testLabel = testDoc.data()?['label'] as String?;
    
    final docsToDelete = <DocumentReference>[testDoc.reference];
    
    if (sectionId != null && testLabel != null) {
      final marksSnap = await _userCollection('marks')
          .where('sectionId', isEqualTo: sectionId)
          .get();
          
      for (var doc in marksSnap.docs) {
        if (doc.data()['assessmentLabel'] == testLabel) {
          docsToDelete.add(doc.reference);
        }
      }
    }
    
    for (var i = 0; i < docsToDelete.length; i += 500) {
      final batch = _db.batch();
      final end = (i + 500 < docsToDelete.length) ? i + 500 : docsToDelete.length;
      for (var j = i; j < end; j++) {
        batch.delete(docsToDelete[j]);
      }
      await batch.commit();
    }
  }

  // --- Activities ---
  Future<List<Map<String, dynamic>>> getRecentActivities() async {
    List<Map<String, dynamic>> activities = [];

    try {
      final sectionsSnap = await _userCollection('sections').orderBy('updatedAt', descending: true).limit(5).get();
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

      final studentsSnap = await _userCollection('students').orderBy('updatedAt', descending: true).limit(5).get();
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

      final marksSnap = await _userCollection('marks').orderBy('updatedAt', descending: true).limit(5).get();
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

      final attSnap = await _userCollection('attendance').orderBy('markedAt', descending: true).limit(5).get();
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

  // --- Daily Notes (Insights) ---
  Stream<DailyNote?> getDailyNoteForDate(DateTime date) {
    final normalizedDate = DateTime(date.year, date.month, date.day);
    return _userCollection('daily_notes')
        .where('date', isEqualTo: Timestamp.fromDate(normalizedDate))
        .limit(1)
        .snapshots()
        .map((snapshot) {
      if (snapshot.docs.isNotEmpty) {
        return DailyNote.fromMap(snapshot.docs.first.data(), snapshot.docs.first.id);
      }
      return null;
    });
  }

  Future<void> saveDailyNote(DailyNote note) async {
    if (note.id.isEmpty) {
      await _userCollection('daily_notes').add(note.toMap());
    } else {
      await _userCollection('daily_notes').doc(note.id).update(note.toMap());
    }
  }

  // Aggregate Insights for a specific Date
  Future<Map<String, dynamic>> getInsightsForDate(DateTime date) async {
    final normalizedDate = DateTime(date.year, date.month, date.day);
    final timestamp = Timestamp.fromDate(normalizedDate);
    final endTimestamp = Timestamp.fromDate(normalizedDate.add(const Duration(days: 1)));

    // Attendance
    final attendanceSnap = await _userCollection('attendance')
        .where('date', isEqualTo: timestamp)
        .get();
    final attendance = attendanceSnap.docs.map((d) => AttendanceRecord.fromMap(d.data(), d.id)).toList();

    // Tests (assuming createdAt is close to date or we check date)
    final testsSnap = await _userCollection('tests')
        .where('createdAt', isGreaterThanOrEqualTo: timestamp)
        .where('createdAt', isLessThan: endTimestamp)
        .get();
    final tests = testsSnap.docs.map((d) => TestModel.fromMap(d.data(), d.id)).toList();

    // Assignments
    final assignmentsSnap = await _userCollection('assignments')
        .where('dueDate', isGreaterThanOrEqualTo: timestamp)
        .where('dueDate', isLessThan: endTimestamp)
        .get();
    final assignments = assignmentsSnap.docs.map((d) => AssignmentRecord.fromMap(d.data(), d.id)).toList();

    // Sections
    final sectionsSnap = await _userCollection('sections').get();
    final sections = sectionsSnap.docs.map((d) => Section.fromMap(d.data(), d.id)).toList();

    // Students
    final studentsSnap = await _userCollection('students').get();
    final students = studentsSnap.docs.map((d) => Student.fromMap(d.data(), d.id)).toList();

    return {
      'attendance': attendance,
      'tests': tests,
      'assignments': assignments,
      'sections': sections,
      'students': students,
    };
  }

  Future<void> deleteAttendanceForSectionAndDate(String sectionId, DateTime date) async {
    final normalizedDate = DateTime(date.year, date.month, date.day);
    final snapshot = await _userCollection('attendance')
        .where('date', isEqualTo: Timestamp.fromDate(normalizedDate))
        .get();
    
    final docsToDelete = <DocumentReference>[];
    for (var doc in snapshot.docs) {
      if (doc.data()['sectionId'] == sectionId) {
        docsToDelete.add(doc.reference);
      }
    }
    
    for (var i = 0; i < docsToDelete.length; i += 500) {
      final batch = _db.batch();
      final end = (i + 500 < docsToDelete.length) ? i + 500 : docsToDelete.length;
      for (var j = i; j < end; j++) {
        batch.delete(docsToDelete[j]);
      }
      await batch.commit();
    }
  }

  Future<void> deleteTestsBySectionAndDate(String sectionId, DateTime date) async {
    final normalizedDate = DateTime(date.year, date.month, date.day);
    final endTimestamp = Timestamp.fromDate(normalizedDate.add(const Duration(days: 1)));
    
    final snapshot = await _userCollection('tests')
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(normalizedDate))
        .where('createdAt', isLessThan: endTimestamp)
        .get();
        
    final docsToDelete = <DocumentReference>[];
    for (var doc in snapshot.docs) {
      if (doc.data()['sectionId'] == sectionId) {
        docsToDelete.add(doc.reference);
        
        final testLabel = doc.data()['label'] as String?;
        if (testLabel != null) {
          final marksSnap = await _userCollection('marks')
              .where('sectionId', isEqualTo: sectionId)
              .get();
          for (var mDoc in marksSnap.docs) {
            if (mDoc.data()['assessmentLabel'] == testLabel) {
              docsToDelete.add(mDoc.reference);
            }
          }
        }
      }
    }
    
    for (var i = 0; i < docsToDelete.length; i += 500) {
      final batch = _db.batch();
      final end = (i + 500 < docsToDelete.length) ? i + 500 : docsToDelete.length;
      for (var j = i; j < end; j++) {
        batch.delete(docsToDelete[j]);
      }
      await batch.commit();
    }
  }

  Future<void> deleteAssignmentsBySectionAndDate(String sectionId, DateTime date) async {
    final normalizedDate = DateTime(date.year, date.month, date.day);
    final endTimestamp = Timestamp.fromDate(normalizedDate.add(const Duration(days: 1)));
    
    final snapshot = await _userCollection('assignments')
        .where('dueDate', isGreaterThanOrEqualTo: Timestamp.fromDate(normalizedDate))
        .where('dueDate', isLessThan: endTimestamp)
        .get();
        
    final docsToDelete = <DocumentReference>[];
    for (var doc in snapshot.docs) {
      if (doc.data()['sectionId'] == sectionId) {
        docsToDelete.add(doc.reference);
      }
    }
    
    for (var i = 0; i < docsToDelete.length; i += 500) {
      final batch = _db.batch();
      final end = (i + 500 < docsToDelete.length) ? i + 500 : docsToDelete.length;
      for (var j = i; j < end; j++) {
        batch.delete(docsToDelete[j]);
      }
      await batch.commit();
    }
  }

  // --- Staff Approval Requests (Admin only) ---

  /// Live stream of all users with role == 'pending'.
  Stream<List<Map<String, dynamic>>> getPendingStaffRequests() {
    return _db
        .collection('users')
        .where('role', isEqualTo: 'pending')
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => {'id': doc.id, ...doc.data()})
            .toList());
  }

  /// Admin approves a pending staff member → sets role = 'staff', status = 'approved'.
  Future<void> approveStaff(String uid) async {
    await _db.collection('users').doc(uid).update({
      'role': 'staff',
      'status': 'approved',
      'approvedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Admin rejects a pending staff member → sets role = 'rejected', status = 'rejected'.
  Future<void> rejectStaff(String uid) async {
    await _db.collection('users').doc(uid).update({
      'role': 'rejected',
      'status': 'rejected',
      'rejectedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Permanently delete a rejected/pending staff request document.
  Future<void> deleteStaffRequest(String uid) async {
    await _db.collection('users').doc(uid).delete();
  }
}

