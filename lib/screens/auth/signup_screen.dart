import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/validators.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _staffFormKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  final _staffPasswordController = TextEditingController();
  final _staffConfirmPasswordController = TextEditingController();

  bool _isLoading = false;
  bool _obscureStaffPassword = true;
  String? _errorMessage;

  // Staff Password strength state
  String _staffPasswordStrength = 'weak';
  List<String> _staffMissingCriteria = [
    '8 characters minimum',
    '1 uppercase letter',
    '1 lowercase letter',
    '1 number',
    '1 special character'
  ];
  bool _isStaffPasswordValid = false;

  @override
  void initState() {
    super.initState();
    _staffPasswordController.addListener(_updateStaffPasswordStrength);
  }

  @override
  void dispose() {
    _staffPasswordController.removeListener(_updateStaffPasswordStrength);
    _emailController.dispose();
    _staffPasswordController.dispose();
    _staffConfirmPasswordController.dispose();
    super.dispose();
  }

  void _updateStaffPasswordStrength() {
    final result = Validators.checkPasswordStrength(_staffPasswordController.text);
    setState(() {
      _staffPasswordStrength = result['strength'];
      _staffMissingCriteria = List<String>.from(result['missing']);
      _isStaffPasswordValid = result['isValid'];
    });
  }

  Future<void> _staffSignup() async {
    if (!_staffFormKey.currentState!.validate()) return;

    if (!_isStaffPasswordValid) {
      setState(() {
        _errorMessage = 'Please choose a stronger password matching all criteria.';
      });
      return;
    }

    if (_staffPasswordController.text != _staffConfirmPasswordController.text) {
      setState(() {
        _errorMessage = 'Passwords do not match.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final error = await authProvider.signUp(
      email: _emailController.text.trim(),
      password: _staffPasswordController.text,
    );

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
      if (error != null) {
        setState(() {
          _errorMessage = error;
        });
      } else {
        // AuthWrapper will automatically navigate to PendingApprovalScreen.
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('🎉 Request submitted! Waiting for admin approval.'),
            backgroundColor: Color(0xFF1976D2),
            duration: Duration(seconds: 3),
            behavior: SnackBarBehavior.floating,
          ),
        );
        Navigator.pop(context);
      }
    }
  }

  Color _getStrengthColor(String strength, String text) {
    if (text.isEmpty) return Colors.grey.shade300;
    switch (strength) {
      case 'strong':
        return const Color(0xFF388E3C);
      case 'medium':
        return const Color(0xFFF57C00);
      case 'weak':
      default:
        return const Color(0xFFD32F2F);
    }
  }

  double _getStrengthWidth(double maxWidth, String strength, String text) {
    if (text.isEmpty) return 0;
    switch (strength) {
      case 'strong':
        return maxWidth;
      case 'medium':
        return maxWidth * 0.66;
      case 'weak':
      default:
        return maxWidth * 0.33;
    }
  }

  Widget _buildPasswordStrengthMeter(
      String strength, String text, List<String> missingCriteria) {
    if (text.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8.0, bottom: 4.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Password Strength: ',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              Text(
                strength.toUpperCase(),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: _getStrengthColor(strength, text),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          LayoutBuilder(
            builder: (context, constraints) {
              return Container(
                height: 6,
                width: constraints.maxWidth,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(3),
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    height: 6,
                    width: _getStrengthWidth(constraints.maxWidth, strength, text),
                    decoration: BoxDecoration(
                      color: _getStrengthColor(strength, text),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 8),
          if (missingCriteria.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: missingCriteria.map((criteria) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.close, size: 12, color: Color(0xFFD32F2F)),
                    const SizedBox(width: 4),
                    Text(
                      criteria,
                      style: const TextStyle(fontSize: 12, color: Color(0xFF5E6C84)),
                    ),
                  ],
                );
              }).toList(),
            )
          else
            const Row(
              children: [
                Icon(Icons.check, size: 16, color: Color(0xFF388E3C)),
                SizedBox(width: 4),
                Text(
                  'Password meets all requirements',
                  style: TextStyle(fontSize: 12, color: Color(0xFF388E3C)),
                ),
              ],
            )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Staff Sign Up'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_errorMessage != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD32F2F).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFD32F2F).withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: Color(0xFFD32F2F)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(color: Color(0xFFD32F2F)),
                        ),
                      ),
                    ],
                  ),
                ),
              Form(
                key: _staffFormKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email Address',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                      validator: Validators.validateEmail,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _staffPasswordController,
                      obscureText: _obscureStaffPassword,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureStaffPassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscureStaffPassword = !_obscureStaffPassword;
                            });
                          },
                        ),
                      ),
                    ),
                    _buildPasswordStrengthMeter(
                        _staffPasswordStrength,
                        _staffPasswordController.text,
                        _staffMissingCriteria),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _staffConfirmPasswordController,
                      obscureText: _obscureStaffPassword,
                      decoration: const InputDecoration(
                        labelText: 'Confirm Password',
                        prefixIcon: Icon(Icons.lock_outline),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please confirm your password';
                        }
                        if (value != _staffPasswordController.text) {
                          return 'Passwords do not match';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 32),
                    ElevatedButton(
                      onPressed: _isLoading ? null : _staffSignup,
                      child: _isLoading
                          ? const SizedBox(
                              height: 24,
                              width: 24,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : const Text('Staff Sign Up'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
