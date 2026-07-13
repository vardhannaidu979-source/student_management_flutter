// lib/screens/home/year_sections_screen.dart

import 'package:flutter/material.dart';
import '../../services/firestore_service.dart';
import '../../models/section.dart';
import '../../models/academic_year.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/admin_provider.dart';
import '../section/section_viewer_screen.dart';

class YearSectionsScreen extends StatefulWidget {
  final AcademicYear year;
  const YearSectionsScreen({super.key, required this.year});

  @override
  State<YearSectionsScreen> createState() => _YearSectionsScreenState();
}

class _YearSectionsScreenState extends State<YearSectionsScreen> {
  final FirestoreService _firestoreService = FirestoreService();

  void _showCreateSectionSheet() {
    final nameController = TextEditingController();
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
                  'Create New Class/Section',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Class/Section Name',
                    hintText: 'e.g. A, B, or CSE-3A',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Section name cannot be empty';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () async {
                    if (formKey.currentState!.validate()) {
                      await _firestoreService.addSection(widget.year.id, nameController.text.trim());
                      if (context.mounted) Navigator.pop(context);
                    }
                  },
                  child: const Text('Create'),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showEditSectionSheet(Section section) {
    final nameController = TextEditingController(text: section.name);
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
                  'Edit Class/Section',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Class/Section Name',
                    hintText: 'e.g. A, B',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Class name cannot be empty';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () async {
                    if (formKey.currentState!.validate()) {
                      await _firestoreService.updateSection(section.id, nameController.text.trim());
                      if (context.mounted) Navigator.pop(context);
                    }
                  },
                  child: const Text('Update'),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmDeleteSection(Section section) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete Class/Section'),
          content: Text('Are you sure you want to delete "${section.name}"? This action will also delete all students registered in this section. This cannot be undone.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFD32F2F), foregroundColor: Colors.white),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      final studentsInSection = await _firestoreService.getStudentsOnceForSection(section.id);
      if (context.mounted) {
        final adminProvider = Provider.of<AdminProvider>(context, listen: false);
        for (final s in studentsInSection) {
          try {
            await adminProvider.deleteStudent(s);
          } catch (e) {
            print('Failed to delete student ${s.name}: $e');
          }
        }
      }
      await _firestoreService.deleteSection(section.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.read<AuthProvider>().isAdmin;
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.year.name} - Sections'),
      ),
      body: StreamBuilder<List<Section>>(
        stream: _firestoreService.getSectionsForYear(widget.year.id),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          
          final sections = snapshot.data ?? [];
          
          if (sections.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.folder_open, size: 80, color: Color(0xFFE0E0E0)),
                  const SizedBox(height: 16),
                  const Text(
                    'No sections yet in this year',
                    style: TextStyle(color: Color(0xFF5E6C84), fontSize: 18),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: _showCreateSectionSheet,
                    icon: const Icon(Icons.add),
                    label: const Text('Create Section'),
                  )
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: sections.length,
            itemBuilder: (context, index) {
              final section = sections[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SectionViewerScreen(section: section),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              section.name,
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF1976D2),
                              ),
                            ),
                            if (isAdmin)
                              PopupMenuButton<String>(
                                icon: const Icon(Icons.more_vert, color: Color(0xFF9E9E9E)),
                                onSelected: (value) {
                                  if (value == 'edit') {
                                    _showEditSectionSheet(section);
                                  } else if (value == 'delete') {
                                    _confirmDeleteSection(section);
                                  }
                                },
                                itemBuilder: (context) => [
                                  const PopupMenuItem(
                                    value: 'edit',
                                    child: Row(
                                      children: [
                                        Icon(Icons.edit, size: 20),
                                        SizedBox(width: 8),
                                        Text('Edit'),
                                      ],
                                    ),
                                  ),
                                  const PopupMenuItem(
                                    value: 'delete',
                                    child: Row(
                                      children: [
                                        Icon(Icons.delete, size: 20, color: Color(0xFFD32F2F)),
                                        SizedBox(width: 8),
                                        Text('Delete', style: TextStyle(color: Color(0xFFD32F2F))),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const Row(
                          children: [
                            Icon(Icons.people_outline, size: 20, color: Color(0xFF5E6C84)),
                            SizedBox(width: 8),
                            Text(
                              'Tap to view students',
                              style: TextStyle(color: Color(0xFF5E6C84)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: isAdmin ? FloatingActionButton.extended(
        onPressed: _showCreateSectionSheet,
        icon: const Icon(Icons.add),
        label: const Text('Add Section'),
      ) : null,
    );
  }
}
