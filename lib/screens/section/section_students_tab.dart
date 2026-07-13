// lib/screens/section/section_students_tab.dart

import 'package:flutter/material.dart';
import '../../models/section.dart';
import '../../models/student.dart';
import 'package:provider/provider.dart';
import '../../providers/admin_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/attendance_record.dart';
import '../../services/firestore_service.dart';
import '../../utils/validators.dart';
import 'attendance_screen.dart';
import '../student/student_profile_screen.dart';

class SectionStudentsTab extends StatefulWidget {
  final Section section;

  const SectionStudentsTab({super.key, required this.section});

  @override
  State<SectionStudentsTab> createState() => _SectionStudentsTabState();
}

class _SectionStudentsTabState extends State<SectionStudentsTab> {
  final FirestoreService _firestoreService = FirestoreService();
  String _filter = 'All';
  String _searchQuery = '';
  late Stream<List<Student>> _studentsStream;
  late Stream<List<AttendanceRecord>> _attendanceStream;
  bool _isSelectionMode = false;
  final Set<Student> _selectedStudents = {};

  @override
  void initState() {
    super.initState();
    _studentsStream = _firestoreService.getStudentsForSection(widget.section.id);
    _attendanceStream = _firestoreService.getAttendanceForSectionAndDate(widget.section.id, DateTime.now());
  }

  void _showAddStudentSheet() {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final rollNoController = TextEditingController();
    final phoneController = TextEditingController();
    final passwordController = TextEditingController();
    final yearController = TextEditingController();
    final departmentController = TextEditingController();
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
                        color: const Color(0xFFD32F2F).withValues(alpha: 0.1),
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
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: yearController,
                            decoration: const InputDecoration(labelText: 'Year', prefixIcon: Icon(Icons.school_outlined)),
                            validator: (val) => val == null || val.isEmpty ? 'Required' : null,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: TextFormField(
                            controller: departmentController,
                            decoration: const InputDecoration(labelText: 'Department', prefixIcon: Icon(Icons.business_outlined)),
                            validator: (val) => val == null || val.isEmpty ? 'Required' : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'Phone Number (Optional)', prefixIcon: Icon(Icons.phone_outlined)),
                      validator: Validators.validatePhone,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: passwordController,
                      obscureText: true,
                      decoration: const InputDecoration(labelText: 'Password', prefixIcon: Icon(Icons.lock_outline)),
                      validator: (val) => val == null || val.length < 6 ? 'Password must be at least 6 characters' : null,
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
                                  id: '',
                                  rollNo: rollNoController.text.trim(),
                                  rollNoNormalized: Validators.normalizeRollNumber(rollNoController.text),
                                  name: nameController.text.trim(),
                                  sectionId: widget.section.id,
                                  phoneNo: phoneController.text.trim().replaceAll(RegExp(r'^\+?91'), '').replaceAll(RegExp(r'[\s\-]'), ''),
                                  year: yearController.text.trim(),
                                  department: departmentController.text.trim(),
                                  createdAt: DateTime.now(),
                                  updatedAt: DateTime.now(),
                                );

