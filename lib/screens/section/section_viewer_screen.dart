// lib/screens/section/section_viewer_screen.dart

import 'package:flutter/material.dart';
import '../../models/section.dart';
import '../../models/student.dart';
import '../../services/firestore_service.dart';
import '../../utils/validators.dart';
import 'dart:io';
import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'attendance_screen.dart';
import 'marks_entry_screen.dart';
import '../student/student_profile_screen.dart';
import 'bulk_import_sheet.dart';

class SectionViewerScreen extends StatefulWidget {
  final Section section;

  const SectionViewerScreen({super.key, required this.section});

  @override
  State<SectionViewerScreen> createState() => _SectionViewerScreenState();
}

class _SectionViewerScreenState extends State<SectionViewerScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  List<Student> _currentStudents = [];

  Future<void> _exportRoster() async {
    if (_currentStudents.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No students to export.')));
      return;
    }

    try {
      List<List<String>> csvData = [
        ['Roll Number', 'Name', 'Phone Number'],
        ..._currentStudents.map((s) => [s.rollNo, s.name, s.phoneNo]),
      ];
      String csvContent = const ListToCsvConverter().convert(csvData);

      final directory = await getTemporaryDirectory();
      final path = '${directory.path}/roster_${widget.section.name.replaceAll(' ', '_')}.csv';
      final file = File(path);
      await file.writeAsString(csvContent);

      await Share.shareXFiles([XFile(path)], text: 'Roster for ${widget.section.name}');
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Export failed: $e')));
    }
  }

  void _showAddStudentSheet() {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final rollNoController = TextEditingController();
    final phoneController = TextEditingController();
    bool isLoading = false;
    String? errorMessage;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 24,
                right: 24,
                top: 24,
              ),
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Add Student',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    if (errorMessage != null)
                      Container(
                        padding: const EdgeInsets.all(8),
                        margin: const EdgeInsets.only(bottom: 16),
                        color: const Color(0xFFD32F2F).withOpacity(0.1),
                        child: Text(
                          errorMessage!,
                          style: const TextStyle(color: Color(0xFFD32F2F)),
                        ),
                      ),
                    TextFormField(
                      controller: nameController,
                      decoration: const InputDecoration(labelText: 'Student Name', prefixIcon: Icon(Icons.person_outline)),
                      validator: Validators.validateName,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: rollNoController,
                      decoration: const InputDecoration(labelText: 'Roll Number', prefixIcon: Icon(Icons.badge_outlined)),
                      validator: Validators.validateRollNumber,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'Phone Number (10 digits)', prefixIcon: Icon(Icons.phone_outlined)),
                      validator: Validators.validatePhone,
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: isLoading
                          ? null
                          : () async {
                              if (formKey.currentState!.validate()) {
                                setSheetState(() {
                                  isLoading = true;
                                  errorMessage = null;
                                });

                                final student = Student(
                                  id: '', // Firestore will generate this
                                  rollNo: rollNoController.text.trim(),
                                  rollNoNormalized: Validators.normalizeRollNumber(rollNoController.text),
                                  name: nameController.text.trim(),
                                  sectionId: widget.section.id,
                                  phoneNo: phoneController.text.trim().replaceAll(RegExp(r'^\+?91'), '').replaceAll(RegExp(r'[\s\-]'), ''),
                                  createdAt: DateTime.now(),
                                  updatedAt: DateTime.now(),
                                );

                                final error = await _firestoreService.addStudent(student);

                                if (mounted) {
                                  if (error != null) {
                                    setSheetState(() {
                                      isLoading = false;
                                      errorMessage = error;
                                    });
                                  } else {
                                    Navigator.pop(context);
                                  }
                                }
                              }
                            },
                      child: isLoading
                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Text('Save Student'),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.section.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.upload_file),
            tooltip: 'Bulk Upload Excel',
            onPressed: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                builder: (context) => BulkImportSheet(
                  section: widget.section,
                  onComplete: () {},
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.download),
            tooltip: 'Export Roster',
            onPressed: _exportRoster,
          ),
        ],
      ),
      body: StreamBuilder<List<Student>>(
        stream: _firestoreService.getStudentsForSection(widget.section.id),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final students = snapshot.data ?? [];
          // Update the local list for export
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _currentStudents = students;
          });

          return Column(
            children: [
              // Overview Panel
              Container(
                padding: const EdgeInsets.all(16),
                color: Colors.white,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildOverviewStat('Total', '${students.length}', Icons.groups),
                    _buildOverviewStat('Present Today', '--', Icons.check_circle_outline, color: const Color(0xFF388E3C)),
                    _buildOverviewStat('Absent Today', '--', Icons.cancel_outlined, color: const Color(0xFFD32F2F)),
                  ],
                ),
              ),
              const Divider(height: 1),
              
              // Actions
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: students.isEmpty ? null : () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => AttendanceScreen(
                                section: widget.section,
                                students: students,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.fact_check_outlined),
                        label: const Text('Mark Attendance'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF388E3C),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: students.isEmpty ? null : () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => MarksEntryScreen(
                                section: widget.section,
                                students: students,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.assignment_outlined),
                        label: const Text('Enter Marks'),
                      ),
                    ),
                  ],
                ),
              ),

              // Roster List
              Expanded(
                child: students.isEmpty
                    ? Center(
                        child: Text(
                          'No students in this section.',
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
                        ),
                      )
                    : ListView.builder(
                        itemCount: students.length,
                        itemBuilder: (context, index) {
                          final student = students[index];
                          return Card(
                            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: const Color(0xFF1976D2).withOpacity(0.1),
                                foregroundColor: const Color(0xFF1976D2),
                                child: Text(student.name.isNotEmpty ? student.name[0].toUpperCase() : '?'),
                              ),
                              title: Text(student.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text('${student.rollNo} • ${student.phoneNo}'),
                              trailing: IconButton(
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () {
                                  // TODO: Edit Student
                                },
                              ),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => StudentProfileScreen(student: student),
                                  ),
                                );
                              },
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddStudentSheet,
        tooltip: 'Add Student',
        child: const Icon(Icons.person_add),
      ),
    );
  }

  Widget _buildOverviewStat(String label, String value, IconData icon, {Color? color}) {
    return Column(
      children: [
        Icon(icon, color: color ?? const Color(0xFF5E6C84)),
        const SizedBox(height: 8),
        Text(
          value,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, color: color),
        ),
        Text(
          label,
          style: const TextStyle(color: Color(0xFF5E6C84), fontSize: 12),
        ),
      ],
    );
  }
}
