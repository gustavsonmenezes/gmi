import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../theme/gmi_theme.dart';
import 'document_storage_service.dart';

class DocumentUploaderWidget extends StatefulWidget {
  const DocumentUploaderWidget({
    super.key,
    required this.folder,
    required this.initialUrl,
    required this.initialFileName,
    required this.onUploaded,
    required this.onRemoved,
    this.onFilePicked,
    this.storageService,
    this.label = 'DOCUMENTAÇÃO / ANEXOS',
  });

  final String folder;
  final String initialUrl;
  final String initialFileName;
  final ValueChanged<DocumentUploadResult> onUploaded;
  final ValueChanged<PlatformFile>? onFilePicked;
  final VoidCallback onRemoved;
  final DocumentStorageService? storageService;
  final String label;

  @override
  State<DocumentUploaderWidget> createState() => _DocumentUploaderWidgetState();
}

class _DocumentUploaderWidgetState extends State<DocumentUploaderWidget> {
  late final DocumentStorageService _storageService;
  bool _isUploading = false;
  String? _currentUrl;
  String? _currentFileName;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _storageService = widget.storageService ?? DocumentStorageService();
    _currentUrl = widget.initialUrl.isNotEmpty ? widget.initialUrl : null;
    _currentFileName = widget.initialFileName.isNotEmpty ? widget.initialFileName : null;
  }

  Future<void> _pickAndUploadFile() async {
    setState(() {
      _errorMessage = null;
    });

    try {
      final selectedFiles = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg'],
      );

      if (selectedFiles.isEmpty) return;

      final file = selectedFiles.first;
      widget.onFilePicked?.call(file);

      setState(() => _isUploading = true);

      final uploadResult = await _storageService.uploadDocument(
        file: file,
        folder: widget.folder,
      );

      setState(() {
        _currentUrl = uploadResult.downloadUrl;
        _currentFileName = uploadResult.fileName;
        _isUploading = false;
      });

      widget.onUploaded(uploadResult);
    } catch (e) {
      setState(() {
        _isUploading = false;
        _errorMessage = 'Erro no envio do documento: $e';
      });
    }
  }

  void _removeFile() {
    setState(() {
      _currentUrl = null;
      _currentFileName = null;
    });
    widget.onRemoved();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = isDark ? GmiColors.darkBorder : GmiColors.lightBorder;

    final hasFile = _currentUrl != null && _currentUrl!.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(height: 8),
        if (_isUploading)
          Container(
            height: 180,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: GmiColors.primaryBlue),
            ),
            child: const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text(
                    'Enviando documento para o Firebase Storage...',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          )
        else if (hasFile)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: GmiColors.success),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: GmiColors.success.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.task_outlined,
                    color: GmiColors.success,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _currentFileName ?? 'Documento Anexado.pdf',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Documento armazenado com segurança no Firebase Storage (GED)',
                        style: TextStyle(color: GmiColors.success, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: GmiColors.danger),
                  onPressed: _removeFile,
                  tooltip: 'Remover Anexo',
                ),
              ],
            ),
          )
        else
          InkWell(
            onTap: _pickAndUploadFile,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              height: 220,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: theme.cardColor.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: borderColor,
                  style: BorderStyle.solid,
                ),
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: GmiColors.primaryBlue.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.upload_file_outlined,
                        color: GmiColors.primaryBlue,
                        size: 32,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Clique para selecionar ou enviar documentos oficiais aqui',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Suporta arquivos PDF, PNG e JPG com armazenamento em nuvem no GED',
                      style: theme.textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (_errorMessage != null) ...[
          const SizedBox(height: 8),
          Text(
            _errorMessage!,
            style: const TextStyle(color: GmiColors.danger, fontSize: 12),
          ),
        ],
      ],
    );
  }
}
