import 'document_launcher.dart';

class CsvExporter {
  static Future<bool> exportCsv({
    required String fileName,
    required List<String> headers,
    required List<List<dynamic>> rows,
  }) async {
    return await DocumentLauncher.downloadCsv(
      fileName: fileName,
      headers: headers,
      rows: rows,
    );
  }
}
