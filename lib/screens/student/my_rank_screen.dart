import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/student_provider.dart';
import '../../services/firestore_service.dart';
import '../../models/student.dart';
import '../../models/marks_record.dart';

class StudentRankData {
  final Student student;
  final double percentage;
  final double totalMarksObtained;
  final double totalMaxMarks;
  int rank;

  StudentRankData({
    required this.student,
    required this.percentage,
    required this.totalMarksObtained,
    required this.totalMaxMarks,
    this.rank = 0,
  });
}

class MyRankScreen extends StatefulWidget {
  const MyRankScreen({super.key});

  @override
  State<MyRankScreen> createState() => _MyRankScreenState();
}

class _MyRankScreenState extends State<MyRankScreen> {
  bool _isLoading = true;
  String? _error;

  List<StudentRankData> _sectionRankList = [];
  List<StudentRankData> _yearRankList = [];
  List<StudentRankData> _deptRankList = [];

  double _myPercentage = 0;
  double _myTotalMarks = 0;

  @override
  void initState() {
    super.initState();
    _fetchAndCalculateRank();
  }

  Future<void> _fetchAndCalculateRank() async {
    try {
      final studentProvider = Provider.of<StudentProvider>(context, listen: false);
      final myProfile = studentProvider.studentProfile;
      if (myProfile == null) {
        setState(() {
          _error = 'Profile not loaded';
          _isLoading = false;
        });
        return;
      }

      final firestoreService = FirestoreService();
      
      // Fetch all students and all marks concurrently
      final futures = await Future.wait([
        firestoreService.getAllStudentsOnce(),
        firestoreService.getAllMarks(),
      ]);

      final allStudents = futures[0] as List<Student>;
      final allMarks = futures[1] as List<MarksRecord>;

      // Group marks by student ID
      final Map<String, double> studentTotalObtained = {};
      final Map<String, double> studentTotalMax = {};

      for (var mark in allMarks) {
        studentTotalObtained[mark.studentId] = (studentTotalObtained[mark.studentId] ?? 0) + mark.marksObtained;
        studentTotalMax[mark.studentId] = (studentTotalMax[mark.studentId] ?? 0) + mark.maxMarks;
      }

      // Map to StudentRankData
      final Map<String, StudentRankData> rankDataMap = {};
      for (var student in allStudents) {
        final totalObtained = studentTotalObtained[student.id] ?? 0;
        final totalMax = studentTotalMax[student.id] ?? 0;
        final percentage = totalMax > 0 ? (totalObtained / totalMax) * 100 : 0.0;
        rankDataMap[student.id] = StudentRankData(
          student: student,
          percentage: percentage,
          totalMarksObtained: totalObtained,
          totalMaxMarks: totalMax,
        );
      }

      // My Data
      final myData = rankDataMap[myProfile.id];
      _myPercentage = myData?.percentage ?? 0.0;
      _myTotalMarks = myData?.totalMarksObtained ?? 0.0;

      // Filter and Calculate Section Rank
      final sectionStudents = allStudents.where((s) => s.sectionId == myProfile.sectionId).toList();
      _sectionRankList = _calculateRankList(sectionStudents, rankDataMap);

      // Filter and Calculate Year Rank
      final yearStudents = allStudents.where((s) => s.year == myProfile.year).toList();
      _yearRankList = _calculateRankList(yearStudents, rankDataMap);

      // Filter and Calculate Department Rank
      final deptStudents = allStudents.where((s) => s.department == myProfile.department).toList();
      _deptRankList = _calculateRankList(deptStudents, rankDataMap);

      setState(() {
        _isLoading = false;
      });

    } catch (e) {
      setState(() {
        _error = 'Failed to calculate rank: $e';
        _isLoading = false;
      });
    }
  }

  List<StudentRankData> _calculateRankList(List<Student> group, Map<String, StudentRankData> rankDataMap) {
    // Convert to list of StudentRankData
    List<StudentRankData> list = group.map((s) => rankDataMap[s.id]!).toList();
    
    // Sort by percentage descending
    list.sort((a, b) => b.percentage.compareTo(a.percentage));

    int currentRank = 1;
    for (int i = 0; i < list.length; i++) {
      if (i > 0) {
        final prevPercentage = list[i-1].percentage;
        final currPercentage = list[i].percentage;
        if (currPercentage < prevPercentage) {
          currentRank = i + 1;
        }
      }
      list[i].rank = currentRank;
    }
    return list;
  }

