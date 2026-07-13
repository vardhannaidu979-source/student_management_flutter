// lib/screens/section/section_tests_tab.dart

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/firestore_service.dart';
import '../../models/test_model.dart';
import '../../models/section.dart';
import 'marks_entry_screen.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';

class SectionTestsTab extends StatefulWidget {
  final Section section;

  const SectionTestsTab({super.key, required this.section});

  @override
  State<SectionTestsTab> createState() => _SectionTestsTabState();
}

class _SectionTestsTabState extends State<SectionTestsTab> {
  final FirestoreService _firestoreService = FirestoreService();

  void _showTestSheet([TestModel? existingTest]) {
    final labelController = TextEditingController(text: existingTest?.label);
    final maxMarksController = TextEditingController(text: existingTest?.maxMarks.toString() ?? '100');
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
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
                  existingTest == null ? 'Create New Test' : 'Edit Test',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: labelController,
                  decoration: const InputDecoration(
                    labelText: 'Test Label',
                    hintText: 'e.g. Midterms',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) return 'Cannot be empty';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: maxMarksController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Max Marks',
                  ),
                  validator: (value) {
                    if (value == null || double.tryParse(value) == null || double.parse(value) <= 0) {
                      return 'Enter a valid number greater than 0';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () async {
                    if (formKey.currentState!.validate()) {
                      if (existingTest == null) {
                        await _firestoreService.addTest(
                          TestModel(
                            id: '',
                            sectionId: widget.section.id,
                            label: labelController.text.trim(),
                            maxMarks: double.parse(maxMarksController.text.trim()),
                            createdAt: DateTime.now(),
                          ),
                        );
                      } else {
                        await _firestoreService.updateTest(
                          TestModel(
                            id: existingTest.id,
                            sectionId: widget.section.id,
                            label: labelController.text.trim(),
                            maxMarks: double.parse(maxMarksController.text.trim()),
                            createdAt: existingTest.createdAt,
                          ),
                        );
                      }
                      if (context.mounted) Navigator.pop(context);
                    }
                  },
                  child: Text(existingTest == null ? 'Create' : 'Update'),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openMarksEntry(TestModel test) async {
    showDialog(context: context, barrierDismissible: false, builder: (_) => const Center(child: CircularProgressIndicator()));
    
    final students = await _firestoreService.getStudentsOnceForSection(widget.section.id);
    
    if (!mounted) return;
    Navigator.pop(context); // pop loading

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MarksEntryScreen(
          section: widget.section,
          students: students,
          initialTest: test,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.read<AuthProvider>().isAdmin;
    
    return Scaffold(
      body: StreamBuilder<List<TestModel>>(
        stream: _firestoreService.getTestsForSection(widget.section.id),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final tests = snapshot.data ?? [];

          if (tests.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.assignment, size: 80, color: Color(0xFFE0E0E0)),
                  const SizedBox(height: 16),
                  const Text('No tests created for this section yet', style: TextStyle(color: Color(0xFF5E6C84), fontSize: 18)),
                  if (isAdmin) ...[
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () => _showTestSheet(),
                      icon: const Icon(Icons.add),
                      label: const Text('Create Test'),
                    )
                  ]
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: tests.length,
            itemBuilder: (context, index) {
              final test = tests[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  title: Text(test.label, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('Max Marks: ${test.maxMarks}\nCreated: ${DateFormat('MMM d, yyyy').format(test.createdAt)}'),
                  isThreeLine: true,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton.icon(
                        icon: const Icon(Icons.edit_document),
                        label: const Text('Marks'),
                        onPressed: () => _openMarksEntry(test),
                      ),
                      if (isAdmin) ...[
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.edit_outlined, color: Color(0xFF1976D2)),
                          onPressed: () => _showTestSheet(test),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: Color(0xFFD32F2F)),
                          onPressed: () async {
                            final confirm = await showDialog<bool>(
                              context: context,
                              builder: (c) => AlertDialog(
                                title: const Text('Delete Test?'),
                                content: Text('Are you sure you want to delete "${test.label}"?'),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFD32F2F)),
                                    onPressed: () => Navigator.pop(c, true),
                                    child: const Text('Delete'),
                                  ),
                                ],
                              ),
                            );
                            if (confirm == true) {
                              await _firestoreService.deleteTest(test.id);
                            }
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: isAdmin ? FloatingActionButton.extended(
        onPressed: () => _showTestSheet(),
        icon: const Icon(Icons.add),
        label: const Text('New Test'),
      ) : null,
    );
  }
}
