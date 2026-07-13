import 'package:flutter/material.dart';
import '../../models/student.dart';
import '../../services/firestore_service.dart';
import '../student/student_profile_screen.dart';

class StudentSearchDelegate extends SearchDelegate {
  final FirestoreService firestoreService = FirestoreService();
  List<Student>? allStudents;
  Map<String, String> sectionNames = {};
  Map<String, int> studentRanks = {};
  Map<String, double> studentAverages = {};
  Map<String, int> studentTestsCount = {};

  @override
  String get searchFieldLabel => 'Search by Name or Roll No';

  @override
  List<Widget>? buildActions(BuildContext context) {
    return [
      IconButton(
        icon: const Icon(Icons.clear),
        onPressed: () {
          query = '';
        },
      ),
    ];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () {
        close(context, null);
      },
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    return _buildSearchResults();
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    return _buildSearchResults();
  }

  Widget _buildSearchResults() {
    return FutureBuilder<List<Student>>(
      future: _fetchAllData(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting && allStudents == null) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        
        final q = query.trim().toLowerCase();
        
        List<Student> filtered = allStudents ?? [];
        if (q.isNotEmpty) {
          filtered = filtered.where((s) {
            return s.name.toLowerCase().contains(q) || s.rollNo.toLowerCase().contains(q);
          }).toList();
        }

        if (filtered.isEmpty) {
          return const Center(child: Text('No students found.', style: TextStyle(color: Colors.grey)));
        }

        return ListView.builder(
          itemCount: filtered.length,
          itemBuilder: (context, index) {
            final s = filtered[index];
            final className = sectionNames[s.sectionId] ?? 'Unknown Class';
            final rank = studentRanks[s.id];
            final avg = studentAverages[s.id] ?? 0.0;
            final tests = studentTestsCount[s.id] ?? 0;
            
            return ListTile(
              isThreeLine: true,
              leading: CircleAvatar(
                backgroundColor: const Color(0xFF1976D2).withValues(alpha: 0.1),
                child: Text(
                  s.name.isNotEmpty ? s.name[0].toUpperCase() : '?',
                  style: const TextStyle(color: Color(0xFF1976D2), fontWeight: FontWeight.bold),
                ),
              ),
              title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 2),
                  Text('Roll No: ${s.rollNo} • Class: $className', style: const TextStyle(color: Color(0xFF5E6C84))),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: rank != null && rank <= 3 ? Colors.amber.withValues(alpha: 0.2) : Colors.grey.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(4),
                          border: rank != null && rank <= 3 ? Border.all(color: Colors.amber, width: 1) : null,
                        ),
                        child: Text(
                          rank != null ? 'Rank #$rank' : 'Unranked',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: rank != null && rank <= 3 ? Colors.orange[800] : Colors.grey[700],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        tests > 0 ? '${avg.toStringAsFixed(1)}% avg' : 'No tests yet',
                        style: TextStyle(fontSize: 12, color: Colors.blue[700], fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ],
              ),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => StudentProfileScreen(student: s)),
                );
              },
            );
          },
        );
      },
    );
  }

  Future<List<Student>> _fetchAllData() async {
    if (allStudents != null) return allStudents!;
    
    // fetch all sections to cache names
    final sectionsList = await firestoreService.getAllSectionsOnce();
    for (var sec in sectionsList) {
      sectionNames[sec.id] = sec.name;
    }
    
    // fetch all students
    allStudents = await firestoreService.getAllStudentsOnce();
    final marks = await firestoreService.getAllMarks();
    
    List<Map<String, dynamic>> ranksList = [];

    for (var student in allStudents!) {
      final studentMarks = marks.where((m) => m.studentId == student.id).toList();
      
      studentTestsCount[student.id] = studentMarks.length;

      if (studentMarks.isEmpty) {
        studentAverages[student.id] = 0.0;
        continue;
      }

      double totalObtained = 0.0;
      double totalMax = 0.0;

      for (var mark in studentMarks) {
        totalObtained += mark.marksObtained;
        totalMax += mark.maxMarks;
      }

      double avg = totalMax > 0 ? (totalObtained / totalMax) * 100.0 : 0.0;
      studentAverages[student.id] = avg;
      ranksList.add({
        'id': student.id,
        'avg': avg,
      });
    }

    // Sort by average descending
    ranksList.sort((a, b) => (b['avg'] as double).compareTo(a['avg'] as double));

    // Assign ranks only to students who have taken tests
    for (int i = 0; i < ranksList.length; i++) {
      studentRanks[ranksList[i]['id']] = i + 1;
    }
    
    // sort students alphabetically by default
    allStudents!.sort((a, b) => a.name.compareTo(b.name));
    
    return allStudents!;
  }
}
