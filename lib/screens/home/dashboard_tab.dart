// lib/screens/home/dashboard_tab.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../models/section.dart';
import '../../models/student.dart';
import '../../models/academic_year.dart';
import 'package:intl/intl.dart';
import '../section/section_viewer_screen.dart';
import '../student/student_profile_screen.dart';
import '../main_screen.dart';

class DashboardTab extends StatelessWidget {
  const DashboardTab({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final firestoreService = FirestoreService();
    final String userName = authProvider.user?.email?.split('@').first ?? "User";

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.only(top: 48.0, left: 24.0, right: 24.0, bottom: 32.0),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF1976D2), Color(0xFF512DA8)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(32),
                  bottomRight: Radius.circular(32),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome back,',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 16),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    userName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Here is a summary of your workspace today.',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 14),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(24.0),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Stats Grid
                StreamBuilder<List<AcademicYear>>(
                  stream: firestoreService.getAcademicYears(),
                  builder: (context, yearSnapshot) {
                    int totalYears = yearSnapshot.data?.length ?? 0;

                    return StreamBuilder<List<Section>>(
                      stream: firestoreService.getSections(),
                      builder: (context, sectionSnapshot) {
                        int totalSections = sectionSnapshot.data?.length ?? 0;

                        return StreamBuilder<List<Student>>(
                          stream: firestoreService.getAllStudents(),
                          builder: (context, studentSnapshot) {
                            int totalStudents = studentSnapshot.data?.length ?? 0;

                            return Column(
                              children: [
                                _TripleStatsCard(
                                  leftTitle: 'Years',
                                  leftValue: '$totalYears',
                                  leftIcon: Icons.calendar_today_rounded,
                                  leftColor: const Color(0xFF1976D2),
                                  middleTitle: 'Sections',
                                  middleValue: '$totalSections',
                                  middleIcon: Icons.folder_rounded,
                                  middleColor: const Color(0xFF388E3C),
                                  rightTitle: 'Students',
                                  rightValue: '$totalStudents',
                                  rightIcon: Icons.people_rounded,
                                  rightColor: const Color(0xFFF57C00),
                                  onLeftTap: () {
                                    MainScreen.of(context)?.switchTab(1);
                                  },
                                  onMiddleTap: () {
                                    MainScreen.of(context)?.switchTab(1);
                                  },
                                  onRightTap: () {
                                    MainScreen.of(context)?.switchTab(4);
                                  },
                                ),
                              ],
                            );
                          },
                        );
                      },
                    );
                  },
                ),
                
                const SizedBox(height: 32),
                Row(
                  children: [
                    const Icon(Icons.history, color: Color(0xFF5E6C84)),
                    const SizedBox(width: 8),
                    Text(
                      'Recent Activity',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF2C3E50),
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                FutureBuilder<List<Map<String, dynamic>>>(
                  future: firestoreService.getRecentActivities(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: Padding(padding: EdgeInsets.all(32.0), child: CircularProgressIndicator()));
                    }
                    if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
                      return Container(
                        padding: const EdgeInsets.all(32.0),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4)),
                          ],
                        ),
                        child: const Center(
                          child: Text(
                            'No recent activity found.',
                            style: TextStyle(color: Color(0xFF5E6C84)),
                          ),
                        ),
                      );
                    }

                    final activities = snapshot.data!;
                    return ListView.builder(
                      shrinkWrap: true,
                      padding: EdgeInsets.zero,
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

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.03),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                            leading: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(icon, color: color, size: 24),
                            ),
                            title: Text(
                              activity['title'],
                              style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF2C3E50)),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 4.0),
                              child: Text(
                                activity['description'],
                                style: const TextStyle(color: Color(0xFF7F8C8D)),
                              ),
                            ),
                            trailing: Text(
                              DateFormat('MMM d, h:mm a').format(date),
                              style: const TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.w500),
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
                const SizedBox(height: 24),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _TripleStatsCard extends StatelessWidget {
  final String leftTitle;
  final String leftValue;
  final IconData leftIcon;
  final Color leftColor;
  final String middleTitle;
  final String middleValue;
  final IconData middleIcon;
  final Color middleColor;
  final String rightTitle;
  final String rightValue;
  final IconData rightIcon;
  final Color rightColor;
  final VoidCallback? onLeftTap;
  final VoidCallback? onMiddleTap;
  final VoidCallback? onRightTap;

  const _TripleStatsCard({
    required this.leftTitle,
    required this.leftValue,
    required this.leftIcon,
    required this.leftColor,
    required this.middleTitle,
    required this.middleValue,
    required this.middleIcon,
    required this.middleColor,
    required this.rightTitle,
    required this.rightValue,
    required this.rightIcon,
    required this.rightColor,
    this.onLeftTap,
    this.onMiddleTap,
    this.onRightTap,
  });

  Widget _buildSegment(
    String title,
    String value,
    IconData icon,
    Color color,
    VoidCallback? onTap,
  ) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: color, size: 28),
                ),
                const SizedBox(height: 16),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade700,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          _buildSegment(leftTitle, leftValue, leftIcon, leftColor, onLeftTap),
          Container(width: 1, height: 100, color: Colors.grey.withValues(alpha: 0.2)),
          _buildSegment(middleTitle, middleValue, middleIcon, middleColor, onMiddleTap),
          Container(width: 1, height: 100, color: Colors.grey.withValues(alpha: 0.2)),
          _buildSegment(rightTitle, rightValue, rightIcon, rightColor, onRightTap),
        ],
      ),
    );
  }
}

