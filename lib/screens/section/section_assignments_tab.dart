// lib/screens/section/section_assignments_tab.dart

import 'package:flutter/material.dart';
import '../../services/firestore_service.dart';
import '../../models/assignment_record.dart';
import '../../models/section.dart';
import 'assignments_entry_screen.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';

class SectionAssignmentsTab extends StatefulWidget {
  final Section section;

  const SectionAssignmentsTab({super.key, required this.section});

  @override
  State<SectionAssignmentsTab> createState() => _SectionAssignmentsTabState();
}

class _SectionAssignmentsTabState extends State<SectionAssignmentsTab> {
  final FirestoreService _firestoreService = FirestoreService();

  void _showCreateAssignmentSheet() {
    final labelController = TextEditingController();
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
                  'Create/Open Assignment',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: labelController,
                  decoration: const InputDecoration(
                    labelText: 'Assignment Label',
                    hintText: 'e.g. Science Homework 1',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) return 'Cannot be empty';
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () async {
                    if (formKey.currentState!.validate()) {
                      final label = labelController.text.trim();
                      Navigator.pop(context); // close bottom sheet
                      _openAssignmentEntry(label);
                    }
                  },
                  child: const Text('Open Assignment'),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openAssignmentEntry(String label) async {
    showDialog(context: context, barrierDismissible: false, builder: (_) => const Center(child: CircularProgressIndicator()));
    
    final students = await _firestoreService.getStudentsOnceForSection(widget.section.id);
    
    if (!mounted) return;
    Navigator.pop(context); // pop loading

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AssignmentsEntryScreen(
          section: widget.section,
          students: students,
          assignmentLabel: label,
        ),
      ),
    ).then((_) {
      setState(() {}); // refresh list
    });
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.read<AuthProvider>().isAdmin;
    return Scaffold(
      body: FutureBuilder<List<AssignmentRecord>>(
        future: _firestoreService.getAllAssignmentsForSection(widget.section.id),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final records = snapshot.data ?? [];
          final Set<String> assignmentLabels = records.map((r) => r.assignmentLabel).toSet();
          final List<String> sortedLabels = assignmentLabels.toList()..sort();

          if (sortedLabels.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.assignment_turned_in, size: 80, color: Color(0xFFE0E0E0)),
                  const SizedBox(height: 16),
                  const Text('No assignments tracked for this section yet', style: TextStyle(color: Color(0xFF5E6C84), fontSize: 18)),
                  if (isAdmin) ...[
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: _showCreateAssignmentSheet,
                      icon: const Icon(Icons.add),
                      label: const Text('New Assignment'),
                    )
                  ]
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: sortedLabels.length,
            itemBuilder: (context, index) {
              final label = sortedLabels[index];
              final labelRecords = records.where((r) => r.assignmentLabel == label).toList();
              final completedCount = labelRecords.where((r) => r.isCompleted).length;
              final totalCount = labelRecords.length;

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  title: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('Completed: $completedCount / $totalCount'),
                  trailing: TextButton.icon(
                    icon: const Icon(Icons.edit_document),
                    label: const Text('Update'),
                    onPressed: () => _openAssignmentEntry(label),
                  ),
                  onTap: () => _openAssignmentEntry(label),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: isAdmin ? FloatingActionButton.extended(
        onPressed: _showCreateAssignmentSheet,
        icon: const Icon(Icons.add),
        label: const Text('New Assignment'),
      ) : null,
    );
  }
}
