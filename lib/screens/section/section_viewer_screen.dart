// lib/screens/section/section_viewer_screen.dart

import 'package:flutter/material.dart';
import 'package:excel/excel.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';

import '../../models/section.dart';
import '../../models/attendance_record.dart';
import '../../services/firestore_service.dart';
import 'bulk_import_sheet.dart';
import 'section_students_tab.dart';
import 'section_tests_tab.dart';
import 'section_assignments_tab.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';

class SectionViewerScreen extends StatefulWidget {
  final Section section;
  final int initialIndex;

  const SectionViewerScreen({super.key, required this.section, this.initialIndex = 0});

  @override
  State<SectionViewerScreen> createState() => _SectionViewerScreenState();
}

class _SectionViewerScreenState extends State<SectionViewerScreen> {
  final FirestoreService _firestoreService = FirestoreService();

  Future<void> _exportRoster() async {
    try {
      final students = await _firestoreService.getStudentsOnceForSection(widget.section.id);
      if (students.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No students to export.')));
        }
        return;
      }

      // Fetch all marks, attendance, and assignments for the section
      final allMarks = await _firestoreService.getAllMarksForSection(widget.section.id);
      final allAttendance = await _firestoreService.getAllAttendanceForSection(widget.section.id);
      final allAssignments = await _firestoreService.getAllAssignmentsForSection(widget.section.id);
      
      // Get unique test labels in order
      final testLabels = allMarks.map((m) => m.assessmentLabel).toSet().toList();
      testLabels.sort();

      // Get unique attendance dates
      final attendanceDates = allAttendance.map((a) => DateTime(a.date.year, a.date.month, a.date.day)).toSet().toList();
      attendanceDates.sort();
      final dateFormat = DateFormat('dd/MM/yyyy');

      var excel = Excel.createExcel();
      Sheet sheetObject = excel['Sheet1'];

      // Create header
      List<CellValue> header = [
        TextCellValue('Roll Number'),
        TextCellValue('Name'),
        TextCellValue('Attendance %'),
      ];
      for (var date in attendanceDates) {
        header.add(TextCellValue(dateFormat.format(date)));
      }
      header.add(TextCellValue('Assignments Done'));
      for (var label in testLabels) {
        header.add(TextCellValue(label));
      }
      sheetObject.appendRow(header);
      
      for (var s in students) {
         final studentAttendance = allAttendance.where((a) => a.studentId == s.id).toList();
         final presentCount = studentAttendance.where((a) => a.status == AttendanceStatus.present).length;
         final attendancePct = studentAttendance.isEmpty ? 'N/A' : '${(presentCount / studentAttendance.length * 100).toStringAsFixed(1)}%';

         final studentAssignments = allAssignments.where((a) => a.studentId == s.id).toList();
         final completedCount = studentAssignments.where((a) => a.isCompleted).length;
         final assignmentsStr = studentAssignments.isEmpty ? 'N/A' : '$completedCount/${studentAssignments.length}';

         List<CellValue> row = [
           TextCellValue(s.rollNo),
           TextCellValue(s.name),
           TextCellValue(attendancePct),
         ];
         for (var date in attendanceDates) {
           try {
             final attRec = studentAttendance.firstWhere(
               (a) => a.date.year == date.year && a.date.month == date.month && a.date.day == date.day
             );
             row.add(TextCellValue(attRec.status == AttendanceStatus.present ? 'P' : 'A'));
           } catch (_) {
             row.add(TextCellValue('-')); // Not marked
           }
         }
         row.add(TextCellValue(assignmentsStr));
         for (var label in testLabels) {
           try {
             final markRec = allMarks.firstWhere((m) => m.studentId == s.id && m.assessmentLabel == label);
             row.add(TextCellValue(markRec.marksObtained.toString()));
           } catch (_) {
             row.add(TextCellValue('')); // No marks for this test
           }
         }
         sheetObject.appendRow(row);
      }

      var fileBytes = excel.save();

      final directory = await getDownloadsDirectory();
      String path;
      final safeSectionName = widget.section.name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      if (directory != null) {
        path = '${directory.path}/marks_$safeSectionName.xlsx';
      } else {
        final docDir = await getApplicationDocumentsDirectory();
        path = '${docDir.path}/marks_$safeSectionName.xlsx';
      }
      
      final file = File(path);
      await file.writeAsBytes(fileBytes!);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Exported successfully to $path')));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Export failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.read<AuthProvider>().isAdmin;
    return DefaultTabController(
      length: 3,
      initialIndex: widget.initialIndex,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.section.name),
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Color(0xFFF59E0B), // Academic Gold
            indicatorWeight: 3.0,
            tabs: [
              Tab(text: 'Students'),
              Tab(text: 'Test Marks'),
              Tab(text: 'Assignments'),
            ],
          ),
          actions: [
            if (isAdmin)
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
        body: TabBarView(
          children: [
            SectionStudentsTab(section: widget.section),
            SectionTestsTab(section: widget.section),
            SectionAssignmentsTab(section: widget.section),
          ],
        ),
      ),
    );
  }
}
