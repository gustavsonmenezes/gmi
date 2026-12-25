import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/services/ocr_document_analyzer_service.dart';
import '../../../core/storage/document_uploader_widget.dart';
import '../../../core/theme/gmi_theme.dart';
import '../../licitacoes/data/licitacoes_repository.dart';
import '../../licitacoes/domain/licitacao.dart';
import '../data/normativos_repository.dart';
import '../domain/normativo.dart';

class NormativoFormPage extends StatefulWidget {
  const NormativoFormPage({
    super.key,
    required this.repository,
    required this.licitacoesRepository,
    required this.currentUser,
    this.existing,
  });

  final NormativosRepository repository;
  final LicitacoesRepository licitacoesRepository;
  final UserProfile currentUser;
  final Normativo? existing;

  @override
  State<NormativoFormPage> createState() => _NormativoFormPageState();
}

class _NormativoFormPageState extends State<NormativoFormPage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _numeroController;
  late final TextEditingController _anoController;
  late final TextEditingController _ementaController;
  late final TextEditingController _autorController;
  late final TextEditingController _observacoesController;
  late final TextEditingController _anexoUrlController;
  late final TextEditingController _anexoNomeController;

  String? _entidadeId;
  String _entidadeNome = '';
  late String _tipo;
  late String _status;

  DateTime? _dataPublicacao;
  DateTime? _dataVigor;

  bool _isSaving = false;
  final _dateFormat = DateFormat('dd/MM/yyyy');

  @override
  void initState() {
    super.initState();
    final item = widget.existing;
    _numeroController = TextEditingController(text: item?.numero ?? '');
    _anoController = TextEditingController(
      text: (item?.ano ?? DateTime.now().year).toString(),
    );
    _ementaController = TextEditingController(text: item?.ementa ?? '');
    _autorController = TextEditingController(text: item?.autor ?? 'Poder Executivo Municipal');
    _observacoesController = TextEditingController(text: item?.observacoes ?? '');
    _anexoUrlController = TextEditingController(text: item?.anexoUrl ?? '');
    _anexoNomeController = TextEditingController(text: item?.anexoNome ?? '');

    _entidadeId = item?.entidadeId.isNotEmpty == true ? item!.entidadeId : null;
    _entidadeNome = item?.entidadeNome ?? '';
    _tipo = item?.tipo ?? NormativoTipo.all.first;
    _status = item?.status ?? NormativoStatus.all.first;
    _dataPublicacao = item?.dataPublicacao;
    _dataVigor = item?.dataVigor;
  }

  @override
  void dispose() {
    _numeroController.dispose();
    _anoController.dispose();
    _ementaController.dispose();
    _autorController.dispose();
    _observacoesController.dispose();
    _anexoUrlController.dispose();
    _anexoNomeController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({
    required DateTime? initial,
    required ValueChanged<DateTime?> onSelected,
  }) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial ?? now,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      onSelected(picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    if (_entidadeId == null || _entidadeId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecione a entidade / órgão emissor.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await widget.repository.saveNormativo(
        id: widget.existing?.id,
        numero: _numeroController.text,
        ano: int.tryParse(_anoController.text.trim()) ?? DateTime.now().year,
        tipo: _tipo,
        status: _status,
        entidadeId: _entidadeId!,
        entidadeNome: _entidadeNome,
        ementa: _ementaController.text,
        dataPublicacao: _dataPublicacao,
        dataVigor: _dataVigor,
        autor: _autorController.text,
        anexoUrl: _anexoUrlController.text,
        anexoNome: _anexoNomeController.text,
        observacoes: _observacoesController.text,
        user: widget.currentUser,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.existing == null
                  ? 'Ato normativo publicado com sucesso!'
                  : 'Ato normativo atualizado com sucesso!',
            ),
          ),
        );
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao salvar ato normativo: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = isDark ? GmiColors.darkBorder : GmiColors.lightBorder;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existing == null ? 'Publicar Novo Ato Normativo' : 'Editar Ato Normativo',
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: ElevatedButton.icon(
              onPressed: _isSaving ? null : _save,
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.check),
              label: Text(_isSaving ? 'Salvando...' : 'Salvar e Publicar'),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // --- Identificação ---
                  _buildSectionCard(
                    theme: theme,
                    borderColor: borderColor,
                    title: '1. Tipo & Identificação do Ato Normativo',
                    child: Column(
                      children: [
                        StreamBuilder<List<EntidadeModel>>(
                          stream: widget.licitacoesRepository.watchEntidades(),
                          builder: (context, snapshot) {
                            final entidades = snapshot.data ?? [];
                            return DropdownButtonFormField<String>(
                              initialValue: _entidadeId,
                              decoration: const InputDecoration(
                                labelText: 'Órgão Emissor / Entidade *',
                                hintText: 'Selecione o órgão responsável',
                              ),
                              items: entidades.map((e) {
                                return DropdownMenuItem(
                                  value: e.id,
                                  child: Text('${e.sigla} - ${e.nome}'),
                                );
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  final selected = entidades.firstWhere((e) => e.id == val);
                                  setState(() {
                                    _entidadeId = val;
                                    _entidadeNome = '${selected.sigla} - ${selected.nome}';
                                  });
                                }
                              },
                              validator: (v) => v == null || v.isEmpty ? 'Selecione uma entidade' : null,
                            );
                          },
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: DropdownButtonFormField<String>(
                                initialValue: _tipo,
                                decoration: const InputDecoration(
                                  labelText: 'Tipo do Normativo *',
                                ),
                                items: NormativoTipo.all.map((t) {
                                  return DropdownMenuItem(value: t, child: Text(t));
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) setState(() => _tipo = val);
                                },
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              flex: 2,
                              child: TextFormField(
                                controller: _numeroController,
                                decoration: const InputDecoration(
                                  labelText: 'Número do Ato *',
                                  hintText: 'Ex: 1.234/2025 ou 89/2025',
                                ),
                                validator: (v) => (v?.trim().length ?? 0) < 1 ? 'Obrigatório' : null,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              flex: 1,
                              child: TextFormField(
                                controller: _anoController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Ano *',
                                ),
                                validator: (v) => int.tryParse(v ?? '') == null ? 'Ano inválido' : null,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _status,
                                decoration: const InputDecoration(
                                  labelText: 'Situação / Vigência *',
                                ),
                                items: NormativoStatus.all.map((s) {
                                  return DropdownMenuItem(value: s, child: Text(s));
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) setState(() => _status = val);
                                },
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: TextFormField(
                                controller: _autorController,
                                decoration: const InputDecoration(
                                  labelText: 'Autoria / Origem',
                                  hintText: 'Ex: Poder Executivo, Gabinete do Prefeito...',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // --- Conteúdo e Ementa ---
                  _buildSectionCard(
                    theme: theme,
                    borderColor: borderColor,
                    title: '2. Ementa & Resumo da Legislação',
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _ementaController,
                          maxLines: 4,
                          decoration: const InputDecoration(
                            labelText: 'Ementa / Síntese da Norma *',
                            hintText: 'Dispõe sobre a reorganização administrativa do município, cria a secretaria municipal...',
                          ),
                          validator: (v) => (v?.trim().length ?? 0) < 5 ? 'Informe a ementa' : null,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _observacoesController,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Observações / Alterações posteriores',
                            hintText: 'Altera o art. 4º da Lei nº 1.000/2020. Regulamentado pelo Decreto 12/2025.',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // --- Datas e Publicação ---
                  _buildSectionCard(
                    theme: theme,
                    borderColor: borderColor,
                    title: '3. Datas de Vigência & Diário Oficial',
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: () => _pickDate(
                                  initial: _dataPublicacao,
                                  onSelected: (d) => setState(() => _dataPublicacao = d),
                                ),
                                child: InputDecorator(
                                  decoration: const InputDecoration(
                                    labelText: 'Data de Publicação',
                                    suffixIcon: Icon(Icons.calendar_today_outlined),
                                  ),
                                  child: Text(
                                    _dataPublicacao != null
                                        ? _dateFormat.format(_dataPublicacao!)
                                        : 'Selecione a data de publicação',
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: InkWell(
                                onTap: () => _pickDate(
                                  initial: _dataVigor,
                                  onSelected: (d) => setState(() => _dataVigor = d),
                                ),
                                child: InputDecorator(
                                  decoration: const InputDecoration(
                                    labelText: 'Entrada em Vigor',
                                    suffixIcon: Icon(Icons.calendar_today_outlined),
                                  ),
                                  child: Text(
                                    _dataVigor != null
                                        ? _dateFormat.format(_dataVigor!)
                                        : 'Selecione a data de vigência',
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        DocumentUploaderWidget(
                          folder: 'normativos',
                          label: 'DIÁRIO OFICIAL / PUBLICAÇÃO NORMATIVA (GED NO FIREBASE STORAGE)',
                          initialUrl: _anexoUrlController.text,
                          initialFileName: _anexoNomeController.text,
                          onFilePicked: (file) async {
                            final messenger = ScaffoldMessenger.of(context);
                            final analyzer = OcrDocumentAnalyzerService();
                            final extracted = await analyzer.analyzeNormativoPdf(file: file);
                            setState(() {
                              if (extracted.numero != null && _numeroController.text.isEmpty) {
                                _numeroController.text = extracted.numero!;
                              }
                              if (extracted.tipo != null) {
                                _tipo = extracted.tipo!;
                              }
                              if (extracted.ementa != null && _ementaController.text.isEmpty) {
                                _ementaController.text = extracted.ementa!;
                              }
                              if (extracted.autor != null && _autorController.text.isEmpty) {
                                _autorController.text = extracted.autor!;
                              }
                            });
                            if (mounted) {
                              messenger.showSnackBar(
                                const SnackBar(
                                  content: Text('✨ Dados do Diário Oficial extraídos e preenchidos automaticamente pela Inteligência Artificial!'),
                                  duration: Duration(seconds: 4),
                                ),
                              );
                            }
                          },
                          onUploaded: (res) {
                            setState(() {
                              _anexoUrlController.text = res.downloadUrl;
                              _anexoNomeController.text = res.fileName;
                            });
                          },
                          onRemoved: () {
                            setState(() {
                              _anexoUrlController.text = '';
                              _anexoNomeController.text = '';
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required ThemeData theme,
    required Color borderColor,
    required String title,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: GmiColors.primaryBlue,
            ),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}
