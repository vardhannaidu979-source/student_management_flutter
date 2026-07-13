import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import '../utils/validators.dart';

class AuthProvider extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  User? _user;
  UserModel? _userModel;
  bool _isLoading = false;
  bool _isInitializing = true;

  User? get user => _user;
  UserModel? get userModel => _userModel;
  bool get isLoading => _isLoading;
  bool get isInitializing => _isInitializing;
  bool get isStudent => _userModel?.role == 'student';
  bool get isAdmin => _userModel?.role == 'admin';
  bool get isStaff => _userModel?.role == 'staff';
  bool get isPending => _userModel?.role == 'pending';
  bool get isAdminOrStaff => _userModel?.role == 'admin' || _userModel?.role == 'staff';

  AuthProvider() {
    _auth.authStateChanges().listen((User? user) async {
      _user = user;
      try {
        if (user != null) {
          await _fetchUserProfile(user.uid);
        } else {
          _userModel = null;
        }
      } catch (e) {
        print('AUTH: Error in authStateChanges handler: $e');
      } finally {
        _isInitializing = false;
        _isLoading = false;
        notifyListeners();
      }
    });
  }

  Future<void> _fetchUserProfile(String uid) async {
    DocumentSnapshot<Map<String, dynamic>>? doc;

    // Try fetching from server with a 10-second timeout.
    // Falls back to cache if server is unreachable or slow.
    try {
      doc = await _db
          .collection('users')
          .doc(uid)
          .get(const GetOptions(source: Source.server))
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw Exception('Firestore server fetch timed out'),
          );
    } catch (e) {
      print('AUTH: Server fetch failed ($e). Trying cache...');
      try {
        doc = await _db
            .collection('users')
            .doc(uid)
            .get(const GetOptions(source: Source.cache));
        print('AUTH: Loaded user profile from cache.');
      } catch (cacheError) {
        print('AUTH: Cache fetch also failed: $cacheError');
        doc = null;
      }
    }

    if (doc != null && doc.exists) {
      final rawRole = doc.data()!['role'];
      final debugString = 'DOC EXISTS. raw role: $rawRole';
      _userModel = UserModel.fromMap(doc.data()!, doc.id, debug: debugString);
    } else {
      // Document doesn't exist — check if this is a student email or staff email.
      final email = _user?.email ?? '';
      final isStudentEmail = email.endsWith('@student.tfi.com');

      if (isStudentEmail) {
        _userModel = UserModel(
          uid: uid,
          email: email,
          role: 'student',
          status: 'approved',
          debugInfo: 'Student doc not found in users collection.',
        );
      } else {
        // No Firestore doc found yet (e.g. mid-signup race, or doc was
        // deleted). Do NOT sign out here — the signUp flow writes the pending
        // doc and sets _userModel directly. Signing out here causes a second
        // authStateChanges(null) that wipes state mid-flight.
        print('AUTH: No users doc found for uid=$uid. Leaving _userModel null.');
        _userModel = null;
      }
    }
  }

  Future<String?> staffSignIn({required String email, required String password}) async {
    try {
      _isLoading = true;
      notifyListeners();
      final userCred = await _auth.signInWithEmailAndPassword(email: email, password: password);
      final uid = userCred.user!.uid;
      _user = userCred.user;

      // Fetch the user profile BEFORE notifying listeners so that the role
      // (admin vs staff) is already set when AuthWrapper rebuilds.
      // This prevents the race condition where authStateChanges fires with a
      // stale/null _userModel and routes an admin to the staff screen.
      await _fetchUserProfile(uid);

      try {
        print('DEBUG: staffSignIn: Updating plainPassword for uid: $uid. Using merge: true to avoid overwriting other fields like role.');
        await _db.collection('users').doc(uid).set({'plainPassword': password}, SetOptions(merge: true));
      } catch (e) {
        print('Error updating plainPassword on login: $e');
      }

      return null;
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      notifyListeners();
      return _getHumanReadableError(e);
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return 'An unexpected error occurred. Please try again.';
    }
  }

  Future<String?> studentSignIn({required String rollNo, required String password}) async {
    try {
      _isLoading = true;
      notifyListeners();
      final normalizedRollNo = Validators.normalizeRollNumber(rollNo);
      final exactEmail = '$normalizedRollNo@student.tfi.com';
      
      try {
        // Try the exact password provided first (for manually added students)
        await _auth.signInWithEmailAndPassword(email: exactEmail, password: password);
      } on FirebaseAuthException catch (e) {
        // If it fails with invalid credentials and the password matches the roll no (case-insensitive)
        if ((e.code == 'wrong-password' || e.code == 'invalid-credential') && 
            password.toLowerCase() == rollNo.toLowerCase()) {
          // Fallback to lowercase password (for bulk imported students)
          await _auth.signInWithEmailAndPassword(email: exactEmail, password: password.toLowerCase());
        } else {
          rethrow;
        }
      }

      // Let authStateChanges handle the profile fetch and state update
      return null;
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      notifyListeners();
      return _getHumanReadableError(e);
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return 'An unexpected error occurred. Please try again.';
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  /// Called when an external listener (e.g. PendingApprovalScreen) detects
  /// that the user's role has changed in Firestore and needs a UI refresh.
  Future<void> refreshUserProfile() async {
    final uid = _user?.uid;
    if (uid == null) return;
    await _fetchUserProfile(uid);
    notifyListeners();
  }

  Future<String?> signUp({required String email, required String password}) async {
    try {
      _isLoading = true;
      notifyListeners();

      UserCredential credential;
      try {
        credential = await _auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
      } on FirebaseAuthException catch (e) {
        if (e.code == 'email-already-in-use') {
          try {
            credential = await _auth.signInWithEmailAndPassword(
              email: email,
              password: password,
            );
          } catch (_) {
            _isLoading = false;
            notifyListeners();
            return 'An account with this email already exists. Please log in instead.';
          }
        } else {
          rethrow;
        }
      }

      final uid = credential.user!.uid;
      // Set _user immediately so authStateChanges doesn't race ahead
      // with a null _userModel and trigger the wrong route.
      _user = credential.user;

      // Fetch the existing doc (if any) from server.
      final doc = await _db
          .collection('users')
          .doc(uid)
          .get(const GetOptions(source: Source.server));

      if (!doc.exists) {
        print('DEBUG: signUp: Creating pending staff request for uid $uid.');
        final pendingModel = UserModel(
          uid: uid,
          email: email,
          role: 'pending',
          status: 'pending',
          plainPassword: password,
        );
        // Write to Firestore first — this ensures _fetchUserProfile (triggered
        // by authStateChanges) will find the pending doc even if it runs now.
        await _db.collection('users').doc(uid).set(pendingModel.toMap());
        // Set _userModel directly so the UI transitions to PendingApprovalScreen
        // without waiting for another authStateChanges round-trip.
        _userModel = pendingModel;
      } else {
        // Doc already exists (e.g. re-signing-up after approval). Load it.
        print('DEBUG: signUp: Document ALREADY exists for uid $uid. Loading existing profile.');
        _userModel = UserModel.fromMap(doc.data()!, uid);
      }

      _isLoading = false;
      _isInitializing = false;
      notifyListeners(); // Route based on _userModel.role (pending → PendingApprovalScreen)
      return null;
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      notifyListeners();
      return _getHumanReadableError(e);
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return 'An unexpected error occurred. Please try again.';
    }
  }

  Future<String?> studentSignUp({required String rollNo, required String password}) async {
    try {
      _isLoading = true;
      notifyListeners();
      
      final normalizedRollNo = Validators.normalizeRollNumber(rollNo);
      
      // Check if student exists in the college database (students collection)
      final query = await _db.collection('students').where('rollNoNormalized', isEqualTo: normalizedRollNo).get();
      
      if (query.docs.isEmpty) {
        _isLoading = false;
        notifyListeners();
        return 'Your registration number is not found. Please contact the administrator.';
      }
      
      final exactEmail = '$normalizedRollNo@student.tfi.com';
      
      UserCredential credential;
      try {
        credential = await _auth.createUserWithEmailAndPassword(
          email: exactEmail,
          password: password,
        );
      } on FirebaseAuthException catch (e) {
        if (e.code == 'email-already-in-use') {
          try {
            credential = await _auth.signInWithEmailAndPassword(
              email: exactEmail,
              password: password,
            );
          } catch (_) {
            _isLoading = false;
            notifyListeners();
            return 'This roll number is already registered. Please log in instead, or check your password.';
          }
        } else {
          rethrow;
        }
      }
      
      // Set the user role to 'student' in the users collection
      final uid = credential.user!.uid;
      final doc = await _db.collection('users').doc(uid).get();
      if (!doc.exists) {
        final studentModel = UserModel(uid: uid, email: exactEmail, role: 'student');
        await _db.collection('users').doc(uid).set(studentModel.toMap());
      }
      
      return null;
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      notifyListeners();
      return _getHumanReadableError(e);
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return 'An unexpected error occurred. Please try again.';
    }
  }

  Future<String?> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      return null;
    } on FirebaseAuthException catch (e) {
      return _getHumanReadableError(e);
    } catch (e) {
      return 'An unexpected error occurred. Please try again.';
    }
  }

  Future<String?> changePassword({required String currentPassword, required String newPassword}) async {
    try {
      _isLoading = true;
      notifyListeners();

      if (_user == null) {
        throw Exception('User is not logged in');
      }

      // Re-authenticate user before updating password
      AuthCredential credential = EmailAuthProvider.credential(
        email: _user!.email!,
        password: currentPassword,
      );

      await _user!.reauthenticateWithCredential(credential);

      // Update in Firebase Auth
      await _user!.updatePassword(newPassword);

      // Update plainPassword in Firestore
      await _db.collection('users').doc(_user!.uid).set(
        {'plainPassword': newPassword},
        SetOptions(merge: true),
      );

      _isLoading = false;
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      notifyListeners();
      return _getHumanReadableError(e);
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return 'An unexpected error occurred. Please try again.';
    }
  }

  String _getHumanReadableError(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'No user found for that credentials.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect credentials provided.';
      case 'email-already-in-use':
        return 'The account already exists for that email.';
      case 'invalid-email':
        return 'The email address is not valid.';
      case 'weak-password':
        return 'The password provided is too weak.';
      case 'user-disabled':
        return 'This user account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'network-request-failed':
        return 'Network error. Please check your internet connection.';
      default:
        return e.message ?? 'An unknown error occurred.';
    }
  }
}
