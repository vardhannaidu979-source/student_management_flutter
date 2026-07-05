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
    
    final name = value.trim();
    if (name.length < 3) {
      return 'Name must be at least 3 characters long';
    }

    // Must contain only letters, spaces, and common name punctuation (., ', -)
    final validChars = RegExp(r"^[a-zA-Z\s\.\'\-]+$");
    if (!validChars.hasMatch(name)) {
      return 'Name contains invalid characters';
    }

    // Must contain at least one vowel-containing alphabetic sequence
    final hasVowel = RegExp(r'[aeiouAEIOU]');
    if (!hasVowel.hasMatch(name)) {
      return 'Name must contain at least one vowel';
    }

    // Reject purely numeric strings
    final purelyNumeric = RegExp(r'^[0-9]+$');
    if (purelyNumeric.hasMatch(name)) {
      return 'Name cannot be purely numeric';
    }

    // Reject generic/placeholder names
    final lowerName = name.toLowerCase();
    if (_blockedNames.contains(lowerName)) {
      return 'Please enter a valid, real name';
    }

    // Repeated characters string check (e.g. "aaaa")
    final repeatedChars = RegExp(r'^(.)\1+$');
    if (repeatedChars.hasMatch(name)) {
      return 'Please enter a valid, real name';
    }

    return null;
  }

  static String? validateRollNumber(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Roll number cannot be empty';
    }

    final rollNo = value.trim();
    if (rollNo.length < 6 || rollNo.length > 15) {
      return 'Roll number must be between 6 and 15 characters';
    }

    final alphanumeric = RegExp(r'^[a-zA-Z0-9]+$');
    if (!alphanumeric.hasMatch(rollNo)) {
      return 'Roll number must be alphanumeric';
    }

    final placeholders = ['000000000', '123456789', 'test123'];
    if (placeholders.contains(rollNo.toLowerCase())) {
      return 'Please enter a valid roll number';
    }

    return null;
  }

  static String normalizeRollNumber(String rollNo) {
    return rollNo.replaceAll(RegExp(r'\s+'), '').toLowerCase();
  }

  static String? validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Phone number cannot be empty';
    }

    // Strip +91, 91, spaces, hyphens
    String coreDigits = value.trim().replaceAll(RegExp(r'^\+?91'), '').replaceAll(RegExp(r'[\s\-]'), '');
    
    if (coreDigits.length != 10) {
      return 'Enter a valid 10-digit Indian mobile number';
    }

    // Starts with 6-9
    final validPrefix = RegExp(r'^[6-9]\d{9}$');
    if (!validPrefix.hasMatch(coreDigits)) {
      return 'Must start with 6, 7, 8, or 9';
    }

    // Identical digits check
    final identical = RegExp(r'^(.)\1{9}$');
    if (identical.hasMatch(coreDigits)) {
      return 'Invalid number pattern';
    }

    // Sequential numbers
    if (coreDigits == '1234567890' || coreDigits == '0123456789' || coreDigits == '9876543210') {
      return 'Invalid number pattern';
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
