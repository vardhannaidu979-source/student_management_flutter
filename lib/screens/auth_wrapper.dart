// lib/screens/auth_wrapper.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import 'auth/login_screen.dart';
import 'auth/pending_approval_screen.dart';
import 'main_screen.dart';
import 'student_dashboard.dart';

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, _) {
        // Still resolving the auth state on app startup.
        if (authProvider.isInitializing) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (authProvider.user != null) {
          // Guard: Firebase user exists but the Firestore profile hasn't been
          // fetched yet (or is mid-fetch during signup). Without this check,
          // userModel==null falls through to MainScreen (the staff dashboard),
          // which is the root cause of new staff bypassing the pending screen.
          if (authProvider.userModel == null) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          if (authProvider.isStudent) {
            return const StudentDashboard();
          }

          // Staff who signed up but not yet approved by admin.
          if (authProvider.isPending) {
            return const PendingApprovalScreen();
          }

          return const MainScreen();
        } else {
          return const LoginScreen();
        }
      },
    );
  }
}
