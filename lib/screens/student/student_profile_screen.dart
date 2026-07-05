import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../models/student.dart';
import '../../models/section.dart';
import '../../models/attendance_record.dart';
import '../../models/marks_record.dart';
import '../../services/firestore_service.dart';

class StudentProfileScreen extends StatefulWidget {
  final Student student;

  const StudentProfileScreen({super.key, required this.student});

  @override
  State<StudentProfileScreen> createState() => _StudentProfileScreenState();
}

class _StudentProfileScreenState extends State<StudentProfileScreen> {
  final FirestoreService _firestoreService = FirestoreService();

  Widget _buildAttendanceChart(List<AttendanceRecord> records) {
    if (records.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24.0),
          child: Text('No attendance records found.'),
        ),
      );
    }

    int presentCount = records.where((r) => r.status == AttendanceStatus.present).length;
    int absentCount = records.length - presentCount;

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _StatIndicator(label: 'Total Days', value: '${records.length}'),
              _StatIndicator(label: 'Present', value: '$presentCount', color: const Color(0xFF388E3C)),
              _StatIndicator(label: 'Absent', value: '$absentCount', color: const Color(0xFFD32F2F)),
              _StatIndicator(
                label: 'Percentage',
                value: '${((presentCount / records.length) * 100).toStringAsFixed(1)}%',
                color: const Color(0xFF1976D2),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 200,
            child: PieChart(
              PieChartData(
                sectionsSpace: 2,
                centerSpaceRadius: 40,
                sections: [
                  PieChartSectionData(
                    color: const Color(0xFF388E3C),
                    value: presentCount.toDouble(),
                    title: 'Present',
                    radius: 50,
                    titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  if (absentCount > 0)
                    PieChartSectionData(
                      color: const Color(0xFFD32F2F),
                      value: absentCount.toDouble(),
                      title: 'Absent',
                      radius: 50,
                      titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMarksChart(List<MarksRecord> records) {
    if (records.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24.0),
          child: Text('No marks records found.'),
        ),
      );
    }

    List<FlSpot> spots = [];

    
    for (int i = 0; i < records.length; i++) {
      final record = records[i];
      double percentage = (record.marksObtained / record.maxMarks) * 100;
      spots.add(FlSpot(i.toDouble(), percentage));
    }

    return Padding(
      padding: const EdgeInsets.only(top: 32.0, bottom: 16.0, left: 16.0, right: 24.0),
      child: SizedBox(
        height: 250,
        child: LineChart(
          LineChartData(
            gridData: const FlGridData(show: true, drawVerticalLine: false),
            titlesData: FlTitlesData(
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 30,
                  getTitlesWidget: (value, meta) {
                    final index = value.toInt();
                    if (index >= 0 && index < records.length) {
                      final date = records[index].assessmentDate;
                      return Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: Text(DateFormat('M/d').format(date), style: const TextStyle(fontSize: 10)),
                      );
                    }
                    return const Text('');
                  },
                ),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 40,
                  getTitlesWidget: (value, meta) => Text('${value.toInt()}%', style: const TextStyle(fontSize: 10)),
                ),
              ),
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            ),
            borderData: FlBorderData(show: false),
            minX: 0,
            maxX: (records.length - 1).toDouble(),
            minY: 0,
            maxY: 100,
            lineBarsData: [
              LineChartBarData(
                spots: spots,
                isCurved: true,
                color: const Color(0xFF1976D2),
                barWidth: 3,
                isStrokeCapRound: true,
                dotData: const FlDotData(show: true),
                belowBarData: BarAreaData(
                  show: true,
                  color: const Color(0xFF1976D2).withOpacity(0.1),
                ),
              ),
            ],
            lineTouchData: LineTouchData(
              touchTooltipData: LineTouchTooltipData(
                getTooltipItems: (touchedSpots) {
                  return touchedSpots.map((spot) {
                    final record = records[spot.x.toInt()];
                    return LineTooltipItem(
                      '${record.assessmentLabel}\n${record.marksObtained}/${record.maxMarks}',
                      const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                    );
                  }).toList();
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Student Profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            tooltip: 'Export Report',
            onPressed: () {
              // TODO: Export Individual Report
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Profile Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: const Color(0xFF1976D2).withOpacity(0.1),
                      child: Text(
                        widget.student.name.isNotEmpty ? widget.student.name[0].toUpperCase() : '?',
                        style: const TextStyle(fontSize: 32, color: Color(0xFF1976D2), fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      widget.student.name,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    FutureBuilder<Section?>(
                      future: _firestoreService.getSectionById(widget.student.sectionId),
                      builder: (context, snapshot) {
                        final className = snapshot.hasData ? snapshot.data!.name : 'Loading Class...';
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1976D2).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            'Class: $className',
                            style: const TextStyle(color: Color(0xFF1976D2), fontWeight: FontWeight.bold),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.badge_outlined, size: 16, color: Color(0xFF5E6C84)),
                        const SizedBox(width: 4),
                        Text(widget.student.rollNo, style: const TextStyle(color: Color(0xFF5E6C84), fontSize: 16)),
                        const SizedBox(width: 16),
                        const Icon(Icons.phone_outlined, size: 16, color: Color(0xFF5E6C84)),
                        const SizedBox(width: 4),
                        Text(widget.student.phoneNo, style: const TextStyle(color: Color(0xFF5E6C84), fontSize: 16)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Added: ${DateFormat('MMM d, yyyy').format(widget.student.createdAt)}',
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Attendance History
            Text('Attendance History', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Card(
              child: StreamBuilder<List<AttendanceRecord>>(
                stream: _firestoreService.getAttendanceHistoryForStudent(widget.student.id),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.all(24.0),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (snapshot.hasError) {
                    return const Padding(
                      padding: EdgeInsets.all(24.0),
                      child: Center(child: Text('Error loading attendance.\nRequires composite index.', textAlign: TextAlign.center)),
                    );
                  }
                  return _buildAttendanceChart(snapshot.data ?? []);
                },
              ),
            ),

            const SizedBox(height: 24),
            // Marks History
            Text('Marks History', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Card(
              child: StreamBuilder<List<MarksRecord>>(
                stream: _firestoreService.getMarksHistoryForStudent(widget.student.id),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.all(24.0),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (snapshot.hasError) {
                    return const Padding(
                      padding: EdgeInsets.all(24.0),
                      child: Center(child: Text('Error loading marks.\nRequires composite index.', textAlign: TextAlign.center)),
                    );
                  }
                  return _buildMarksChart(snapshot.data ?? []);
                },
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _StatIndicator extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;

  const _StatIndicator({required this.label, required this.value, this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color ?? const Color(0xFF1A1A1A))),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF5E6C84))),
      ],
    );
  }
}
