import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/student_provider.dart';
import '../models/attendance_record.dart';
import 'student/my_rank_screen.dart';

class StudentDashboard extends StatefulWidget {
  const StudentDashboard({super.key});

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user != null) {
        Provider.of<StudentProvider>(context, listen: false)
            .fetchStudentData(authProvider.user!.uid);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final studentProvider = Provider.of<StudentProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final sectionName = studentProvider.sectionName;

    if (studentProvider.isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (studentProvider.error != null) {
      return Scaffold(
        body: Center(child: Text(studentProvider.error!)),
      );
    }

    final profile = studentProvider.studentProfile;
    if (profile == null) {
      return const Scaffold(
        body: Center(child: Text('Profile not found.')),
      );
    }

    // Change password logic removed as requested by user

    final attendanceRecords = studentProvider.attendanceHistory;
    int presentCount = attendanceRecords.where((a) => a.status == AttendanceStatus.present).length;
    double attPercentage = attendanceRecords.isEmpty ? 0 : (presentCount / attendanceRecords.length) * 100;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Student Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => authProvider.signOut(),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await studentProvider.fetchStudentData(authProvider.user!.uid);
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Welcome Card
              Card(
                elevation: 4,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                color: const Color(0xFF1976D2),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Welcome, ${profile.name}!',
                        style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Roll No: ${profile.rollNo}',
                        style: const TextStyle(color: Colors.white70, fontSize: 14),
                      ),
                      const SizedBox(height: 12),
                      // Section, Year & Branch combined info box
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.group, color: Colors.white70, size: 16),
                            const SizedBox(width: 4),
                            Text(
                              sectionName ?? profile.sectionId,
                              style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500),
                            ),
                            const SizedBox(width: 12),
                            Container(width: 1, height: 16, color: Colors.white38),
                            const SizedBox(width: 12),
                            const Icon(Icons.school, color: Colors.white70, size: 16),
                            const SizedBox(width: 4),
                            Text(
                              profile.year.isNotEmpty ? profile.year : "N/A",
                              style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500),
                            ),
                            const SizedBox(width: 12),
                            Container(width: 1, height: 16, color: Colors.white38),
                            const SizedBox(width: 12),
                            const Icon(Icons.business, color: Colors.white70, size: 16),
                            const SizedBox(width: 4),
                            Text(
                              profile.department.isNotEmpty ? profile.department : "N/A",
                              style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              
              // My Rank Button
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const MyRankScreen()),
                  );
                },
                icon: const Icon(Icons.leaderboard, size: 24),
                label: const Text('View My Rank', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  backgroundColor: const Color(0xFF1976D2),
                  foregroundColor: Colors.white,
                ),
              ),
              
              const SizedBox(height: 16),
              
              // Attendance Card
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Colors.blueAccent,
                    child: Icon(Icons.calendar_today, color: Colors.white),
                  ),
                  title: const Text('Attendance'),
                  trailing: Text(
                    '${attPercentage.toStringAsFixed(1)}%',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: attPercentage >= 75 ? Colors.green : Colors.red,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Recent Assignments
              const Text(
                'Recent Assignments',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              if (studentProvider.assignments.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Text('No recent assignments.'),
                  ),
                )
              else
                ...studentProvider.assignments.take(3).map((a) => Card(
                  child: ListTile(
                    leading: Icon(
                      a.isCompleted ? Icons.check_circle : Icons.cancel,
                      color: a.isCompleted ? const Color(0xFF388E3C) : const Color(0xFFD32F2F),
                    ),
                    title: Text(a.assignmentLabel, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('Due: ${a.dueDate.toLocal().toString().split(' ')[0]}'),
                    trailing: Text(
                      a.isCompleted ? 'Completed' : 'Incomplete',
                      style: TextStyle(
                        color: a.isCompleted ? const Color(0xFF388E3C) : const Color(0xFFD32F2F),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                )),
              
              const SizedBox(height: 16),

              // Marks Summary
              const Text(
                'Recent Marks',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              if (studentProvider.marksHistory.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Text('No marks recorded.'),
                  ),
                )
              else
                ...studentProvider.marksHistory.take(3).map((m) => Card(
                  child: ListTile(
                    title: Text(m.assessmentLabel),
                    trailing: Text(
                      '${m.marksObtained} / ${m.maxMarks}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ),
                )),
            ],
          ),
        ),
      ),
    );
  }
}
