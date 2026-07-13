// lib/utils/validators.dart

class Validators {
  static const List<String> _blockedNames = [
    'test', 'sample', 'demo', 'abc', 'xyz', 'student', 'name',
    'asdf', 'qwerty', 'unknown', 'na', 'n/a', 'aaaa'
  ];

  static String? validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Name cannot be empty';
    }
    return null;
  }

  static String? validateRollNumber(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Roll number cannot be empty';
    }
    return null;
  }

  static String normalizeRollNumber(String rollNo) {
    return rollNo.replaceAll(RegExp(r'\s+'), '').toLowerCase();
  }

  static String? validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null; // Phone is optional
    }
    return null;
  }

  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email cannot be empty';
    }

    final email = value.trim();
    // Standard RFC-compliant format check
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(email)) {
      return 'Enter a valid email address';
    }

    // Reject fake domains
    final fakeDomains = ['test.com', 'example.com', 'mailinator.com'];
    final domain = email.split('@').last.toLowerCase();
    if (fakeDomains.contains(domain)) {
      return 'Please use a real email provider';
    }

    return null;
  }

  static Map<String, dynamic> checkPasswordStrength(String password) {
    bool hasMinLength = password.length >= 8;
    bool hasUppercase = RegExp(r'[A-Z]').hasMatch(password);
    bool hasLowercase = RegExp(r'[a-z]').hasMatch(password);
    bool hasNumber = RegExp(r'[0-9]').hasMatch(password);
    bool hasSpecial = RegExp(r'[^a-zA-Z0-9]').hasMatch(password);

    int score = 0;
    if (hasMinLength) score++;
    if (hasUppercase) score++;
    if (hasLowercase) score++;
    if (hasNumber) score++;
    if (hasSpecial) score++;

    String strength = 'weak';
    if (score == 5) {
      strength = 'strong';
    } else if (score >= 3) {
      strength = 'medium';
    }

    // Reject weak passwords
    final weakPasswords = ['password123', 'qwerty', '12345678'];
    if (weakPasswords.contains(password.toLowerCase()) || RegExp(r'^(?:0123456789|123456789|9876543210)$').hasMatch(password)) {
      strength = 'weak';
    }

    List<String> missing = [];
    if (!hasMinLength) missing.add('8 characters minimum');
    if (!hasUppercase) missing.add('1 uppercase letter');
    if (!hasLowercase) missing.add('1 lowercase letter');
    if (!hasNumber) missing.add('1 number');
    if (!hasSpecial) missing.add('1 special character');

    return {
      'strength': strength,
      'missing': missing,
      'isValid': score == 5 && strength == 'strong',
    };
  }
}