                                  final adminProvider = Provider.of<AdminProvider>(context, listen: false);
                                  try {
                                    await adminProvider.addStudent(student, passwordController.text.trim());
                                    if (context.mounted) {
                                      Navigator.pop(context);
                                    }
                                  } catch (e) {
                                    if (context.mounted) {
                                      setSheetState(() {
                                        isLoading = false;
                                        errorMessage = e.toString();
                                      });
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
    final isAdmin = context.read<AuthProvider>().isAdmin;
    
    return Scaffold(
      body: StreamBuilder<List<Student>>(
        stream: _studentsStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final students = snapshot.data ?? [];

          return StreamBuilder<List<AttendanceRecord>>(
            stream: _attendanceStream,
            builder: (context, attendanceSnapshot) {
              final records = attendanceSnapshot.data ?? [];
              final Map<String, AttendanceStatus> attendanceMap = {
                for (var r in records) r.studentId: r.status
              };

              int presentCount = records.where((r) => r.status == AttendanceStatus.present).length;
              int absentCount = records.where((r) => r.status == AttendanceStatus.absent).length;

              final filteredStudents = students.where((s) {
                if (_filter != 'All') {
                  final status = attendanceMap[s.id] ?? AttendanceStatus.present;
                  if (_filter == 'Present' && status != AttendanceStatus.present) return false;
                  if (_filter == 'Absent' && status != AttendanceStatus.absent) return false;
                }
                if (_searchQuery.isNotEmpty) {
                  final query = _searchQuery.toLowerCase();
                  return s.name.toLowerCase().contains(query) || s.rollNo.toLowerCase().contains(query);
                }
                return true;
              }).toList();

              return Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    color: Colors.white,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => setState(() => _filter = 'All'),
                            child: _buildOverviewStat('Total', '${students.length}', Icons.groups, isSelected: _filter == 'All'),
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => setState(() => _filter = 'Present'),
                            child: _buildOverviewStat('Present Today', attendanceSnapshot.hasData ? presentCount.toString() : '--', Icons.check_circle_outline, color: const Color(0xFF388E3C), isSelected: _filter == 'Present'),
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => setState(() => _filter = 'Absent'),
                            child: _buildOverviewStat('Absent Today', attendanceSnapshot.hasData ? absentCount.toString() : '--', Icons.cancel_outlined, color: const Color(0xFFD32F2F), isSelected: _filter == 'Absent'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  if (isAdmin)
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
                        ],
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: TextField(
                      decoration: InputDecoration(
                        hintText: 'Search student by name or roll no...',
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                        fillColor: Colors.grey.shade200,
                        contentPadding: const EdgeInsets.symmetric(vertical: 0),
                      ),
                      onChanged: (val) {
                        setState(() {
                          _searchQuery = val;
                        });
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: filteredStudents.isEmpty
                        ? Center(
                            child: Text(
                              _filter == 'All' ? 'No students in this section.' : 'No students found for $_filter filter.',
                              style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
                            ),
                          )
                        : ListView.builder(
                            itemCount: filteredStudents.length,
                            itemBuilder: (context, index) {
                              final student = filteredStudents[index];
                              return Card(
                                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                color: _selectedStudents.contains(student) ? const Color(0xFF1976D2).withValues(alpha: 0.1) : null,
                                child: ListTile(
                                  leading: _isSelectionMode
                                      ? Checkbox(
                                          value: _selectedStudents.contains(student),
                                          onChanged: (val) {
                                            setState(() {
                                              if (val == true) {
                                                _selectedStudents.add(student);
                                              } else {
                                                _selectedStudents.remove(student);
                                                if (_selectedStudents.isEmpty) {
                                                  _isSelectionMode = false;
                                                }
                                              }
                                            });
                                          },
                                        )
                                      : CircleAvatar(
                                          backgroundColor: const Color(0xFF1976D2).withValues(alpha: 0.1),
                                          foregroundColor: const Color(0xFF1976D2),
                                          child: Text(student.name.isNotEmpty ? student.name[0].toUpperCase() : '?'),
                                        ),
                                  title: Text(student.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                                  subtitle: Text('${student.rollNo} • ${student.phoneNo}'),
                                  onLongPress: isAdmin ? () {
                                    setState(() {
                                      _isSelectionMode = true;
                                      _selectedStudents.add(student);
                                    });
                                  } : null,
                                  onTap: () {
                                    if (_isSelectionMode) {
                                      setState(() {
                                        if (_selectedStudents.contains(student)) {
                                          _selectedStudents.remove(student);
                                          if (_selectedStudents.isEmpty) {
                                            _isSelectionMode = false;
                                          }
                                        } else {
                                          _selectedStudents.add(student);
                                        }
                                      });
                                    } else {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => StudentProfileScreen(student: student),
                                        ),
                                      );
                                    }
                                  },
                                ),
                              );
                            },
                          ),
                  ),
                ],
              );
            }
          );
        },
      ),
      floatingActionButton: isAdmin ? (_isSelectionMode
          ? FloatingActionButton.extended(
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Delete Students'),
                    content: Text('Are you sure you want to delete ${_selectedStudents.length} students?'),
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
                  final adminProvider = Provider.of<AdminProvider>(context, listen: false);
                  for (final s in _selectedStudents) {
                    await adminProvider.deleteStudent(s);
                  }
                  setState(() {
                    _isSelectionMode = false;
                    _selectedStudents.clear();
                  });
                }
              },
              icon: const Icon(Icons.delete, color: Colors.white),
              label: Text('Delete (${_selectedStudents.length})', style: const TextStyle(color: Colors.white)),
              backgroundColor: Colors.red,
            )
          : FloatingActionButton(
              onPressed: _showAddStudentSheet,
              tooltip: 'Add Student',
              child: const Icon(Icons.person_add),
            )) : null,
    );
  }

  Widget _buildOverviewStat(String label, String value, IconData icon, {Color? color, bool isSelected = false}) {
    return Column(
      children: [
        Icon(icon, color: color ?? const Color(0xFF5E6C84)),
        const SizedBox(height: 8),
        Text(
          value,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: isSelected ? FontWeight.bold : FontWeight.bold, color: color),
        ),
        Text(
          label,
          style: TextStyle(color: color ?? const Color(0xFF5E6C84), fontSize: 12, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal),
        ),
      ],
    );
  }
}
