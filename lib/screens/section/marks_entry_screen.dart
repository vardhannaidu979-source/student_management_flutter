// lib/screens/section/marks_entry_screen.dart

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/section.dart';
import '../../models/student.dart';
import '../../models/marks_record.dart';
import '../../models/test_model.dart';
import '../../services/firestore_service.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';

class MarksEntryScreen extends StatefulWidget {
  final Section section;
  final List<Student> students;
  final TestModel? initialTest;

  const MarksEntryScreen({super.key, required this.section, required this.students, this.initialTest});

  @override
  State<MarksEntryScreen> createState() => _MarksEntryScreenState();
}

class _MarksEntryScreenState extends State<MarksEntryScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  TestModel? _selectedTest;
  DateTime _assessmentDate = DateTime.now();

  final Map<String, TextEditingController> _marksControllers = {};
  List<MarksRecord> _existingRecords = [];
  bool _isLoading = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    for (var student in widget.students) {
      _marksControllers[student.id] = TextEditingController();
    }
    if (widget.initialTest != null) {
      _selectedTest = widget.initialTest;
      _loadExistingMarks();
    }
  }

  @override
  void dispose() {
    for (var controller in _marksControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadExistingMarks() async {
    if (_selectedTest == null) return;

    setState(() {
      _isLoading = true;
    });

    final stream = _firestoreService.getMarksForSectionAndAssessment(widget.section.id, _selectedTest!.label);
    final records = await stream.first;

    if (mounted) {
      setState(() {
        _existingRecords = records;
        
        // Clear all first
        for (var controller in _marksControllers.values) {
          controller.text = '';
        }

        // Fill found
        if (records.isNotEmpty) {
          _assessmentDate = records.first.assessmentDate;
          
          for (var record in records) {
            if (_marksControllers.containsKey(record.studentId)) {
              _marksControllers[record.studentId]!.text = record.marksObtained.toString();
            }
          }
        }
        
        _isLoading = false;
      });
    }
  }

  Future<void> _selectTestSheet() async {
    final tests = await _firestoreService.getTestsForSection(widget.section.id).first;
    
    if (!mounted) return;
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            top: 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Select a Test', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              if (tests.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24.0),
                  child: Text('No tests available. Create one in the Tests tab.'),
                )
              else
                ListView.builder(
                  shrinkWrap: true,
                  itemCount: tests.length,
                  itemBuilder: (context, index) {
                    final test = tests[index];
                    return ListTile(
                      title: Text(test.label, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('Max Marks: ${test.maxMarks}'),
                      onTap: () {
                        setState(() {
                          _selectedTest = test;
                        });
                        Navigator.pop(context);
                        _loadExistingMarks(); // Load if exists
                      },
                    );
                  },
                ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  Future<void> _selectDate() async {
    final isAdmin = context.read<AuthProvider>().isAdmin;
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _assessmentDate,
      firstDate: DateTime(2000),
      lastDate: isAdmin ? DateTime.now().add(const Duration(days: 365)) : DateTime.now(),
    );
    if (picked != null && picked != _assessmentDate) {
      setState(() {
        _assessmentDate = picked;
      });
    }
  }

  Future<void> _saveMarks() async {
    if (_selectedTest == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select a test first.')));
      return;
    }

    final maxMarks = _selectedTest!.maxMarks;
    bool hasErrors = false;
    List<MarksRecord> recordsToSave = [];
    final now = DateTime.now();

    for (var student in widget.students) {
      final marksStr = _marksControllers[student.id]!.text.trim();
      if (marksStr.isEmpty) continue; // Skip empty entries

      final marks = double.tryParse(marksStr);
      if (marks == null || marks < 0 || marks > maxMarks) {
        hasErrors = true;
        break;
      }

      String recordId = '';
      DateTime enteredAt = now;
      try {
        final existing = _existingRecords.firstWhere((r) => r.studentId == student.id);
        recordId = existing.id;
        enteredAt = existing.enteredAt;
      } catch (_) {}

      recordsToSave.add(
        MarksRecord(
          id: recordId,
          sectionId: widget.section.id,
          studentId: student.id,
          assessmentLabel: _selectedTest!.label,
          assessmentDate: _assessmentDate,
          marksObtained: marks,
          maxMarks: maxMarks,
          enteredAt: enteredAt,
          updatedAt: now,
        )
      );
    }

    if (hasErrors) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Some entered marks are invalid or exceed max marks.')));
      return;
    }

    if (recordsToSave.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No marks entered to save.')));
      return;
    }

    setState(() {
      _isSaving = true;
    });

    await _firestoreService.saveMarksBatch(recordsToSave);

    if (mounted) {
      setState(() {
        _isSaving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Marks saved successfully.')));
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.read<AuthProvider>().isAdmin;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Enter Marks'),
      ),
      body: Column(
        children: [
          // Header Configuration
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: Column(
              children: [
                InkWell(
                  onTap: isAdmin ? _selectTestSheet : null,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _selectedTest?.label ?? 'Tap to Select Test',
                          style: TextStyle(
                            fontSize: 16,
                            color: _selectedTest == null ? Colors.grey : Colors.black,
                            fontWeight: _selectedTest == null ? FontWeight.normal : FontWeight.bold,
                          ),
                        ),
                        const Icon(Icons.arrow_drop_down),
                      ],
                    ),
                  ),
                ),
                if (_selectedTest != null) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Max Marks: ${_selectedTest!.maxMarks}', style: const TextStyle(color: Colors.grey)),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Icon(Icons.calendar_today, size: 20, color: Color(0xFF5E6C84)),
                    const SizedBox(width: 8),
                    Text(
                      'Assessment Date: ${DateFormat('MMM d, yyyy').format(_assessmentDate)}',
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: _selectDate,
                      child: const Text('Change'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          // Students Grid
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
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: const Color(0xFF1976D2).withValues(alpha: 0.1),
                                    child: Text(
                                      student.rollNo.isNotEmpty ? student.rollNo.substring(student.rollNo.length - 2) : '?',
                                      style: const TextStyle(color: Color(0xFF1976D2), fontSize: 12),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(student.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                                        Text(student.rollNo, style: const TextStyle(color: Color(0xFF5E6C84), fontSize: 12)),
                                      ],
                                    ),
                                  ),
                                  SizedBox(
                                    width: 80,
                                    child: TextField(
                                      controller: _marksControllers[student.id],
                                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                      textAlign: TextAlign.center,
                                      enabled: isAdmin && _selectedTest != null,
                                      decoration: const InputDecoration(
                                        contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                                        hintText: '0.0',
                                      ),
                                    ),
                                  ),
                                ],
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
            onPressed: _isSaving ? null : _saveMarks,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: _isSaving
                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Text('Save Marks'),
          ),
        ),
      ) : null,
    );
  }
}
