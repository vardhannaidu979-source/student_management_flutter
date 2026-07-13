// lib/screens/section/bulk_import_sheet.dart

import 'package:flutter/material.dart';
import 'package:file_selector/file_selector.dart';
import 'package:excel/excel.dart' hide Border;
import 'package:csv/csv.dart';
import '../../models/section.dart';
import '../../models/student.dart';
import '../../services/firestore_service.dart';
import '../../utils/validators.dart';
import 'package:provider/provider.dart';
import '../../providers/admin_provider.dart';

class BulkImportSheet extends StatefulWidget {
  final Section section;
  final VoidCallback onComplete;

  const BulkImportSheet({
    super.key,
    required this.section,
    required this.onComplete,
  });

  @override
  State<BulkImportSheet> createState() => _BulkImportSheetState();
}

class _BulkImportSheetState extends State<BulkImportSheet> {
  final FirestoreService _firestoreService = FirestoreService();

  int _currentStep = 0;

  // File data
  String? _fileName;
  List<List<dynamic>> _allRows = [];
  List<List<dynamic>> _excelRows = [];
  List<String> _headers = [];
  bool _hasHeaders = true;

  // Mappings
  String? _nameColumn;
  String? _rollNoColumn;
  String? _phoneColumn;
  String? _passwordColumn;
  String? _yearColumn;
  String? _departmentColumn;

  // Validation Results
  List<Student> _validStudents = [];
  List<Map<String, String>> _skippedRows = [];

  bool _isLoading = false;

