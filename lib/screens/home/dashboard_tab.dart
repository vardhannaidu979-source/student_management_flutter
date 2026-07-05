// lib/screens/home/dashboard_tab.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../models/section.dart';
import '../../models/student.dart';
import 'package:intl/intl.dart';
import '../section/section_viewer_screen.dart';
import '../student/student_profile_screen.dart';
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
                      title: 'Classes',
                      value: '$totalSections',
                      icon: Icons.folder,
                      color: const Color(0xFF1976D2),
                    ),
                    StreamBuilder<List<Student>>(
                      stream: firestoreService.getAllStudents(),
                      builder: (context, studentSnapshot) {
                        return _DashboardCard(
                          title: 'Total Students',
                          value: '${studentSnapshot.data?.length ?? 0}',
                          icon: Icons.people,
                          color: const Color(0xFFF57C00),
                        );
                      },
                    ),
                  ],
                );
              },
            ),
            
            const SizedBox(height: 32),
            Text('Recent Activity', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            FutureBuilder<List<Map<String, dynamic>>>(
              future: firestoreService.getRecentActivities(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: Padding(padding: EdgeInsets.all(32.0), child: CircularProgressIndicator()));
                }
                if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Card(
                    child: Padding(
                      padding: EdgeInsets.all(24.0),
                      child: Text('No recent activity found.',
                        style: TextStyle(color: Color(0xFF5E6C84)),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                final activities = snapshot.data!;
                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: activities.length,
                  itemBuilder: (context, index) {
                    final activity = activities[index];
                    final date = activity['timestamp'] as DateTime;
                    
                    IconData icon = Icons.info_outline;
                    Color color = Colors.grey;
                    
                    if (activity['type'] == 'class') {
                      icon = Icons.folder;
                      color = const Color(0xFF1976D2);
                    } else if (activity['type'] == 'student') {
                      icon = Icons.person;
                      color = const Color(0xFF9C27B0);
                    } else if (activity['type'] == 'marks') {
                      icon = Icons.assignment;
                      color = const Color(0xFFF57C00);
                    } else if (activity['type'] == 'attendance_Present') {
                      icon = Icons.check_circle;
                      color = const Color(0xFF388E3C);
                    } else if (activity['type'] == 'attendance_Absent') {
                      icon = Icons.cancel;
                      color = const Color(0xFFD32F2F);
                    }

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: color.withOpacity(0.1),
                          child: Icon(icon, color: color),
                        ),
                        title: Text(activity['title'], style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(activity['description']),
                        trailing: Text(
                          DateFormat('MMM d, h:mm a').format(date),
                          style: const TextStyle(color: Colors.grey, fontSize: 12),
                        ),
                        onTap: () async {
                          if (activity['type'] == 'student' && activity['student'] != null) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => StudentProfileScreen(student: activity['student'])),
                            );
                          } else if (activity['type'] == 'class' && activity['section'] != null) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => SectionViewerScreen(section: activity['section'])),
                            );
                          } else if (activity['type'] == 'marks' && activity['sectionId'] != null) {
                            final section = await firestoreService.getSectionById(activity['sectionId']);
                            if (section != null && context.mounted) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => SectionViewerScreen(section: section, initialIndex: 1)),
                              );
                            }
                          } else if (activity['sectionId'] != null) {
                            // Attendance activities
                            final section = await firestoreService.getSectionById(activity['sectionId']);
                            if (section != null && context.mounted) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => SectionViewerScreen(section: section)),
                              );
                            }
                          }
                        },
                      ),
                    );
                  },
                );
              },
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
