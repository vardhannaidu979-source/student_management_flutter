// lib/screens/section/attendance_screen.dart

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/section.dart';
import '../../models/student.dart';
import '../../models/attendance_record.dart';
import '../../services/firestore_service.dart';

class AttendanceScreen extends StatefulWidget {
  final Section section;
  final List<Student> students;

  const AttendanceScreen({super.key, required this.section, required this.students});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  
  late DateTime _selectedDate;
  Map<String, AttendanceStatus> _attendanceState = {};
  bool _isLoading = true;
  bool _isSaving = false;
  
  List<AttendanceRecord> _existingRecords = [];

  String _filter = 'All'; // 'All', 'Present', 'Absent'

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _loadAttendance();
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
      lastDate: DateTime.now(),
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

  void _handleAlreadyMarked() {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('You already marked attendance to this candidate today.')),
    );
  }

  void _toggleAttendance(String studentId) {
    if (_isAlreadyMarked(studentId)) {
      _handleAlreadyMarked();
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
        if (!_isAlreadyMarked(studentId)) {
          _attendanceState[studentId] = status;
        }
      }
    });
  }

  Future<void> _saveAttendance() async {
    // Only save students who are NOT in _existingRecords
    final unmarkedStudents = widget.students.where((s) => !_isAlreadyMarked(s.id)).toList();

    if (unmarkedStudents.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No unmarked students to save.')));
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final now = DateTime.now();
    List<AttendanceRecord> recordsToSave = [];

    for (var student in unmarkedStudents) {
      final status = _attendanceState[student.id]!;
      
      recordsToSave.add(
        AttendanceRecord(
          id: '', // Always new since they are unmarked
          sectionId: widget.section.id,
          studentId: student.id,
          date: _selectedDate,
          status: status,
          locked: true, // Lock immediately upon saving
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
    
    final allMarked = widget.students.isNotEmpty && widget.students.every((s) => _isAlreadyMarked(s.id));
    
    final filteredStudents = widget.students.where((student) {
      if (_filter == 'All') return true;
      final status = _attendanceState[student.id] ?? AttendanceStatus.present;
      if (_filter == 'Present') return status == AttendanceStatus.present;
      if (_filter == 'Absent') return status == AttendanceStatus.absent;
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mark Attendance'),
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
                ),
                if (allMarked)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF388E3C).withOpacity(0.1),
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
                    if (!allMarked && _filter == 'All')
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
                                  color: isPresent ? Colors.white : const Color(0xFFFFEBEE),
                                  child: ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor: isPresent ? const Color(0xFFE8F5E9) : const Color(0xFFFFCDD2),
                                      child: Text(
                                        student.rollNo.isNotEmpty ? student.rollNo.substring(student.rollNo.length - 2) : '?',
                                        style: TextStyle(
                                          color: isPresent ? const Color(0xFF388E3C) : const Color(0xFFD32F2F),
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
                                    trailing: Switch(
                                      value: isPresent,
                                      onChanged: isMarked ? (val) => _handleAlreadyMarked() : (val) => _toggleAttendance(student.id),
                                      activeColor: isMarked ? Colors.grey : const Color(0xFF388E3C),
                                      inactiveThumbColor: isMarked ? Colors.grey : const Color(0xFFD32F2F),
                                    ),
                                    onTap: () => _toggleAttendance(student.id),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
      bottomNavigationBar: _isLoading || widget.students.isEmpty || allMarked
          ? null
          : Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))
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
                        : const Text('Save Unmarked'),
                  ),
                ),
              ),
            ),
    );
  }
}
