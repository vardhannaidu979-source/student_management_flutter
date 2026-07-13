// lib/screens/section/assignments_entry_screen.dart

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/section.dart';
import '../../models/student.dart';
import '../../models/assignment_record.dart';
import '../../services/firestore_service.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';

class AssignmentsEntryScreen extends StatefulWidget {
  final Section section;
  final List<Student> students;
  final String assignmentLabel;

  const AssignmentsEntryScreen({
    super.key,
    required this.section,
    required this.students,
    required this.assignmentLabel,
  });

  @override
  State<AssignmentsEntryScreen> createState() => _AssignmentsEntryScreenState();
}

class _AssignmentsEntryScreenState extends State<AssignmentsEntryScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  DateTime _dueDate = DateTime.now();

  final Map<String, bool> _completionState = {};
  List<AssignmentRecord> _existingRecords = [];
  bool _isLoading = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    for (var student in widget.students) {
      _completionState[student.id] = false;
    }
    _loadExistingAssignments();
  }

  Future<void> _loadExistingAssignments() async {
    setState(() {
      _isLoading = true;
    });

    final stream = _firestoreService.getAssignmentsForSection(widget.section.id, widget.assignmentLabel);
    final records = await stream.first;

    if (mounted) {
      setState(() {
        _existingRecords = records;
        
        if (records.isNotEmpty) {
          _dueDate = records.first.dueDate;
          
          for (var record in records) {
            if (_completionState.containsKey(record.studentId)) {
              _completionState[record.studentId] = record.isCompleted;
            }
          }
        }
        
        _isLoading = false;
      });
    }
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && picked != _dueDate) {
      setState(() {
        _dueDate = picked;
      });
    }
  }

  Future<void> _saveAssignments() async {
    List<AssignmentRecord> recordsToSave = [];
    final now = DateTime.now();

    for (var student in widget.students) {
      final isCompleted = _completionState[student.id] ?? false;

      String recordId = '';
      try {
        final existing = _existingRecords.firstWhere((r) => r.studentId == student.id);
        recordId = existing.id;
      } catch (_) {}

      recordsToSave.add(
        AssignmentRecord(
          id: recordId,
          sectionId: widget.section.id,
          studentId: student.id,
          assignmentLabel: widget.assignmentLabel,
          dueDate: _dueDate,
          isCompleted: isCompleted,
          updatedAt: now,
        )
      );
    }

    if (recordsToSave.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No students to save.')));
      return;
    }

    setState(() {
      _isSaving = true;
    });

    await _firestoreService.saveAssignmentsBatch(recordsToSave);

    if (mounted) {
      setState(() {
        _isSaving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Assignments saved successfully.')));
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.read<AuthProvider>().isAdmin;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.assignmentLabel),
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: Row(
              children: [
                const Icon(Icons.calendar_today, size: 20, color: Color(0xFF5E6C84)),
                const SizedBox(width: 8),
                Text(
                  'Due Date: ${DateFormat('MMM d, yyyy').format(_dueDate)}',
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                const Spacer(),
                if (isAdmin)
                  TextButton(
                    onPressed: _selectDate,
                    child: const Text('Change'),
                  ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : widget.students.isEmpty
                    ? const Center(child: Text('No students available.'))
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: widget.students.length,
                        itemBuilder: (context, index) {
                          final student = widget.students[index];
                          final isCompleted = _completionState[student.id] ?? false;
                          
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: CheckboxListTile(
                              title: Text(student.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text(student.rollNo, style: const TextStyle(color: Color(0xFF5E6C84), fontSize: 12)),
                              value: isCompleted,
                              activeColor: const Color(0xFF388E3C),
                              onChanged: isAdmin ? (val) {
                                setState(() {
                                  _completionState[student.id] = val ?? false;
                                });
                              } : null,
                              secondary: CircleAvatar(
                                backgroundColor: isCompleted ? const Color(0xFFE8F5E9) : const Color(0xFFF5F5F5),
                                child: Icon(
                                  isCompleted ? Icons.check : Icons.more_horiz,
                                  color: isCompleted ? const Color(0xFF388E3C) : Colors.grey,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
      bottomNavigationBar: isAdmin ? Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, -5))
          ],
        ),
        child: SafeArea(
          child: ElevatedButton(
            onPressed: _isSaving ? null : _saveAssignments,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: _isSaving
                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Text('Save Assignments'),
          ),
        ),
      ) : null,
    );
  }
}
