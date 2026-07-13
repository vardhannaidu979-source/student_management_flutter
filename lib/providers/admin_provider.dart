import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/student.dart';
import '../models/user_model.dart';

class AdminProvider extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  List<Student> _students = [];
  bool _isLoading = false;
  String? _error;

  List<Student> get students => _students;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> fetchAllStudents() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final snapshot = await _db.collection('students').orderBy('name').get();
      _students = snapshot.docs.map((doc) => Student.fromMap(doc.data(), doc.id)).toList();
    } catch (e) {
      _error = 'Failed to fetch students: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addStudent(Student student, String password) async {
    try {
      _isLoading = true;
      notifyListeners();

      // Create Firebase Auth account without logging out current user
      FirebaseApp app = await Firebase.initializeApp(
        name: 'SecondaryApp_${DateTime.now().millisecondsSinceEpoch}',
        options: Firebase.app().options,
      );
      
      final email = '${student.rollNoNormalized}@student.tfi.com';

      UserCredential userCred = await FirebaseAuth.instanceFor(app: app).createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final uid = userCred.user!.uid;
      await app.delete();

      // Create student document
      final newStudent = student.copyWith(
        email: email, 
        authUid: uid, 
        role: 'student',
        plainPassword: password,
        requiresPasswordChange: true,
      );
      await _db.collection('students').doc(uid).set(newStudent.toMap());

      // Create user role document
      final userModel = UserModel(
        uid: uid,
        email: email,
        role: 'student',
        studentId: uid,
      );
      await _db.collection('users').doc(uid).set(userModel.toMap());

      _students.add(newStudent);
      _students.sort((a, b) => a.name.compareTo(b.name));
    } catch (e) {
      throw Exception('Failed to add student: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateStudent(Student student) async {
    try {
      _isLoading = true;
      notifyListeners();
      await _db.collection('students').doc(student.id).update(student.toMap());
      
      final index = _students.indexWhere((s) => s.id == student.id);
      if (index != -1) {
        _students[index] = student;
      }
    } catch (e) {
      throw Exception('Failed to update student: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> deleteStudent(Student student) async {
    try {
      _isLoading = true;
      notifyListeners();
      await _db.collection('students').doc(student.id).delete();
      if (student.authUid != null) {
        await _db.collection('users').doc(student.authUid).delete();
      }
      _students.removeWhere((s) => s.id == student.id);
    } catch (e) {
      throw Exception('Failed to delete student: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> resetStudentPassword(Student student, String newPassword) async {
    // Requires cloud function or secondary app login which is complex.
    // For now, we will simulate or skip this if impossible without Admin SDK.
    // Alternatively, if they are using email/password, admin can't easily reset it without cloud function.
    throw Exception('Password reset requires Firebase Admin SDK. Please implement via Cloud Functions.');
  }

  Future<Map<String, int>> importStudents(List<List<dynamic>> rows) async {
    int successCount = 0;
    int failureCount = 0;
    
    FirebaseApp app = await Firebase.initializeApp(
      name: 'BulkImportApp_${DateTime.now().millisecondsSinceEpoch}',
      options: Firebase.app().options,
    );
    final authForImport = FirebaseAuth.instanceFor(app: app);

    final sectionsSnapshot = await _db.collection('sections').get();
    final Map<String, String> sectionNameToId = {};
    for (var doc in sectionsSnapshot.docs) {
      sectionNameToId[doc.data()['name'].toString().toLowerCase()] = doc.id;
    }

    for (var row in rows) {
      if (row.isEmpty || row.length < 7) continue; // Skip invalid rows
      
      // Roll Number, Name, Department, Year, Section, Phone (ignore password if present)
      final rollNo = row[0].toString().trim();
      final name = row[1].toString().trim();
      final department = row[2].toString().trim();
      final year = row[3].toString().trim();
      final sectionName = row[4].toString().trim();
      final phone = row[5].toString().trim();
      final password = rollNo.toLowerCase();
      
      if (rollNo.isEmpty || name.isEmpty) continue;

      try {
        final email = '${rollNo.toLowerCase()}@student.tfi.com';
        
        String? actualSectionId = sectionNameToId[sectionName.toLowerCase()];
        if (actualSectionId == null) {
          final docRef = await _db.collection('sections').add({
            'name': sectionName,
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
          actualSectionId = docRef.id;
          sectionNameToId[sectionName.toLowerCase()] = actualSectionId;
        }

        // Uniqueness check
        final existing = await _db.collection('students').where('rollNoNormalized', isEqualTo: rollNo.toLowerCase()).get();
        if (existing.docs.isNotEmpty) {
          failureCount++;
          continue;
        }

        UserCredential userCred;
        try {
          userCred = await authForImport.createUserWithEmailAndPassword(
            email: email,
            password: password,
          );
        } on FirebaseAuthException catch (e) {
          if (e.code == 'email-already-in-use') {
            try {
              userCred = await authForImport.signInWithEmailAndPassword(
                email: email,
                password: password,
              );
            } catch (signInError) {
              print('Failed to recover existing student account $email: $signInError');
              failureCount++;
              continue;
            }
          } else {
            rethrow;
          }
        }
        final uid = userCred.user!.uid;

        final now = DateTime.now();
        final student = Student(
          id: uid,
          rollNo: rollNo,
          rollNoNormalized: rollNo.toLowerCase(),
          name: name,
          sectionId: actualSectionId,
          phoneNo: phone,
          department: department,
          year: year,
          createdAt: now,
          updatedAt: now,
          email: email,
          role: 'student',
          authUid: uid,
          plainPassword: password,
          requiresPasswordChange: true,
        );

        await _db.collection('students').doc(uid).set(student.toMap());
        
        final userModel = UserModel(
          uid: uid,
          email: email,
          role: 'student',
          studentId: uid,
        );
        await _db.collection('users').doc(uid).set(userModel.toMap());
        
        successCount++;
      } catch (e) {
        print('Error importing row $rollNo: $e');
        failureCount++;
      }
    }
    
    await app.delete();
    await fetchAllStudents();
    
    return {'success': successCount, 'failure': failureCount};
  }

  Future<void> addStudentsBulk(List<Student> newStudents) async {
    _isLoading = true;
    notifyListeners();

    try {
      FirebaseApp app = await Firebase.initializeApp(
        name: 'BulkImportApp_${DateTime.now().millisecondsSinceEpoch}',
        options: Firebase.app().options,
      );
      final authForImport = FirebaseAuth.instanceFor(app: app);

      for (var student in newStudents) {
        try {
          final email = '${student.rollNoNormalized}@student.tfi.com';
          final password = student.plainPassword.isNotEmpty ? student.plainPassword : student.rollNoNormalized;

          UserCredential userCred;
          try {
            userCred = await authForImport.createUserWithEmailAndPassword(
              email: email,
              password: password,
            );
          } on FirebaseAuthException catch (e) {
            if (e.code == 'email-already-in-use') {
              try {
                userCred = await authForImport.signInWithEmailAndPassword(
                  email: email,
                  password: password,
                );
              } catch (signInError) {
                print('Failed to recover existing student account $email: $signInError');
                continue;
              }
            } else {
              rethrow;
            }
          }
          final uid = userCred.user!.uid;

          final newStudent = student.copyWith(
            id: uid,
            email: email,
            authUid: uid,
            role: 'student',
            requiresPasswordChange: true, // or false depending on preference, but keeping it true for now
          );

          await _db.collection('students').doc(uid).set(newStudent.toMap());

          final userModel = UserModel(
            uid: uid,
            email: email,
            role: 'student',
            studentId: uid,
          );
          await _db.collection('users').doc(uid).set(userModel.toMap());

          _students.add(newStudent);
        } catch (e) {
          print('Error importing student ${student.name}: $e');
        }
      }

      await app.delete();
      _students.sort((a, b) => a.name.compareTo(b.name));
    } catch (e) {
      throw Exception('Failed to bulk add students: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
