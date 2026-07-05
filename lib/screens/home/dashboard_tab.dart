// lib/screens/home/dashboard_tab.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../models/section.dart';
import '../../models/test_model.dart';

class DashboardTab extends StatelessWidget {
  const DashboardTab({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context, listen: false);
    final firestoreService = FirestoreService();

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Welcome, ${authService.user?.email?.split('@').first ?? "User"}!',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text('Here is a summary of your workspace.', style: TextStyle(color: Color(0xFF5E6C84))),
            const SizedBox(height: 32),
            
            // Stats Grid
            StreamBuilder<List<Section>>(
              stream: firestoreService.getSections(),
              builder: (context, snapshot) {
                int totalSections = snapshot.data?.length ?? 0;
                
                return GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 1.5,
                  children: [
                    _DashboardCard(
                      title: 'Sections',
                      value: '$totalSections',
                      icon: Icons.folder,
                      color: const Color(0xFF1976D2),
                    ),
                    StreamBuilder<List<TestModel>>(
                      stream: firestoreService.getTests(),
                      builder: (context, testSnapshot) {
                        return _DashboardCard(
                          title: 'Tests Configured',
                          value: '${testSnapshot.data?.length ?? 0}',
                          icon: Icons.assignment,
                          color: const Color(0xFFF57C00),
                        );
                      }
                    ),
                  ],
                );
              },
            ),
            
            const SizedBox(height: 32),
            Text('Recent Activity', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            const Card(
              child: Padding(
                padding: EdgeInsets.all(24.0),
                child: Text('Activity logs and deeper insights can be populated here in future updates based on attendance records and test scores.',
                  style: TextStyle(color: Color(0xFF5E6C84), height: 1.5),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _DashboardCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
