import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:file_picker/file_picker.dart';

class DocumentLauncher {
  /// Abre qualquer URL pública de PDF/Anexo no navegador ou visualizador nativo
  static Future<bool> openUrl(String url) async {
    final cleanUrl = url.trim();
    if (cleanUrl.isEmpty) return false;

    final uri = Uri.parse(cleanUrl.startsWith('http') ? cleanUrl : 'https://$cleanUrl');
    try {
      if (await canLaunchUrl(uri)) {
        return await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
      } else {
        return await launchUrl(uri);
      }
    } catch (_) {
      return false;
    }
  }

  /// Gerador e baixador de arquivo CSV cross-platform (Web, Desktop, Mobile)
  static Future<bool> downloadCsv({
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
    final List<int> bomBytes = [0xEF, 0xBB, 0xBF]; // UTF-8 BOM para acentuação no Excel
    final List<int> encodedBytes = utf8.encode(csvString);
    final Uint8List fullBytes = Uint8List.fromList([...bomBytes, ...encodedBytes]);

    final safeFileName = fileName.endsWith('.csv') ? fileName : '$fileName.csv';

    if (kIsWeb) {
      // No Web, utiliza Data URI para disparar o download no navegador
      final base64Data = base64Encode(fullBytes);
      final dataUrl = 'data:text/csv;charset=utf-8;base64,$base64Data';
      return await openUrl(dataUrl);
    } else {
      // No Desktop / Mobile, utiliza a caixa de diálogo para salvar arquivo do FilePicker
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
