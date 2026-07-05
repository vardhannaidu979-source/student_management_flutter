import 'package:flutter/material.dart';
import 'package:excel/excel.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../services/firestore_service.dart';
import '../../models/student.dart';
import '../../models/marks_record.dart';
import '../../models/section.dart';

class RanksTab extends StatefulWidget {
  const RanksTab({super.key});

  @override
  State<RanksTab> createState() => _RanksTabState();
}

class _RanksTabState extends State<RanksTab> {
  final FirestoreService _firestoreService = FirestoreService();

  Future<void> _exportRanksToExcel(List<Map<String, dynamic>> ranks) async {
    try {
      var excel = Excel.createExcel();
      Sheet sheetObject = excel['Sheet1'];

      // Create header
      List<CellValue> header = [
        TextCellValue('Rank'),
        TextCellValue('Roll Number'),
        TextCellValue('Name'),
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

        List<CellValue> row = [
          TextCellValue('${i + 1}'),
          TextCellValue(student.rollNo),
          TextCellValue(student.name),
          TextCellValue(sectionName),
          TextCellValue(totalTests.toString()),
          TextCellValue('${avg.toStringAsFixed(2)}%'),
        ];
        sheetObject.appendRow(row);
      }

      var fileBytes = excel.save();

      final directory = await getTemporaryDirectory();
      final path = '${directory.path}/student_ranks.xlsx';
      final file = File(path);
      await file.writeAsBytes(fileBytes!);

      await Share.shareXFiles([XFile(path)], text: 'Student Global Ranks');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Export failed: $e')));
      }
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
                  
                  if (studentMarks.isEmpty) continue; // Skip students with no tests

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
                  });
                }

                ranks.sort((a, b) {
                  num aAvg = a['averagePercentage'] ?? 0;
                  num bAvg = b['averagePercentage'] ?? 0;
                  return bAvg.compareTo(aAvg);
                });

                if (ranks.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.leaderboard_outlined, size: 64, color: Colors.grey[400]),
                        const SizedBox(height: 16),
                        Text(
                          'No ranks available yet',
                          style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Add marks for students to see them here.',
                          style: TextStyle(color: Colors.grey[500]),
                        ),
                      ],
                    ),
                  );
                }

                return Scaffold(
                  backgroundColor: Colors.transparent,
                  floatingActionButton: FloatingActionButton.extended(
                    onPressed: () => _exportRanksToExcel(ranks),
                    icon: const Icon(Icons.download),
                    label: const Text('Export XL'),
                  ),
                  body: ListView.builder(
                  padding: const EdgeInsets.all(16.0),
                  itemCount: ranks.length,
                  itemBuilder: (context, index) {
                    final data = ranks[index];
                    final Student student = data['student'];
                    final String sectionName = data['sectionName'];
                    final num avg = data['averagePercentage'];
                    final int totalTests = data['totalTests'];

                    Widget rankIcon;
                    if (index == 0) {
                      rankIcon = const Icon(Icons.emoji_events, color: Colors.amber, size: 32);
                    } else if (index == 1) {
                      rankIcon = const Icon(Icons.emoji_events, color: Colors.grey, size: 32);
                    } else if (index == 2) {
                      rankIcon = const Icon(Icons.emoji_events, color: Colors.brown, size: 32);
                    } else {
                      rankIcon = CircleAvatar(
                        radius: 16,
                        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                        child: Text(
                          '${index + 1}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onPrimaryContainer,
                          ),
                        ),
                      );
                    }

                    return Card(
                      elevation: index < 3 ? 4 : 1,
                      margin: const EdgeInsets.only(bottom: 12.0),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: index == 0
                            ? const BorderSide(color: Colors.amber, width: 2)
                            : BorderSide.none,
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                        leading: SizedBox(
                          width: 48,
                          child: Center(child: rankIcon),
                        ),
                        title: Text(
                          student.name,
                          style: TextStyle(
                            fontWeight: index < 3 ? FontWeight.bold : FontWeight.normal,
                            fontSize: index < 3 ? 18 : 16,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Text('Class: $sectionName | Roll No: ${student.rollNo}'),
                            Text('$totalTests tests taken', style: const TextStyle(fontSize: 12)),
                          ],
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${avg.toStringAsFixed(1)}%',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                            const Text('Average', style: TextStyle(fontSize: 10)),
                          ],
                        ),
                      ),
                    );
                  },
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
