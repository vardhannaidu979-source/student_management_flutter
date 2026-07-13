import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/admin_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/student.dart';
import '../student/student_profile_screen.dart';

class RegisteredStudentsTab extends StatefulWidget {
  const RegisteredStudentsTab({super.key});

  @override
  State<RegisteredStudentsTab> createState() => _RegisteredStudentsTabState();
}

class _RegisteredStudentsTabState extends State<RegisteredStudentsTab> {
  String _searchQuery = '';
  bool _isSelectionMode = false;
  final Set<Student> _selectedStudents = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AdminProvider>(context, listen: false).fetchAllStudents();
    });
  }

  void _toggleSelection(Student student) {
    setState(() {
      if (_selectedStudents.contains(student)) {
        _selectedStudents.remove(student);
        if (_selectedStudents.isEmpty) _isSelectionMode = false;
      } else {
        _selectedStudents.add(student);
      }
    });
  }

  Future<void> _deleteSelected(AdminProvider adminProvider) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete Students'),
        content: Text('Are you sure you want to delete ${_selectedStudents.length} student(s)?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(c, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      for (final s in List.of(_selectedStudents)) {
        await adminProvider.deleteStudent(s);
      }
      setState(() {
        _isSelectionMode = false;
        _selectedStudents.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final adminProvider = Provider.of<AdminProvider>(context);
    final isAdmin = context.read<AuthProvider>().isAdmin;

    var students = adminProvider.students.where((s) {
      final matchesSearch = s.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                            s.rollNo.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesSearch;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: _isSelectionMode
            ? Text('${_selectedStudents.length} selected')
            : const Text('Registered Students'),
        actions: [
          if (_isSelectionMode) ...[
            Checkbox(
              tristate: true,
              value: _selectedStudents.isEmpty
                  ? false
                  : _selectedStudents.length == students.length
                      ? true
                      : null,
              activeColor: Colors.white,
              checkColor: Theme.of(context).primaryColor,
              side: const BorderSide(color: Colors.white, width: 2),
              onChanged: (_) {
                setState(() {
                  if (_selectedStudents.length == students.length) {
                    _selectedStudents.clear();
                    _isSelectionMode = false;
                  } else {
                    _selectedStudents
                      ..clear()
                      ..addAll(students);
                  }
                });
              },
            ),
            IconButton(
              icon: const Icon(Icons.close),
              tooltip: 'Cancel selection',
              onPressed: () => setState(() {
                _isSelectionMode = false;
                _selectedStudents.clear();
              }),
            ),
          ],
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
            child: TextField(
              decoration: const InputDecoration(
                labelText: 'Search by Name or Roll No',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (val) => setState(() => _searchQuery = val),
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: adminProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    itemCount: students.length,
                    itemBuilder: (context, index) {
                      final student = students[index];
                      final isSelected = _selectedStudents.contains(student);

                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        color: isSelected ? const Color(0xFFE3F2FD) : null,
                        child: ListTile(
                          leading: isAdmin && _isSelectionMode
                              ? Checkbox(
                                  value: isSelected,
                                  onChanged: (_) => _toggleSelection(student),
                                )
                              : CircleAvatar(
                                  backgroundColor: Colors.blueAccent,
                                  child: Text(student.name.isNotEmpty ? student.name[0] : '?'),
                                ),
                          title: Text(student.name),
                          subtitle: Text('${student.rollNo} • ${student.department} • Year ${student.year}'),
                          onLongPress: isAdmin
                              ? () {
                                  setState(() {
                                    _isSelectionMode = true;
                                    _selectedStudents.add(student);
                                  });
                                }
                              : null,
                          onTap: isAdmin && _isSelectionMode
                              ? () => _toggleSelection(student)
                              : () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => StudentProfileScreen(student: student),
                                    ),
                                  );
                                },
                          trailing: isAdmin && !_isSelectionMode
                              ? IconButton(
                                  icon: const Icon(Icons.delete, color: Colors.red),
                                  onPressed: () async {
                                    final confirm = await showDialog<bool>(
                                      context: context,
                                      builder: (c) => AlertDialog(
                                        title: const Text('Delete Student'),
                                        content: const Text('Are you sure you want to delete this student?'),
                                        actions: [
                                          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
                                          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
                                        ],
                                      ),
                                    );
                                    if (confirm == true) {
                                      await adminProvider.deleteStudent(student);
                                    }
                                  },
                                )
                              : null,
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: isAdmin && _isSelectionMode
          ? FloatingActionButton.extended(
              onPressed: () => _deleteSelected(adminProvider),
              backgroundColor: Colors.red,
              icon: const Icon(Icons.delete, color: Colors.white),
              label: Text('Delete (${_selectedStudents.length})', style: const TextStyle(color: Colors.white)),
            )
          : null,
    );
  }
}
