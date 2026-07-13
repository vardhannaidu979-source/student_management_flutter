// lib/screens/section/attendance_screen.dart

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/section.dart';
import '../../models/student.dart';
import '../../models/attendance_record.dart';
import '../../services/firestore_service.dart';
import '../../providers/auth_provider.dart';

class AttendanceScreen extends StatefulWidget {
  final Section section;
  final List<Student> students;
  final DateTime? initialDate;

  const AttendanceScreen({
    super.key,
    required this.section,
    required this.students,
    this.initialDate,
  });

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  
  late DateTime _selectedDate;
  Map<String, AttendanceStatus> _attendanceState = {};
  bool _isLoading = true;
  bool _isSaving = false;
  bool _isAdmin = false;
  
  List<AttendanceRecord> _existingRecords = [];

  String _filter = 'All'; // 'All', 'Present', 'Absent'
  bool _isSearching = false;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    final initial = widget.initialDate ?? DateTime.now();
    _selectedDate = DateTime(initial.year, initial.month, initial.day);
    _loadAttendance();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _isAdmin = context.read<AuthProvider>().isAdmin;
  }

  Future<void> _loadAttendance() async {
    setState(() {
      _isLoading = true;
    });

    final recordsStream = _firestoreService.getAttendanceForSectionAndDate(widget.section.id, _selectedDate);
    recordsStream.listen((records) {
      if (!mounted) return;
      
      setState(() {
        _existingRecords = records;
        _attendanceState = {};
        
        // Fill existing records
        for (var record in records) {
          _attendanceState[record.studentId] = record.status;
        }
        
        // Fill missing students (unmarked)
        for (var student in widget.students) {
          if (!_attendanceState.containsKey(student.id)) {
            _attendanceState[student.id] = AttendanceStatus.present; // Default for new marking
          }
        }
        
        _isLoading = false;
      });
    });
  }

  int get _presentCount => _attendanceState.values.where((s) => s == AttendanceStatus.present).length;
  int get _absentCount => _attendanceState.values.where((s) => s == AttendanceStatus.absent).length;

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked; // DatePicker returns normalized 00:00:00 automatically
      });
      _loadAttendance();
    }
  }

  bool _isAlreadyMarked(String studentId) {
    return _existingRecords.any((r) => r.studentId == studentId);
  }

  void _handleLocked(bool isMarked) {
    ScaffoldMessenger.of(context).clearSnackBars();
    if (isMarked) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Attendance is already marked and locked for this candidate.')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cannot mark attendance retroactively for past dates.')),
      );
    }
  }

  void _toggleAttendance(String studentId, bool isPastDate) {
    final isMarked = _isAlreadyMarked(studentId);
    // Admin can always edit; staff are blocked on marked/past records
    if (!_isAdmin && (isMarked || isPastDate)) {
      _handleLocked(isMarked);
      return;
    }
    
    setState(() {
      if (_attendanceState[studentId] == AttendanceStatus.present) {
        _attendanceState[studentId] = AttendanceStatus.absent;
      } else {
        _attendanceState[studentId] = AttendanceStatus.present;
      }
    });
  }

  void _markAll(AttendanceStatus status) {
    setState(() {
      for (var studentId in _attendanceState.keys) {
        if (_isAdmin || !_isAlreadyMarked(studentId)) {
          _attendanceState[studentId] = status;
        }
      }
    });
  }

  Future<void> _saveAttendance() async {
    final studentsToSave = _isAdmin
        ? widget.students // Admin saves all
        : widget.students.where((s) => !_isAlreadyMarked(s.id)).toList(); // Staff only saves unmarked

    if (studentsToSave.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No students to save.')));
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final now = DateTime.now();
    List<AttendanceRecord> recordsToSave = [];

    for (var student in studentsToSave) {
      final status = _attendanceState[student.id]!;
      // For admin editing an existing record, reuse the existing id
      String existingId = '';
      try {
        existingId = _existingRecords.firstWhere((r) => r.studentId == student.id).id;
      } catch (_) {}

      recordsToSave.add(
        AttendanceRecord(
          id: existingId,
          sectionId: widget.section.id,
          studentId: student.id,
          date: _selectedDate,
          status: status,
          locked: true,
          markedAt: now,
          saveCount: 1,
        )
      );
    }

    await _firestoreService.saveAttendanceBatch(recordsToSave);

    if (mounted) {
      setState(() {
        _isSaving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Saved attendance for ${recordsToSave.length} students.')),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('EEE, MMM d, yyyy');
    
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final isPastDate = _selectedDate.isBefore(today);
    
    final allMarked = !_isAdmin && widget.students.isNotEmpty && widget.students.every((s) => _isAlreadyMarked(s.id));
    
    final filteredStudents = widget.students.where((student) {
      if (_filter != 'All') {
        final status = _attendanceState[student.id] ?? AttendanceStatus.present;
        if (_filter == 'Present' && status != AttendanceStatus.present) return false;
        if (_filter == 'Absent' && status != AttendanceStatus.absent) return false;
      }
      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        return student.name.toLowerCase().contains(query) || student.rollNo.toLowerCase().contains(query);
      }
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: _isSearching
            ? TextField(
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Search by name or roll...',
                  border: InputBorder.none,
                  hintStyle: TextStyle(color: Colors.black54),
                ),
                style: const TextStyle(color: Colors.black),
                onChanged: (val) {
                  setState(() {
                    _searchQuery = val;
                  });
                },
              )
            : const Text('Mark Attendance'),
        actions: [
          IconButton(
            icon: Icon(_isSearching ? Icons.close : Icons.search, color: _isSearching ? Colors.black : null),
            onPressed: () {
              setState(() {
                if (_isSearching) {
                  _isSearching = false;
                  _searchQuery = '';
                } else {
                  _isSearching = true;
                }
              });
            },
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                OutlinedButton.icon(
                  onPressed: _selectDate,
                  icon: const Icon(Icons.calendar_today, size: 16),
                  label: Text(dateFormat.format(_selectedDate)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white),
                  ),
                ),
                if (allMarked)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF388E3C).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.check_circle, size: 14, color: Color(0xFF388E3C)),
                        SizedBox(width: 4),
                        Text('ALL MARKED', style: TextStyle(color: Color(0xFF388E3C), fontSize: 12, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : widget.students.isEmpty
              ? const Center(child: Text('No students to mark.'))
              : Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
                      color: Colors.white,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Expanded(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => setState(() => _filter = 'All'),
                              child: Column(
                                children: [
                                  Text('${widget.students.length}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF1976D2))),
                                  Text('All', style: TextStyle(color: const Color(0xFF1976D2), fontWeight: _filter == 'All' ? FontWeight.bold : FontWeight.normal)),
                                ],
                              ),
                            ),
                          ),
                          Expanded(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => setState(() => _filter = 'Present'),
                              child: Column(
                                children: [
                                  Text('$_presentCount', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF388E3C))),
                                  Text('Present', style: TextStyle(color: const Color(0xFF388E3C), fontWeight: _filter == 'Present' ? FontWeight.bold : FontWeight.normal)),
                                ],
                              ),
                            ),
                          ),
                          Expanded(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => setState(() => _filter = 'Absent'),
                              child: Column(
                                children: [
                                  Text('$_absentCount', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFFD32F2F))),
                                  Text('Absent', style: TextStyle(color: const Color(0xFFD32F2F), fontWeight: _filter == 'Absent' ? FontWeight.bold : FontWeight.normal)),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    if (!allMarked && _filter == 'All' && (_isAdmin || !isPastDate))
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: () => _markAll(AttendanceStatus.present),
                              child: const Text('Mark Unmarked Present'),
                            ),
                            const SizedBox(width: 16),
                            TextButton(
                              onPressed: () => _markAll(AttendanceStatus.absent),
                              child: const Text('Mark Unmarked Absent', style: TextStyle(color: Color(0xFFD32F2F))),
                            ),
                          ],
                        ),
                      ),
                    Expanded(
                      child: filteredStudents.isEmpty
                          ? Center(child: Text('No students found for $_filter filter.'))
                          : ListView.builder(
                              itemCount: filteredStudents.length,
                              itemBuilder: (context, index) {
                                final student = filteredStudents[index];
                                final status = _attendanceState[student.id] ?? AttendanceStatus.present;
                                final isPresent = status == AttendanceStatus.present;
                                final isMarked = _isAlreadyMarked(student.id);

                                return Card(
                                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                                  color: isMarked ? (isPresent ? Colors.white : const Color(0xFFFFEBEE)) : ((!_isAdmin && isPastDate) ? Colors.grey.shade100 : Colors.white),
                                  child: ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor: isMarked 
                                          ? (isPresent ? const Color(0xFFE8F5E9) : const Color(0xFFFFCDD2))
                                          : ((!_isAdmin && isPastDate) ? Colors.grey.shade300 : const Color(0xFFE8F5E9)),
                                      child: Text(
                                        student.rollNo.isNotEmpty ? student.rollNo.substring(student.rollNo.length - 2) : '?',
                                        style: TextStyle(
                                          color: isMarked
                                              ? (isPresent ? const Color(0xFF388E3C) : const Color(0xFFD32F2F))
                                              : ((!_isAdmin && isPastDate) ? Colors.grey.shade600 : const Color(0xFF388E3C)),
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    title: Row(
                                      children: [
                                        Expanded(child: Text(student.name, style: const TextStyle(fontWeight: FontWeight.bold))),
                                        if (isMarked)
                                          const Icon(Icons.lock, size: 14, color: Colors.grey),
                                      ],
                                    ),
                                    subtitle: Text(student.rollNo),
                                    trailing: (_isAdmin || isMarked || !isPastDate)
                                        ? Switch(
                                            value: isPresent,
                                            onChanged: _isAdmin
                                                ? (val) => _toggleAttendance(student.id, isPastDate)
                                                : (isMarked || isPastDate) ? (val) => _handleLocked(isMarked) : (val) => _toggleAttendance(student.id, isPastDate),
                                            activeThumbColor: (_isAdmin || (!isMarked && !isPastDate)) ? const Color(0xFF388E3C) : Colors.grey,
                                            inactiveThumbColor: (_isAdmin || (!isMarked && !isPastDate)) ? const Color(0xFFD32F2F) : Colors.grey,
                                          )
                                        : const Text('Not Marked', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                                    onTap: () => _toggleAttendance(student.id, isPastDate),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
      bottomNavigationBar: _isLoading || widget.students.isEmpty || allMarked || (!_isAdmin && isPastDate)
          ? null
          : Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, -5))
                ],
              ),
              child: SafeArea(
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _saveAttendance,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: _isSaving
                        ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Text('Save Changes'),
                  ),
                ),
              ),
            ),
    );
  }
}
