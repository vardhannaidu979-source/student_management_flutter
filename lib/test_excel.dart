import 'package:excel/excel.dart';
import 'dart:io';

void main() {
  var excel = Excel.createExcel();
  var sheet = excel['Sheet1'];
  sheet.appendRow([TextCellValue('Roll Number'), TextCellValue('Name')]);
  var fileBytes = excel.save();
  File('test.xlsx').writeAsBytesSync(fileBytes!);
  print('Success');
}
