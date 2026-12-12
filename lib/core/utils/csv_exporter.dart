import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';

class CsvExporter {
  static Future<bool> exportCsv({
    required String fileName,
    required List<String> headers,
    required List<List<dynamic>> rows,
  }) async {
    final buffer = StringBuffer();

    // 1. Linha de cabeçalho
    buffer.writeln(headers.map(_escapeCsvField).join(';'));

    // 2. Linhas de dados
    for (final row in rows) {
      buffer.writeln(row.map(_escapeCsvField).join(';'));
    }

    final csvString = buffer.toString();
    final String contentWithBom = csvString;

    // UTF-8 BOM: 0xEF, 0xBB, 0xBF
    final List<int> bomBytes = [0xEF, 0xBB, 0xBF];
    final List<int> encodedBytes = utf8.encode(contentWithBom);
    final Uint8List fullBytes = Uint8List.fromList([...bomBytes, ...encodedBytes]);

    final safeFileName = fileName.endsWith('.csv') ? fileName : '$fileName.csv';

    try {
      final uri = await FilePicker.saveFile(
        fileName: safeFileName,
        bytes: fullBytes,
        mimeType: 'text/csv',
      );
      return uri != null;
    } catch (_) {
      return false;
    }
  }

  static String _escapeCsvField(dynamic rawValue) {
    if (rawValue == null) return '""';
    final str = rawValue.toString();
    if (str.contains(';') || str.contains('"') || str.contains('\n') || str.contains('\r')) {
      final escaped = str.replaceAll('"', '""');
      return '"$escaped"';
    }
    return '"$str"';
  }
}