  Future<void> _pickFile() async {
    const XTypeGroup documentTypeGroup = XTypeGroup(
      label: 'Spreadsheet files',
      extensions: <String>['xlsx', 'xls', 'csv'],
    );

    final XFile? file = await openFile(
      acceptedTypeGroups: <XTypeGroup>[documentTypeGroup],
    );

    if (file == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      List<List<dynamic>> rows = [];
      final bytes = await file.readAsBytes();
      final ext = file.name.split('.').last.toLowerCase();

      if (ext == 'csv') {
        final content = await file.readAsString();
        rows = const CsvToListConverter().convert(content);
      } else {
        final excel = Excel.decodeBytes(bytes);

        if (excel.tables.isEmpty) {
          throw Exception("No sheets found in Excel file.");
        }

        final sheetName = excel.tables.keys.first;
        final table = excel.tables[sheetName];

        if (table == null || table.rows.isEmpty) {
          throw Exception("Sheet is empty.");
        }

        for (var row in table.rows) {
          rows.add(
            row.map((cell) => cell?.value?.toString().trim() ?? '').toList(),
          );
        }
      }

      setState(() {
        _fileName = file.name;
        _allRows = rows;
        _updateHeadersAndRows();
        _currentStep = 1; // Move to mapping step
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error reading file: $e')));
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _updateHeadersAndRows() {
    if (_allRows.isEmpty) return;

    if (_hasHeaders) {
      _headers = _allRows.first.map((e) => e.toString()).toList();
      _excelRows = _allRows.length > 1 ? _allRows.sublist(1) : [];
    } else {
      _headers = List.generate(_allRows.first.length, (i) => 'Column ${i + 1}');
      _excelRows = _allRows;
    }

    _nameColumn = null;
    _rollNoColumn = null;
    _phoneColumn = null;

    if (_hasHeaders) {
      for (var h in _headers) {
        final hLower = h.toLowerCase();
        if (hLower.contains('name')) {
          _nameColumn ??= h;
        }
        if (hLower.contains('roll') || hLower.contains('id')) {
          _rollNoColumn ??= h;
        }
        if (hLower.contains('phone') || hLower.contains('mobile')) {
          _phoneColumn ??= h;
        }
        if (hLower.contains('password') || hLower.contains('pass')) {
          _passwordColumn ??= h;
        }
        if (hLower.contains('year')) {
          _yearColumn ??= h;
        }
        if (hLower.contains('department') || hLower.contains('branch')) {
          _departmentColumn ??= h;
        }
      }
    }
  }

  void _validateAndPreview() async {
    if (_nameColumn == null || _rollNoColumn == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Name and Roll No mappings are mandatory.'),
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final nameIndex = _headers.indexOf(_nameColumn!);
    final rollIndex = _headers.indexOf(_rollNoColumn!);
    final phoneIndex = _phoneColumn != null
        ? _headers.indexOf(_phoneColumn!)
        : -1;
    final passwordIndex = _passwordColumn != null
        ? _headers.indexOf(_passwordColumn!)
        : -1;
    final yearIndex = _yearColumn != null
        ? _headers.indexOf(_yearColumn!)
        : -1;
    final deptIndex = _departmentColumn != null
        ? _headers.indexOf(_departmentColumn!)
        : -1;

    List<Student> valid = [];
    List<Map<String, String>> skipped = [];

    // Fetch existing students in the section to check for duplicates
    final existingStudents = await _firestoreService.getStudentsOnceForSection(
      widget.section.id,
    );
    final existingNormRolls = existingStudents
        .map((e) => e.rollNoNormalized)
        .toSet();
    final newNormRollsThisBatch = <String>{};

    for (var i = 0; i < _excelRows.length; i++) {
      final row = _excelRows[i];
      final rawName = row.length > nameIndex ? row[nameIndex] : '';
      final rawRoll = row.length > rollIndex ? row[rollIndex] : '';
      final rawPhone = (phoneIndex >= 0 && row.length > phoneIndex)
          ? row[phoneIndex]
          : '';
      final rawPassword = (passwordIndex >= 0 && row.length > passwordIndex)
          ? row[passwordIndex]
          : '';
      final rawYear = (yearIndex >= 0 && row.length > yearIndex)
          ? row[yearIndex]
          : '';
      final rawDept = (deptIndex >= 0 && row.length > deptIndex)
          ? row[deptIndex]
          : '';

      if (rawName.isEmpty && rawRoll.isEmpty) {
        continue; // skip entirely empty rows
      }

      // 1. Format Validations
      final nameError = Validators.validateName(rawName);
      if (nameError != null) {
        skipped.add({
          'row': (i + 2).toString(),
          'name': rawName,
          'reason': 'Invalid Name: $nameError',
        });
        continue;
      }

      final rollError = Validators.validateRollNumber(rawRoll);
      if (rollError != null) {
        skipped.add({
          'row': (i + 2).toString(),
          'name': rawName,
          'reason': 'Invalid Roll No: $rollError',
        });
        continue;
      }

      String cleanedPhone = '';
      if (rawPhone.isNotEmpty) {
        final phoneError = Validators.validatePhone(rawPhone);
        if (phoneError != null) {
          skipped.add({
            'row': (i + 2).toString(),
            'name': rawName,
            'reason': 'Invalid Phone: $phoneError',
          });
          continue;
        }
        cleanedPhone = rawPhone
            .replaceAll(RegExp(r'^\+?91'), '')
            .replaceAll(RegExp(r'[\s\-]'), '');
      }

      // 2. Duplicate Checks
      final normRoll = Validators.normalizeRollNumber(rawRoll);
      if (existingNormRolls.contains(normRoll)) {
        skipped.add({
          'row': (i + 2).toString(),
          'name': rawName,
          'reason': 'Duplicate Roll No (Already in section)',
        });
        continue;
      }
      if (newNormRollsThisBatch.contains(normRoll)) {
        skipped.add({
          'row': (i + 2).toString(),
          'name': rawName,
          'reason': 'Duplicate Roll No (Repeated in file)',
        });
        continue;
      }

      // Password validation
      String finalPassword = rawPassword.trim();
      if (finalPassword.isEmpty) {
        finalPassword = rawRoll.trim().toLowerCase(); // Default password
      }
      if (finalPassword.length < 6) {
        skipped.add({
          'row': (i + 2).toString(),
          'name': rawName,
          'reason': 'Invalid Password: Must be at least 6 characters',
        });
        continue;
      }

      // All passed
      newNormRollsThisBatch.add(normRoll);
      valid.add(
        Student(
          id: '',
          rollNo: rawRoll.trim(),
          rollNoNormalized: normRoll,
          name: rawName.trim(),
          sectionId: widget.section.id,
          phoneNo: cleanedPhone,
          department: rawDept.trim(),
          year: rawYear.trim(),
          plainPassword: finalPassword,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      );
    }

    setState(() {
      _validStudents = valid;
      _skippedRows = skipped;
      _currentStep = 2; // Move to preview
      _isLoading = false;
    });
  }

  Future<void> _commitImport() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final adminProvider = Provider.of<AdminProvider>(context, listen: false);
      await adminProvider.addStudentsBulk(_validStudents);
      
      if (mounted) {
        setState(() {
          _currentStep = 3; // Summary step
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error importing students: $e')));
      }
    }
  }

  Widget _buildStep0() {
    return Column(
      children: [
        const Icon(Icons.upload_file, size: 80, color: Color(0xFF1976D2)),
        const SizedBox(height: 16),
        const Text(
          'Upload Excel File',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text(
          'Select an .xlsx or .xls file containing your student roster.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Color(0xFF5E6C84)),
        ),
        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: _isLoading ? null : _pickFile,
          child: _isLoading
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : const Text('Select File'),
        ),
      ],
    );
  }

  Widget _buildStep1() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Map Columns',
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          'File: $_fileName',
          style: const TextStyle(color: Color(0xFF5E6C84)),
        ),
        const SizedBox(height: 16),
        CheckboxListTile(
          title: const Text('First row contains column names (headers)'),
          value: _hasHeaders,
          onChanged: (val) {
            if (val != null) {
              setState(() {
                _hasHeaders = val;
                _updateHeadersAndRows();
              });
            }
          },
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
        ),
        const SizedBox(height: 16),

        _buildDropdown(
          'Student Name (Required)',
          _nameColumn,
          (val) => setState(() => _nameColumn = val),
        ),
        const SizedBox(height: 16),
        _buildDropdown(
          'Roll Number (Required)',
          _rollNoColumn,
          (val) => setState(() => _rollNoColumn = val),
        ),
        const SizedBox(height: 16),
        _buildDropdown(
          'Phone Number (Optional)',
          _phoneColumn,
          (val) => setState(() => _phoneColumn = val),
        ),
        const SizedBox(height: 16),
        _buildDropdown(
          'Year (Optional)',
          _yearColumn,
          (val) => setState(() => _yearColumn = val),
        ),
        const SizedBox(height: 16),
        _buildDropdown(
          'Department/Branch (Optional)',
          _departmentColumn,
          (val) => setState(() => _departmentColumn = val),
        ),
        const SizedBox(height: 16),
        _buildDropdown(
          'Password (Optional - Defaults to Roll No)',
          _passwordColumn,
          (val) => setState(() => _passwordColumn = val),
        ),

        const SizedBox(height: 32),
        ElevatedButton(
          onPressed: _isLoading ? null : _validateAndPreview,
          child: _isLoading
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : const Text('Validate Data'),
        ),
      ],
    );
  }

  Widget _buildDropdown(
    String label,
    String? currentValue,
    ValueChanged<String?> onChanged,
  ) {
    return DropdownButtonFormField<String>(
      decoration: InputDecoration(labelText: label),
      initialValue: currentValue,
      items: [
        const DropdownMenuItem(
          value: null,
          child: Text('--- Select Column ---'),
        ),
        ..._headers.map((h) => DropdownMenuItem(value: h, child: Text(h))),
      ],
      onChanged: onChanged,
    );
  }

  Widget _buildStep2() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Preview & Commit',
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 24),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _StatCard(
              title: 'Valid',
              count: _validStudents.length,
              color: const Color(0xFF388E3C),
            ),
            _StatCard(
              title: 'Skipped',
              count: _skippedRows.length,
              color: const Color(0xFFD32F2F),
            ),
          ],
        ),
        const SizedBox(height: 24),

        if (_skippedRows.isNotEmpty) ...[
          const Text(
            'Issues Found:',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Container(
            height: 150,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(8),
            ),
            child: ListView.builder(
              itemCount: _skippedRows.length,
              itemBuilder: (context, index) {
                final skip = _skippedRows[index];
                return ListTile(
                  dense: true,
                  leading: const Icon(
                    Icons.warning_amber_rounded,
                    color: Color(0xFFF57C00),
                    size: 20,
                  ),
                  title: Text('Row ${skip['row']}: ${skip['name']}'),
                  subtitle: Text(skip['reason']!),
                );
              },
            ),
          ),
          const SizedBox(height: 24),
        ],

        ElevatedButton(
          onPressed: (_validStudents.isEmpty || _isLoading)
              ? null
              : _commitImport,
          child: _isLoading
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : Text('Import ${_validStudents.length} Students'),
        ),
      ],
    );
  }

  Widget _buildStep3() {
    return Column(
      children: [
        const Icon(
          Icons.check_circle_outline,
          size: 80,
          color: Color(0xFF388E3C),
        ),
        const SizedBox(height: 16),
        const Text(
          'Import Complete',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          'Successfully added ${_validStudents.length} students.',
          style: const TextStyle(color: Color(0xFF5E6C84)),
        ),
        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: () {
            widget.onComplete();
            Navigator.pop(context);
          },
          child: const Text('Done'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget content;
    switch (_currentStep) {
      case 0:
        content = _buildStep0();
        break;
      case 1:
        content = _buildStep1();
        break;
      case 2:
        content = _buildStep2();
        break;
      case 3:
        content = _buildStep3();
        break;
      default:
        content = const SizedBox();
    }

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 24,
        right: 24,
        top: 32,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [content, const SizedBox(height: 32)],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final int count;
  final Color color;

  const _StatCard({
    required this.title,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Text(
            '$count',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
