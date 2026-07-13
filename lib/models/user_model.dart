class UserModel {
  final String uid;
  final String email;
  final String role;
  // 'pending' = awaiting admin approval, 'approved' = active
  final String status;
  final String? studentId;
  final String plainPassword;
  final String debugInfo;

  UserModel({
    required this.uid,
    required this.email,
    required this.role,
    this.status = 'approved',
    this.studentId,
    this.plainPassword = '',
    this.debugInfo = '',
  });

  bool get isPending => status == 'pending';

  factory UserModel.fromMap(Map<String, dynamic> map, String documentId, {String debug = ''}) {
    return UserModel(
      uid: documentId,
      email: map['email'] ?? '',
      role: map['role'] ?? 'staff',
      status: map['status'] ?? 'approved',
      studentId: map['studentId'],
      plainPassword: map['plainPassword'] ?? '',
      debugInfo: debug,
    );
  }

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'email': email,
      'role': role,
      'status': status,
      'studentId': studentId,
    };
    if (plainPassword.isNotEmpty) {
      map['plainPassword'] = plainPassword;
    }
    return map;
  }
}
