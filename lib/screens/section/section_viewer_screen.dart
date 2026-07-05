// lib/screens/section/section_viewer_screen.dart

import 'package:flutter/material.dart';
import 'package:excel/excel.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../models/section.dart';
import '../../services/firestore_service.dart';
import 'bulk_import_sheet.dart';
import 'section_students_tab.dart';
import 'section_tests_tab.dart';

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
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No students to export.')));
        return;
      }

      // Fetch all marks for the section
      final allMarks = await _firestoreService.getAllMarksForSection(widget.section.id);
      
      // Get unique test labels in order
      final testLabels = allMarks.map((m) => m.assessmentLabel).toSet().toList();
      testLabels.sort();

      var excel = Excel.createExcel();
      Sheet sheetObject = excel['Sheet1'];

      // Create header
      List<CellValue> header = [
        TextCellValue('Roll Number'),
        TextCellValue('Name'),
      ];
      for (var label in testLabels) {
        header.add(TextCellValue(label));
      }
      sheetObject.appendRow(header);
      
      for (var s in students) {
         List<CellValue> row = [
           TextCellValue(s.rollNo),
           TextCellValue(s.name),
         ];
         for (var label in testLabels) {
           // Find mark for this student and test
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

      final directory = await getTemporaryDirectory();
      final path = '${directory.path}/marks_${widget.section.name.replaceAll(' ', '_')}.xlsx';
      final file = File(path);
      await file.writeAsBytes(fileBytes!);

      await Share.shareXFiles([XFile(path)], text: 'Marks for ${widget.section.name}');
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Export failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: widget.initialIndex,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.section.name),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Students'),
              Tab(text: 'Test Marks'),
            ],
          ),
          actions: [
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
          ],
        ),
      ),
    );
  }
}
