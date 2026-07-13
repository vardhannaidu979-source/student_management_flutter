import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../models/student.dart';
import '../../models/section.dart';
import '../../models/attendance_record.dart';
import '../../models/marks_record.dart';
import '../../models/assignment_record.dart';
import '../../services/firestore_service.dart';

class StudentProfileScreen extends StatefulWidget {
  final Student student;

  const StudentProfileScreen({super.key, required this.student});

  @override
  State<StudentProfileScreen> createState() => _StudentProfileScreenState();
}

class _StudentProfileScreenState extends State<StudentProfileScreen> {
  final FirestoreService _firestoreService = FirestoreService();

  Widget _buildAttendanceChart(List<AttendanceRecord> records) {
    if (records.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24.0),
          child: Text('No attendance records found.'),
        ),
      );
    }

    int presentCount = records.where((r) => r.status == AttendanceStatus.present).length;
    int absentCount = records.length - presentCount;

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _StatIndicator(label: 'Total Days', value: '${records.length}'),
              _StatIndicator(label: 'Present', value: '$presentCount', color: const Color(0xFF388E3C)),
              _StatIndicator(label: 'Absent', value: '$absentCount', color: const Color(0xFFD32F2F)),
              _StatIndicator(
                label: 'Percentage',
                value: '${((presentCount / records.length) * 100).toStringAsFixed(1)}%',
                color: const Color(0xFF1976D2),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 200,
            child: PieChart(
              PieChartData(
                sectionsSpace: 2,
                centerSpaceRadius: 40,
                sections: [
                  PieChartSectionData(
                    color: const Color(0xFF388E3C),
                    value: presentCount.toDouble(),
                    title: 'Present',
                    radius: 50,
                    titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  if (absentCount > 0)
                    PieChartSectionData(
                      color: const Color(0xFFD32F2F),
                      value: absentCount.toDouble(),
                      title: 'Absent',
                      radius: 50,
                      titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMarksList(List<MarksRecord> records) {
    if (records.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24.0),
          child: Text('No marks records found.'),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: records.length,
        separatorBuilder: (context, index) => const Divider(),
        itemBuilder: (context, index) {
          final record = records[index];
          double percentage = (record.marksObtained / record.maxMarks) * 100;
          return ListTile(
            leading: CircleAvatar(
              backgroundColor: const Color(0xFF1976D2).withValues(alpha: 0.1),
              child: const Icon(Icons.assignment_turned_in, color: Color(0xFF1976D2)),
            ),
            title: Text(record.assessmentLabel, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(DateFormat('MMM d, yyyy').format(record.assessmentDate)),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('${record.marksObtained}/${record.maxMarks}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Text('${percentage.toStringAsFixed(1)}%', style: const TextStyle(color: Color(0xFF1976D2), fontSize: 12)),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildAssignmentsWidget(List<AssignmentRecord> records) {
    if (records.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24.0),
          child: Text('No assignments taken.'),
        ),
      );
    }
    
    int completedCount = records.where((r) => r.isCompleted).length;
    int incompleteCount = records.length - completedCount;

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _StatIndicator(label: 'Total', value: '${records.length}'),
              _StatIndicator(label: 'Completed', value: '$completedCount', color: const Color(0xFF388E3C)),
              _StatIndicator(label: 'Incomplete', value: '$incompleteCount', color: const Color(0xFFD32F2F)),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: records.length,
            itemBuilder: (context, index) {
              final record = records[index];
              return ListTile(
                leading: Icon(
                  record.isCompleted ? Icons.check_circle : Icons.cancel,
                  color: record.isCompleted ? const Color(0xFF388E3C) : const Color(0xFFD32F2F),
                ),
                title: Text(record.assignmentLabel, style: const TextStyle(fontWeight: FontWeight.bold)),
                trailing: Text(DateFormat('MMM d, yyyy').format(record.dueDate), style: const TextStyle(color: Colors.grey, fontSize: 12)),
              );
            },
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Student Profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            tooltip: 'Export Report',
            onPressed: () {
              // TODO: Export Individual Report
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Profile Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: const Color(0xFF1976D2).withValues(alpha: 0.1),
                      child: Text(
                        widget.student.name.isNotEmpty ? widget.student.name[0].toUpperCase() : '?',
                        style: const TextStyle(fontSize: 24, color: Color(0xFF1976D2), fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      widget.student.name,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    FutureBuilder<Section?>(
                      future: _firestoreService.getSectionById(widget.student.sectionId),
                      builder: (context, snapshot) {
                        final className = snapshot.hasData ? snapshot.data!.name : 'Loading Class...';
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1976D2).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            'Class: $className',
                            style: const TextStyle(color: Color(0xFF1976D2), fontWeight: FontWeight.bold),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.badge_outlined, size: 16, color: Color(0xFF5E6C84)),
                        const SizedBox(width: 4),
                        Text(widget.student.rollNo, style: const TextStyle(color: Color(0xFF5E6C84), fontSize: 14)),
                        const SizedBox(width: 12),
                        const Icon(Icons.phone_outlined, size: 16, color: Color(0xFF5E6C84)),
                        const SizedBox(width: 4),
                        Text(widget.student.phoneNo.isNotEmpty ? widget.student.phoneNo : 'N/A', style: const TextStyle(color: Color(0xFF5E6C84), fontSize: 14)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.school_outlined, size: 16, color: Color(0xFF5E6C84)),
                        const SizedBox(width: 4),
                        Text(widget.student.year.isNotEmpty ? widget.student.year : 'N/A', style: const TextStyle(color: Color(0xFF5E6C84), fontSize: 14)),
                        const SizedBox(width: 12),
                        const Icon(Icons.business_outlined, size: 16, color: Color(0xFF5E6C84)),
                        const SizedBox(width: 4),
                        Text(widget.student.department.isNotEmpty ? widget.student.department : 'N/A', style: const TextStyle(color: Color(0xFF5E6C84), fontSize: 14)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.password, size: 16, color: Color(0xFFD32F2F)),
                        const SizedBox(width: 4),
                        Text('Password: ${widget.student.plainPassword.isNotEmpty ? widget.student.plainPassword : widget.student.rollNo.toLowerCase()}', style: const TextStyle(color: Color(0xFFD32F2F), fontWeight: FontWeight.bold, fontSize: 14)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Added: ${DateFormat('MMM d, yyyy').format(widget.student.createdAt)}',
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Attendance History
            Text('Attendance History', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Card(
              child: StreamBuilder<List<AttendanceRecord>>(
                stream: _firestoreService.getAttendanceHistoryForStudent(widget.student.id),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.all(24.0),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (snapshot.hasError) {
                    return const Padding(
                      padding: EdgeInsets.all(24.0),
                      child: Center(child: Text('Error loading attendance.\nRequires composite index.', textAlign: TextAlign.center)),
                    );
                  }
                  return _buildAttendanceChart(snapshot.data ?? []);
                },
              ),
            ),

            const SizedBox(height: 24),
            // Marks History
            Text('Marks History', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Card(
              child: StreamBuilder<List<MarksRecord>>(
                stream: _firestoreService.getMarksHistoryForStudent(widget.student.id),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.all(24.0),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (snapshot.hasError) {
                    return const Padding(
                      padding: EdgeInsets.all(24.0),
                      child: Center(child: Text('Error loading marks.\nRequires composite index.', textAlign: TextAlign.center)),
                    );
                  }
                  return _buildMarksList(snapshot.data ?? []);
                },
              ),
            ),
            const SizedBox(height: 24),
            // Assignments History
            Text('Assignments History', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Card(
              child: StreamBuilder<List<AssignmentRecord>>(
                stream: _firestoreService.getAssignmentsHistoryForStudent(widget.student.id),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.all(24.0),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (snapshot.hasError) {
                    return const Padding(
                      padding: EdgeInsets.all(24.0),
                      child: Center(child: Text('Error loading assignments.', textAlign: TextAlign.center)),
                    );
                  }
                  return _buildAssignmentsWidget(snapshot.data ?? []);
                },
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _StatIndicator extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;

  const _StatIndicator({required this.label, required this.value, this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color ?? const Color(0xFF1A1A1A))),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF5E6C84))),
      ],
    );
  }
}
