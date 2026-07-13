import 'package:flutter/material.dart';
import 'package:excel/excel.dart' hide Border;
import 'dart:io';
import 'package:path_provider/path_provider.dart';

import '../../services/firestore_service.dart';
import '../../models/student.dart';
import '../../models/marks_record.dart';
import '../../models/section.dart';
import '../student/student_profile_screen.dart';

class RanksTab extends StatefulWidget {
  const RanksTab({super.key});

  @override
  State<RanksTab> createState() => _RanksTabState();
}

enum _RankScope { all, department, year, section }

class _RanksTabState extends State<RanksTab> {
  final FirestoreService _firestoreService = FirestoreService();
  _RankScope _selectedScope = _RankScope.all;
  
  String? _selectedDepartment;
  String? _selectedYear;
  String? _selectedSectionId;

  Future<void> _exportRanksToExcel(List<Map<String, dynamic>> ranks) async {
    try {
      var excel = Excel.createExcel();
      Sheet sheetObject = excel['Sheet1'];

      // Create header
      List<CellValue> header = [
        TextCellValue('Rank'),
        TextCellValue('Roll Number'),
        TextCellValue('Name'),
        TextCellValue('Department'),
        TextCellValue('Year'),
        TextCellValue('Class'),
        TextCellValue('Tests Taken'),
        TextCellValue('Average Percentage'),
      ];
      sheetObject.appendRow(header);
      
      for (int i = 0; i < ranks.length; i++) {
        final data = ranks[i];
        final Student student = data['student'];
        final String sectionName = data['sectionName'];
        final num avg = data['averagePercentage'];
        final int totalTests = data['totalTests'];
        final int rank = data['rank'];

        List<CellValue> row = [
          TextCellValue('$rank'),
          TextCellValue(student.rollNo),
          TextCellValue(student.name),
          TextCellValue(student.department),
          TextCellValue(student.year),
          TextCellValue(sectionName),
          TextCellValue(totalTests.toString()),
          TextCellValue('${avg.toStringAsFixed(2)}%'),
        ];
        sheetObject.appendRow(row);
      }

      var fileBytes = excel.save();

      final directory = await getDownloadsDirectory();
      String path;
      if (directory != null) {
        path = '${directory.path}/student_ranks.xlsx';
      } else {
        final docDir = await getApplicationDocumentsDirectory();
        path = '${docDir.path}/student_ranks.xlsx';
      }
      
      final file = File(path);
      await file.writeAsBytes(fileBytes!);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Exported successfully to $path')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Export failed: $e')));
      }
    }
  }

  void _calculateRanksStandard(List<Map<String, dynamic>> list) {
    list.sort((a, b) {
      num aAvg = a['averagePercentage'] ?? 0;
      num bAvg = b['averagePercentage'] ?? 0;
      return bAvg.compareTo(aAvg);
    });

    int currentRank = 1;
    for (int i = 0; i < list.length; i++) {
      if (i > 0) {
        num prevAvg = list[i - 1]['averagePercentage'] ?? 0;
        num currAvg = list[i]['averagePercentage'] ?? 0;
        if (currAvg < prevAvg) {
          currentRank = i + 1;
        }
      }
      list[i]['rank'] = currentRank;
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Section>>(
      stream: _firestoreService.getAllSectionsStream(),
      builder: (context, sectionsSnapshot) {
        if (sectionsSnapshot.hasError) {
          return Center(child: Text('Error loading classes: ${sectionsSnapshot.error}'));
        }
        if (!sectionsSnapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final sections = sectionsSnapshot.data!;
        final sectionMap = {for (var s in sections) s.id: s.name};

        return StreamBuilder<List<Student>>(
          stream: _firestoreService.getAllStudentsStream(),
          builder: (context, studentsSnapshot) {
            if (studentsSnapshot.hasError) {
              return Center(child: Text('Error loading students: ${studentsSnapshot.error}'));
            }
            if (!studentsSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final students = studentsSnapshot.data!;
            
            // Extract unique departments and years for dropdowns
            final departments = students.map((s) => s.department).where((d) => d.isNotEmpty).toSet().toList()..sort();
            final years = students.map((s) => s.year).where((y) => y.isNotEmpty).toSet().toList()..sort();
            
            // Set defaults if null
            if (_selectedDepartment == null && departments.isNotEmpty) _selectedDepartment = departments.first;
            if (_selectedYear == null && years.isNotEmpty) _selectedYear = years.first;
            if (_selectedSectionId == null && sections.isNotEmpty) _selectedSectionId = sections.first.id;

            return StreamBuilder<List<MarksRecord>>(
              stream: _firestoreService.getAllMarksStream(),
              builder: (context, marksSnapshot) {
                if (marksSnapshot.hasError) {
                  return Center(child: Text('Error loading marks: ${marksSnapshot.error}'));
                }
                if (!marksSnapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final marks = marksSnapshot.data!;
                List<Map<String, dynamic>> ranks = [];

                for (var student in students) {
                  final studentMarks = marks.where((m) => m.studentId == student.id).toList();
                  
                  // Even if no marks, we could rank them at 0%, but let's keep only students with tests or just show 0
                  // Changed: Show all students so we get accurate total counts, those with no tests get 0%
                  double totalObtained = 0.0;
                  double totalMax = 0.0;

                  for (var mark in studentMarks) {
                    totalObtained += mark.marksObtained;
                    totalMax += mark.maxMarks;
                  }

                  double averagePercentage = totalMax > 0 ? (totalObtained / totalMax) * 100.0 : 0.0;

                  ranks.add({
                    'student': student,
                    'sectionName': sectionMap[student.sectionId] ?? 'Unknown Section',
                    'averagePercentage': averagePercentage,
                    'totalTests': studentMarks.length,
                    'totalMarksObtained': totalObtained,
                    'totalMaxMarks': totalMax,
                  });
                }

                List<Map<String, dynamic>> displayedRanks = [];

                switch (_selectedScope) {
                  case _RankScope.department:
                    displayedRanks = ranks.where((r) {
                      final s = r['student'] as Student;
                      return s.department == _selectedDepartment;
                    }).toList();
                    break;
                  case _RankScope.year:
                    displayedRanks = ranks.where((r) {
                      final s = r['student'] as Student;
                      return s.year == _selectedYear;
                    }).toList();
                    break;
                  case _RankScope.section:
                    displayedRanks = ranks.where((r) {
                      final s = r['student'] as Student;
                      return s.sectionId == _selectedSectionId;
                    }).toList();
                    break;
                  case _RankScope.all:
                    displayedRanks = List.from(ranks);
                    break;
                }

                _calculateRanksStandard(displayedRanks);

                return Scaffold(
                  backgroundColor: Colors.transparent,
                  floatingActionButton: FloatingActionButton.extended(
                    onPressed: () => _exportRanksToExcel(displayedRanks),
                    icon: const Icon(Icons.download),
                    label: const Text('Export XL'),
                  ),
                  body: Column(
                    children: [
                      // Filter Options
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        color: Colors.white,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Filter Leaderboard', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            const SizedBox(height: 12),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  ChoiceChip(
                                    label: const Text('All Students'),
                                    selected: _selectedScope == _RankScope.all,
                                    onSelected: (_) => setState(() => _selectedScope = _RankScope.all),
                                  ),
                                  const SizedBox(width: 8),
                                  ChoiceChip(
                                    label: const Text('Department'),
                                    selected: _selectedScope == _RankScope.department,
                                    onSelected: (_) => setState(() => _selectedScope = _RankScope.department),
                                  ),
                                  const SizedBox(width: 8),
                                  ChoiceChip(
                                    label: const Text('Academic Year'),
                                    selected: _selectedScope == _RankScope.year,
                                    onSelected: (_) => setState(() => _selectedScope = _RankScope.year),
                                  ),
                                  const SizedBox(width: 8),
                                  ChoiceChip(
                                    label: const Text('Section'),
                                    selected: _selectedScope == _RankScope.section,
                                    onSelected: (_) => setState(() => _selectedScope = _RankScope.section),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            // Secondary Dropdown depending on selection
                            if (_selectedScope == _RankScope.department && departments.isNotEmpty)
                              DropdownButtonFormField<String>(
                                decoration: const InputDecoration(labelText: 'Select Department', border: OutlineInputBorder()),
                                initialValue: _selectedDepartment,
                                items: departments.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                                onChanged: (val) => setState(() => _selectedDepartment = val),
                              )
                            else if (_selectedScope == _RankScope.year && years.isNotEmpty)
                              DropdownButtonFormField<String>(
                                decoration: const InputDecoration(labelText: 'Select Academic Year', border: OutlineInputBorder()),
                                initialValue: _selectedYear,
                                items: years.map((y) => DropdownMenuItem(value: y, child: Text(y))).toList(),
                                onChanged: (val) => setState(() => _selectedYear = val),
                              )
                            else if (_selectedScope == _RankScope.section && sections.isNotEmpty)
                              DropdownButtonFormField<String>(
                                decoration: const InputDecoration(labelText: 'Select Section', border: OutlineInputBorder()),
                                initialValue: _selectedSectionId,
                                items: sections.map((s) {
                                  String yearPrefix = '';
                                  try {
                                    yearPrefix = students.firstWhere((st) => st.sectionId == s.id && st.year.isNotEmpty).year;
                                    if (yearPrefix.isNotEmpty) yearPrefix = '$yearPrefix Year - ';
                                  } catch (_) {}
                                  return DropdownMenuItem(value: s.id, child: Text('$yearPrefix${s.name}'));
                                }).toList(),
                                onChanged: (val) => setState(() => _selectedSectionId = val),
                              ),
                          ],
                        ),
                      ),
                      
                      // Leaderboard List
                      Expanded(
                        child: displayedRanks.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.leaderboard_outlined, size: 64, color: Colors.grey[400]),
                                  const SizedBox(height: 16),
                                  Text(
                                    'No ranks available in this scope',
                                    style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                                  ),
                                ],
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(16.0),
                              itemCount: displayedRanks.length,
                              itemBuilder: (context, index) {
                                final data = displayedRanks[index];
                                final Student student = data['student'];
                                final String sectionName = data['sectionName'];
                                final num avg = data['averagePercentage'];
                                final num totalMarksObtained = data['totalMarksObtained'];
                                final num totalMaxMarks = data['totalMaxMarks'];
                                final int rank = data['rank'];

                                Widget rankIcon;
                                Color? tileColor;

                                if (rank == 1) {
                                  rankIcon = const Icon(Icons.emoji_events, color: Colors.amber, size: 36);
                                  tileColor = Colors.amber.withValues(alpha: 0.15);
                                } else if (rank == 2) {
                                  rankIcon = Icon(Icons.emoji_events, color: Colors.grey[600], size: 36);
                                  tileColor = Colors.grey[400]?.withValues(alpha: 0.2);
                                } else if (rank == 3) {
                                  rankIcon = Icon(Icons.emoji_events, color: Colors.brown[400], size: 36);
                                  tileColor = Colors.brown[300]?.withValues(alpha: 0.2);
                                } else {
                                  rankIcon = CircleAvatar(
                                    backgroundColor: Colors.grey.shade200,
                                    child: Text('#$rank', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87)),
                                  );
                                  tileColor = Colors.white;
                                }

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  decoration: BoxDecoration(
                                    color: tileColor,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: Colors.grey.shade200),
                                  ),
                                  child: ListTile(
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => StudentProfileScreen(student: student),
                                        ),
                                      );
                                    },
                                    leading: rankIcon,
                                    title: Text(
                                      student.name,
                                      style: TextStyle(fontWeight: rank <= 3 ? FontWeight.bold : FontWeight.w500),
                                    ),
                                    subtitle: Text(
                                      '${student.department.isNotEmpty ? student.department : "Dept"} | ${student.year.isNotEmpty ? student.year : "Year"} | $sectionName\nRoll No: ${student.rollNo}',
                                      style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                                    ),
                                    trailing: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          '${totalMarksObtained.toStringAsFixed(1)} / ${totalMaxMarks.toStringAsFixed(0)}',
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                        ),
                                        Text(
                                          '${avg.toStringAsFixed(1)}%',
                                          style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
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
                );
              },
            );
          },
        );
      },
    );
  }
}
