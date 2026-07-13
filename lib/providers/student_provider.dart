import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/student.dart';
import '../models/attendance_record.dart';
import '../models/marks_record.dart';
import '../models/assignment_record.dart';
import '../services/firestore_service.dart';

class StudentProvider extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirestoreService _firestoreService = FirestoreService();
  
  Student? _studentProfile;
  String? _sectionName;
  List<AttendanceRecord> _attendanceHistory = [];
  List<MarksRecord> _marksHistory = [];
  List<AssignmentRecord> _assignments = [];
  
  bool _isLoading = false;
  String? _error;

  Student? get studentProfile => _studentProfile;
  String? get sectionName => _sectionName;
  List<AttendanceRecord> get attendanceHistory => _attendanceHistory;
  List<MarksRecord> get marksHistory => _marksHistory;
  List<AssignmentRecord> get assignments => _assignments;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> fetchStudentData(String studentId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final doc = await _db.collection('students').doc(studentId).get();
      if (doc.exists) {
        _studentProfile = Student.fromMap(doc.data()!, doc.id);
        
        // Fetch section name
        if (_studentProfile!.sectionId.isNotEmpty) {
          final section = await _firestoreService.getSectionById(_studentProfile!.sectionId);
          _sectionName = section?.name;
        }
        
        // Setup listeners or fetch once
        _listenToStudentData(studentId);
      } else {
        _error = 'Student profile not found.';
      }
    } catch (e) {
      _error = 'Failed to load student data: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _listenToStudentData(String studentId) {
    _firestoreService.getAttendanceHistoryForStudent(studentId).listen((data) {
      _attendanceHistory = data;
      notifyListeners();
    });

    _firestoreService.getMarksHistoryForStudent(studentId).listen((data) {
      _marksHistory = data;
      notifyListeners();
    });

    _firestoreService.getAssignmentsHistoryForStudent(studentId).listen((data) {
      _assignments = data;
      notifyListeners();
    });
  }
}
