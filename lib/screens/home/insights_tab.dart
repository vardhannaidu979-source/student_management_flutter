// lib/screens/home/insights_tab.dart

import 'package:flutter/material.dart';
import '../../services/firestore_service.dart';
import '../../models/daily_note.dart';
import '../../models/attendance_record.dart';
import '../../models/test_model.dart';
import '../../models/assignment_record.dart';
import '../../models/section.dart';
import '../../models/student.dart';
import '../section/attendance_screen.dart';
import '../section/section_viewer_screen.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';

class InsightsTab extends StatefulWidget {
  const InsightsTab({super.key});

  @override
  State<InsightsTab> createState() => _InsightsTabState();
}

class _InsightsTabState extends State<InsightsTab> {
  final FirestoreService _firestoreService = FirestoreService();
  DateTime _selectedDate = DateTime.now();
  final TextEditingController _noteController = TextEditingController();
  DailyNote? _currentNote;
  bool _isSavingNote = false;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2101),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _saveNote() async {
    setState(() {
      _isSavingNote = true;
    });
    try {
      final noteText = _noteController.text.trim();
      final note = DailyNote(
        id: _currentNote?.id ?? '',
        date: DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day),
        note: noteText,
        updatedAt: DateTime.now(),
      );
      await _firestoreService.saveDailyNote(note);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Note saved successfully.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving note: \$e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSavingNote = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.read<AuthProvider>().isAdmin;
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Insights for ${DateFormat('yMMMd').format(_selectedDate)}',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              IconButton(
                icon: const Icon(Icons.calendar_today),
                onPressed: () => _selectDate(context),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Daily Note Section
          StreamBuilder<DailyNote?>(
            stream: _firestoreService.getDailyNoteForDate(_selectedDate),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              _currentNote = snapshot.data;
              if (_currentNote != null && !_isSavingNote) {
                _noteController.text = _currentNote!.note;
              } else if (_currentNote == null && !_isSavingNote) {
                _noteController.clear();
              }

              return Card(
                elevation: 2,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Daily Notes',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _noteController,
                        maxLines: 4,
                        readOnly: !isAdmin,
                        decoration: InputDecoration(
                          hintText: isAdmin ? 'Write your insights or notes for the day...' : 'No notes written for this day.',
                          border: const OutlineInputBorder(),
                          filled: !isAdmin,
                          fillColor: isAdmin ? null : Colors.grey.shade100,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (isAdmin)
                        Align(
                          alignment: Alignment.centerRight,
                          child: ElevatedButton.icon(
                            onPressed: _isSavingNote ? null : _saveNote,
                            icon: _isSavingNote
                                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                                : const Icon(Icons.save),
                            label: const Text('Save Note'),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 24),
          Text(
            'Activity Summary',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          FutureBuilder<Map<String, dynamic>>(
            future: _firestoreService.getInsightsForDate(_selectedDate),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(child: Text('Error: \${snapshot.error}'));
              }
              
              final data = snapshot.data!;
              final List<AttendanceRecord> attendance = data['attendance'];
              final List<TestModel> tests = data['tests'];
              final List<AssignmentRecord> assignments = data['assignments'];
              final List<Section> sections = data['sections'];
              final List<Student> students = data['students'];

              // Group attendance by sectionId
              final Map<String, List<AttendanceRecord>> attendanceBySection = {};
              for (var record in attendance) {
                if (!attendanceBySection.containsKey(record.sectionId)) {
                  attendanceBySection[record.sectionId] = [];
                }
                attendanceBySection[record.sectionId]!.add(record);
              }

              // Group tests by sectionId
              final Map<String, List<TestModel>> testsBySection = {};
              for (var t in tests) {
                if (!testsBySection.containsKey(t.sectionId)) {
                  testsBySection[t.sectionId] = [];
                }
                testsBySection[t.sectionId]!.add(t);
              }

              // Group assignments by sectionId
              final Map<String, List<AssignmentRecord>> assignmentsBySection = {};
              for (var a in assignments) {
                if (!assignmentsBySection.containsKey(a.sectionId)) {
                  assignmentsBySection[a.sectionId] = [];
                }
                assignmentsBySection[a.sectionId]!.add(a);
              }

              return Column(
                children: [
                  _buildAttendanceSummaryCard(
                    context,
                    attendanceBySection: attendanceBySection,
                    sections: sections,
                    students: students,
                    isAdmin: isAdmin,
                  ),
                  const SizedBox(height: 16),
                  _buildTestsSummaryCard(
                    context,
                    testsBySection: testsBySection,
                    sections: sections,
                    isAdmin: isAdmin,
                  ),
                  const SizedBox(height: 16),
                  _buildAssignmentsSummaryCard(
                    context,
                    assignmentsBySection: assignmentsBySection,
                    sections: sections,
                    isAdmin: isAdmin,
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAttendanceSummaryCard(
    BuildContext context, {
    required Map<String, List<AttendanceRecord>> attendanceBySection,
    required List<Section> sections,
    required List<Student> students,
    required bool isAdmin,
  }) {
    if (attendanceBySection.isEmpty) {
      return _buildSummaryCard(
        context,
        title: 'Attendance',
        icon: Icons.how_to_reg,
        color: Colors.blue,
        content: const Text('No attendance taken on this date.'),
      );
    }

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: Colors.blue.withValues(alpha: 0.2),
                    child: const Icon(Icons.how_to_reg, color: Colors.blue),
                  ),
                  const SizedBox(width: 16),
                  Text(
                    'Attendance',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            const Divider(),
            ...attendanceBySection.entries.map((entry) {
              final sectionId = entry.key;
              final records = entry.value;
              final section = sections.firstWhere((s) => s.id == sectionId, orElse: () => Section(id: '', name: 'Unknown', createdAt: DateTime.now(), updatedAt: DateTime.now()));

              int present = records.where((r) => r.status == AttendanceStatus.present).length;
              int absent = records.where((r) => r.status == AttendanceStatus.absent).length;

              return ListTile(
                title: Text(section.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('Present: $present | Absent: $absent'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isAdmin)
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                        onPressed: () async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Delete Attendance'),
                              content: Text('Delete attendance records for ${section.name} on this date?'),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                                ElevatedButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                                  child: const Text('Delete'),
                                ),
                              ],
                            ),
                          );
                          if (confirm == true) {
                            await _firestoreService.deleteAttendanceForSectionAndDate(section.id, _selectedDate);
                            setState(() {});
                          }
                        },
                      ),
                    const Icon(Icons.arrow_forward_ios, size: 16),
                  ],
                ),
                onTap: () {
                  final sectionStudents = students.where((s) => s.sectionId == section.id).toList();
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => AttendanceScreen(
                        section: section,
                        students: sectionStudents,
                        initialDate: _selectedDate,
                      ),
                    ),
                  );
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildTestsSummaryCard(
    BuildContext context, {
    required Map<String, List<TestModel>> testsBySection,
    required List<Section> sections,
    required bool isAdmin,
  }) {
    if (testsBySection.isEmpty) {
      return _buildSummaryCard(
        context,
        title: 'Tests',
        icon: Icons.quiz,
        color: Colors.orange,
        content: const Text('No tests created on this date.'),
      );
    }

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: Colors.orange.withValues(alpha: 0.2),
                    child: const Icon(Icons.quiz, color: Colors.orange),
                  ),
                  const SizedBox(width: 16),
                  Text(
                    'Tests',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            const Divider(),
            ...testsBySection.entries.map((entry) {
              final sectionId = entry.key;
              final records = entry.value;
              final section = sections.firstWhere((s) => s.id == sectionId, orElse: () => Section(id: '', name: 'Unknown', createdAt: DateTime.now(), updatedAt: DateTime.now()));

              return ListTile(
                title: Text(section.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('${records.length} Test(s)'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isAdmin)
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                        onPressed: () async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Delete Tests'),
                              content: Text('Delete tests for ${section.name} created on this date?'),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                                ElevatedButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                                  child: const Text('Delete'),
                                ),
                              ],
                            ),
                          );
                          if (confirm == true) {
                            await _firestoreService.deleteTestsBySectionAndDate(section.id, _selectedDate);
                            setState(() {});
                          }
                        },
                      ),
                    const Icon(Icons.arrow_forward_ios, size: 16),
                  ],
                ),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => SectionViewerScreen(
                        section: section,
                        initialIndex: 1,
                      ),
                    ),
                  );
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildAssignmentsSummaryCard(
    BuildContext context, {
    required Map<String, List<AssignmentRecord>> assignmentsBySection,
    required List<Section> sections,
    required bool isAdmin,
  }) {
    if (assignmentsBySection.isEmpty) {
      return _buildSummaryCard(
        context,
        title: 'Assignments',
        icon: Icons.assignment,
        color: Colors.green,
        content: const Text('No assignments on this date.'),
      );
    }

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: Colors.green.withValues(alpha: 0.2),
                    child: const Icon(Icons.assignment, color: Colors.green),
                  ),
                  const SizedBox(width: 16),
                  Text(
                    'Assignments',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            const Divider(),
            ...assignmentsBySection.entries.map((entry) {
              final sectionId = entry.key;
              final records = entry.value;
              final section = sections.firstWhere((s) => s.id == sectionId, orElse: () => Section(id: '', name: 'Unknown', createdAt: DateTime.now(), updatedAt: DateTime.now()));

              int doneCount = records.where((r) => r.isCompleted).length;
              int notDoneCount = records.where((r) => !r.isCompleted).length;

              return ListTile(
                title: Text(section.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('Done: $doneCount | Not Done: $notDoneCount'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isAdmin)
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                        onPressed: () async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Delete Assignments'),
                              content: Text('Delete assignments for ${section.name} due on this date?'),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                                ElevatedButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                                  child: const Text('Delete'),
                                ),
                              ],
                            ),
                          );
                          if (confirm == true) {
                            await _firestoreService.deleteAssignmentsBySectionAndDate(section.id, _selectedDate);
                            setState(() {});
                          }
                        },
                      ),
                    const Icon(Icons.arrow_forward_ios, size: 16),
                  ],
                ),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => SectionViewerScreen(
                        section: section,
                        initialIndex: 2,
                      ),
                    ),
                  );
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard(BuildContext context, {required String title, required IconData icon, required Color color, required Widget content}) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.2),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  content,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