  Widget _buildRankCard({
    required String title,
    required String subtitle,
    required int rank,
    required int totalStudents,
    required Color color,
    required IconData icon,
  }) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: const EdgeInsets.only(bottom: 16),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [color.withValues(alpha: 0.8), color],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        padding: const EdgeInsets.all(20.0),
        child: Row(
          children: [
            CircleAvatar(
              radius: 30,
              backgroundColor: Colors.white.withValues(alpha: 0.2),
              child: Icon(icon, color: Colors.white, size: 32),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Total Students: $totalStudents',
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                ],
              ),
            ),
            Column(
              children: [
                const Text(
                  'Your Rank',
                  style: TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.w500),
                ),
                Text(
                  rank > 0 ? '#$rank' : '-',
                  style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget _buildLeaderboardTile(StudentRankData data, String myId) {
    bool isMe = data.student.id == myId;
    Color? tileColor;
    Widget leadingWidget;
    
    // Top 3 Trophies
    if (data.rank == 1) {
      tileColor = Colors.amber.withValues(alpha: 0.15);
      leadingWidget = const Icon(Icons.emoji_events, color: Colors.amber, size: 36);
    } else if (data.rank == 2) {
      tileColor = Colors.grey[400]?.withValues(alpha: 0.2);
      leadingWidget = Icon(Icons.emoji_events, color: Colors.grey[600], size: 36);
    } else if (data.rank == 3) {
      tileColor = Colors.brown[300]?.withValues(alpha: 0.2);
      leadingWidget = Icon(Icons.emoji_events, color: Colors.brown[400], size: 36);
    } else {
      leadingWidget = CircleAvatar(
        backgroundColor: Colors.grey.shade200,
        child: Text('#${data.rank}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87)),
      );
    }

    if (isMe) {
      tileColor = const Color(0xFF1976D2).withValues(alpha: 0.1);
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: tileColor ?? Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: isMe ? Border.all(color: const Color(0xFF1976D2), width: 1.5) : Border.all(color: Colors.grey.shade200),
      ),
      child: ListTile(
        leading: leadingWidget,
        title: Text(
          data.student.name,
          style: TextStyle(fontWeight: isMe ? FontWeight.bold : FontWeight.w500),
        ),
        subtitle: Text(
          data.student.rollNo,
          style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${data.totalMarksObtained.toStringAsFixed(1)} / ${data.totalMaxMarks.toStringAsFixed(0)}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            Text(
              '${data.percentage.toStringAsFixed(1)}%',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabView(List<StudentRankData> list, String myId, {required String title, required String subtitle, required Color color, required IconData icon}) {
    int myRank = list.firstWhere((element) => element.student.id == myId, orElse: () => StudentRankData(student: Student(id: '', rollNo: '', rollNoNormalized: '', name: '', sectionId: '', phoneNo: '', createdAt: DateTime.now(), updatedAt: DateTime.now()), percentage: 0, totalMarksObtained: 0, totalMaxMarks: 0, rank: 0)).rank;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: _buildRankCard(
            title: title,
            subtitle: subtitle,
            rank: myRank,
            totalStudents: list.length,
            color: color,
            icon: icon,
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text('Leaderboard', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: list.length,
            itemBuilder: (context, index) {
              return _buildLeaderboardTile(list[index], myId);
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final studentProvider = Provider.of<StudentProvider>(context);
    final profile = studentProvider.studentProfile;
    final sectionName = studentProvider.sectionName ?? profile?.sectionId ?? '';

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('My Rank'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Section'),
              Tab(text: 'Academic Year'),
              Tab(text: 'Department'),
            ],
          ),
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(child: Text(_error!, style: const TextStyle(color: Colors.red)))
                : TabBarView(
                    children: [
                      _buildTabView(
                        _sectionRankList,
                        profile!.id,
                        title: 'Section Rank',
                        subtitle: 'Section: $sectionName',
                        color: const Color(0xFF43A047),
                        icon: Icons.group,
                      ),
                      _buildTabView(
                        _yearRankList,
                        profile.id,
                        title: 'Academic Year Rank',
                        subtitle: '${profile.year.isNotEmpty ? profile.year : "Unknown"} Academic Year',
                        color: const Color(0xFF1E88E5),
                        icon: Icons.school,
                      ),
                      _buildTabView(
                        _deptRankList,
                        profile.id,
                        title: 'Department Rank',
                        subtitle: 'Dept: ${profile.department.isNotEmpty ? profile.department : "Unknown"}',
                        color: const Color(0xFF8E24AA),
                        icon: Icons.business,
                      ),
                    ],
                  ),
      ),
    );
  }
}
