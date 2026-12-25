import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/models/cnd_regularidade.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/services/cnpj_lookup_service.dart';
import '../../../core/services/ocr_document_analyzer_service.dart';
import '../../../core/storage/document_uploader_widget.dart';
import '../../../core/theme/gmi_theme.dart';
import '../../../core/widgets/cnd_regularidade_widget.dart';
import '../data/licitacoes_repository.dart';
import '../domain/licitacao.dart';

class LicitacaoFormPage extends StatefulWidget {
  const LicitacaoFormPage({
    super.key,
    required this.repository,
    required this.currentUser,
    this.existing,
  });

  final LicitacoesRepository repository;
  final UserProfile currentUser;
  final Licitacao? existing;

  @override
  State<LicitacaoFormPage> createState() => _LicitacaoFormPageState();
}

class _LicitacaoFormPageState extends State<LicitacaoFormPage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _processoController;
  late final TextEditingController _anoController;
  late final TextEditingController _fornecedorController;
  late final TextEditingController _cnpjController;
  late final TextEditingController _contratoController;
  late final TextEditingController _valorEstimadoController;
  late final TextEditingController _valorHomologadoController;
  late final TextEditingController _objetoController;
  late final TextEditingController _observacoesController;
  late final TextEditingController _anexoUrlController;
  late final TextEditingController _anexoNomeController;

  String? _entidadeId;
  String _entidadeNome = '';
  late String _status;
  late String _modalidade;
  DateTime? _vencimentoVigencia;
  DateTime? _dataAbertura;
  DateTime? _dataHomologacao;

  int _textTabIndex = 0; // 0 = Objeto do Processo, 1 = Observações Adicionais
  bool _isSaving = false;

  final _dateFormat = DateFormat('dd/MM/yyyy');

  @override
  void initState() {
    super.initState();
    final item = widget.existing;
    _processoController =
        TextEditingController(text: item?.numeroProcesso ?? '');
    _anoController = TextEditingController(
      text: (item?.ano ?? DateTime.now().year).toString(),
    );
    _fornecedorController =
        TextEditingController(text: item?.fornecedorNome ?? '');
    _cnpjController = TextEditingController(text: item?.fornecedorCnpj ?? '');
    _contratoController =
        TextEditingController(text: item?.numeroContrato ?? '');
    _valorEstimadoController = TextEditingController(
      text: item != null && item.valorEstimado > 0
          ? item.valorEstimado.toStringAsFixed(2)
          : '',
    );
    _valorHomologadoController = TextEditingController(
      text: item != null && item.valorHomologado > 0
          ? item.valorHomologado.toStringAsFixed(2)
          : '',
    );
    _objetoController = TextEditingController(text: item?.objeto ?? '');
    _observacoesController =
        TextEditingController(text: item?.observacoes ?? '');
    _anexoUrlController = TextEditingController(text: item?.anexoUrl ?? '');
    _anexoNomeController = TextEditingController(text: item?.anexoNome ?? '');

    _entidadeId = item?.entidadeId.isNotEmpty == true ? item!.entidadeId : null;
    _entidadeNome = item?.entidadeNome ?? '';
    _status = item?.status ?? 'Em Andamento';
    _modalidade = item?.modalidade ?? 'Concorrência';
    _vencimentoVigencia = item?.vencimentoVigencia;
    _dataAbertura = item?.dataAbertura;
    _dataHomologacao = item?.dataHomologacao;

    final now = DateTime.now();
    _cndData = CndRegularidade(
      cndFederalValidade: now.add(const Duration(days: 120)),
      cndFgtsValidade: now.add(const Duration(days: 30)),
      cndtTrabalhistaValidade: now.add(const Duration(days: 180)),
      cndEstadualMunicipalValidade: now.add(const Duration(days: 60)),
    );
  }

  late CndRegularidade _cndData;
  bool _isConsultingCnpj = false;

  Future<void> _consultarCnpj() async {
    final rawCnpj = _cnpjController.text.trim();
    if (rawCnpj.replaceAll(RegExp(r'[^0-9]'), '').length != 14) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe um CNPJ válido de 14 dígitos para consultar na Receita Federal.')),
      );
      return;
    }

    setState(() => _isConsultingCnpj = true);
    final service = CnpjLookupService();
    final result = await service.consultCnpj(rawCnpj);
    setState(() => _isConsultingCnpj = false);

    if (result != null) {
      setState(() {
        if (result.razaoSocial.isNotEmpty) {
          _fornecedorController.text = result.razaoSocial;
        }
      });

      if (mounted) {
        final isAtiva = result.isAtiva;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: isAtiva ? GmiColors.success : GmiColors.danger,
            content: Text(
              isAtiva
                  ? '✨ CNPJ VÁLIDO & ATIVO NA RECEITA FEDERAL!\n${result.razaoSocial} (${result.municipio}/${result.uf})'
                  : '⚠️ ATENÇÃO: CNPJ CONSTA COMO ${result.situacaoCadastral.toUpperCase()} NA RECEITA FEDERAL!',
            ),
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível consultar os dados do CNPJ na Receita Federal.')),
        );
      }
    }
  }

  @override
  void dispose() {
    _processoController.dispose();
    _anoController.dispose();
    _fornecedorController.dispose();
    _cnpjController.dispose();
    _contratoController.dispose();
    _valorEstimadoController.dispose();
    _valorHomologadoController.dispose();
    _objetoController.dispose();
    _observacoesController.dispose();
    _anexoUrlController.dispose();
    _anexoNomeController.dispose();
    super.dispose();
  }

  double _parseCurrency(String raw) {
    final clean = raw.trim().replaceAll('.', '').replaceAll(',', '.');
    return double.tryParse(clean) ?? 0;
  }

  Future<void> _pickDate({
    required DateTime? initial,
    required ValueChanged<DateTime?> onSelected,
  }) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      onSelected(picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_entidadeId == null || _entidadeNome.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecione uma Entidade.')),
      );
      return;
    }

    if (_dataAbertura != null &&
        _dataHomologacao != null &&
        _dataHomologacao!.isBefore(_dataAbertura!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'A Data de Homologação não pode ser anterior à Data de Abertura.',
          ),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await widget.repository.saveLicitacao(
        id: widget.existing?.id,
        entidadeId: _entidadeId!,
        entidadeNome: _entidadeNome,
        numeroProcesso: _processoController.text,
        ano: int.tryParse(_anoController.text.trim()) ?? DateTime.now().year,
        modalidade: _modalidade,
        status: _status,
        fornecedorNome: _fornecedorController.text,
        fornecedorCnpj: _cnpjController.text,
        numeroContrato: _contratoController.text,
        vencimentoVigencia: _vencimentoVigencia,
        valorEstimado: _parseCurrency(_valorEstimadoController.text),
        valorHomologado: _parseCurrency(_valorHomologadoController.text),
        dataAbertura: _dataAbertura,
        dataHomologacao: _dataHomologacao,
        objeto: _objetoController.text,
        observacoes: _observacoesController.text,
        anexoUrl: _anexoUrlController.text,
        anexoNome: _anexoNomeController.text,
        user: widget.currentUser,
      );
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao salvar licitação: $e')),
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
    final secondaryText =
        isDark ? GmiColors.darkTextSecondary : GmiColors.lightTextSecondary;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existing == null
              ? 'Registro de Licitação'
              : 'Editar Licitação',
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: OutlinedButton.icon(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.arrow_back, size: 18),
              label: const Text('Voltar'),
            ),
          ),
        ],
      ),
      body: StreamBuilder<List<EntidadeModel>>(
        stream: widget.repository.watchEntidades(),
        builder: (context, snapshot) {
          final entidades =
              (snapshot.data ?? []).where((e) => e.ativa).toList();

          if (_entidadeId == null && entidades.isNotEmpty) {
            _entidadeId = entidades.first.id;
            _entidadeNome = '${entidades.first.sigla} - ${entidades.first.nome}';
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: theme.cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: borderColor),
                  ),
                  child: Form(
                    key: _formKey,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final isWide = constraints.maxWidth >= 860;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: GmiColors.primaryBlue
                                        .withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    Icons.description_outlined,
                                    color: GmiColors.primaryBlue,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Informações Principais',
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        'Preencha os dados fundamentais do processo licitatório.',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(color: secondaryText),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            if (entidades.isEmpty)
                              Container(
                                margin: const EdgeInsets.only(bottom: 16),
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color:
                                      GmiColors.warning.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: GmiColors.warning
                                        .withValues(alpha: 0.4),
                                  ),
                                ),
                                child: const Text(
                                  'Nenhuma entidade ativa encontrada. Cadastre uma entidade em Administração antes de registrar licitações.',
                                ),
                              ),
                            if (isWide)
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: 7,
                                    child: _buildMainFields(
                                      entidades,
                                      secondaryText,
                                    ),
                                  ),
                                  const SizedBox(width: 24),
                                  Expanded(
                                    flex: 4,
                                    child: _buildRightPanel(
                                      theme,
                                      borderColor,
                                      secondaryText,
                                    ),
                                  ),
                                ],
                              )
                            else ...[
                              _buildMainFields(entidades, secondaryText),
                              const SizedBox(height: 20),
                              _buildRightPanel(
                                theme,
                                borderColor,
                                secondaryText,
                              ),
                            ],
                            const SizedBox(height: 24),
                            Divider(color: borderColor),
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: _isSaving
                                      ? null
                                      : () => Navigator.of(context).pop(),
                                  icon: const Icon(Icons.close, size: 18),
                                  label: const Text('Cancelar'),
                                ),
                                const SizedBox(width: 12),
                                ElevatedButton.icon(
                                  onPressed: _isSaving ? null : _save,
                                  icon: _isSaving
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Icon(Icons.check, size: 18),
                                  label: const Text('Salvar Licitação'),
                                ),
                              ],
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMainFields(
    List<EntidadeModel> entidades,
    Color secondaryText,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Linha 1: Entidade (Largura Total para não cortar o nome da Prefeitura)
        DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue:
              entidades.any((e) => e.id == _entidadeId) ? _entidadeId : null,
          decoration: const InputDecoration(labelText: 'ENTIDADE *'),
          items: entidades
              .map(
                (e) => DropdownMenuItem<String>(
                  value: e.id,
                  child: Text(
                    '${e.sigla} - ${e.nome}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(),
          onChanged: (value) {
            if (value == null) return;
            final found = entidades.firstWhere((e) => e.id == value);
            setState(() {
              _entidadeId = found.id;
              _entidadeNome = '${found.sigla} - ${found.nome}';
            });
          },
          validator: (v) => v == null ? 'Selecione a entidade' : null,
        ),
        const SizedBox(height: 14),

        // Linha 2: Processo, Ano, Status
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: TextFormField(
                controller: _processoController,
                decoration: const InputDecoration(
                  labelText: 'Nº PROCESSO *',
                  hintText: 'Ex: PE-001/2026',
                ),
                validator: (v) {
                  if ((v?.trim().length ?? 0) < 2) {
                    return 'Obrigatório';
                  }
                  return null;
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 1,
              child: TextFormField(
                controller: _anoController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'ANO *'),
                validator: (v) {
                  final parsed = int.tryParse(v?.trim() ?? '');
                  if (parsed == null || parsed < 2000 || parsed > 2100) {
                    return 'Ano inválido';
                  }
                  return null;
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _status,
                decoration: const InputDecoration(labelText: 'STATUS *'),
                items: LicitacaoStatus.all
                    .map(
                      (s) => DropdownMenuItem(value: s, child: Text(s)),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _status = v);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Linha 3: Fornecedor, CNPJ
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: TextFormField(
                controller: _fornecedorController,
                decoration: const InputDecoration(
                  labelText: 'FORNECEDOR / RAZÃO SOCIAL',
                  hintText: 'Razão Social',
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: TextFormField(
                controller: _cnpjController,
                decoration: InputDecoration(
                  labelText: 'CNPJ DO FORNECEDOR',
                  hintText: '00.000.000/0001-00',
                  suffixIcon: IconButton(
                    icon: _isConsultingCnpj
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.search, color: GmiColors.primaryBlue),
                    onPressed: _isConsultingCnpj ? null : _consultarCnpj,
                    tooltip: 'Consultar CNPJ na Receita Federal',
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        CndRegularidadeWidget(
          cndData: _cndData,
          onChanged: (updated) => setState(() => _cndData = updated),
        ),
        const SizedBox(height: 16),

        // Linha 4: Contrato, Vencimento
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextFormField(
                controller: _contratoController,
                decoration: const InputDecoration(
                  labelText: 'Nº DO CONTRATO',
                  hintText: 'Ex: CT-045/2026',
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _DateField(
                label: 'VENCIMENTO / VIGÊNCIA',
                value: _vencimentoVigencia,
                formatter: _dateFormat,
                onTap: () => _pickDate(
                  initial: _vencimentoVigencia,
                  onSelected: (d) => setState(() => _vencimentoVigencia = d),
                ),
                onClear: _vencimentoVigencia == null
                    ? null
                    : () => setState(() => _vencimentoVigencia = null),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Linha 5: Valor Estimado, Valor Homologado
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextFormField(
                controller: _valorEstimadoController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'VALOR ESTIMADO (R\$)',
                  hintText: '0,00',
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: _valorHomologadoController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'VALOR HOMOLOGADO (R\$)',
                  hintText: '0,00',
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Linha 6: Data Abertura, Data Homologação
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _DateField(
                label: 'DATA DE ABERTURA',
                value: _dataAbertura,
                formatter: _dateFormat,
                onTap: () => _pickDate(
                  initial: _dataAbertura,
                  onSelected: (d) => setState(() => _dataAbertura = d),
                ),
                onClear: _dataAbertura == null
                    ? null
                    : () => setState(() => _dataAbertura = null),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _DateField(
                label: 'DATA DE HOMOLOGAÇÃO',
                value: _dataHomologacao,
                formatter: _dateFormat,
                onTap: () => _pickDate(
                  initial: _dataHomologacao,
                  onSelected: (d) => setState(() => _dataHomologacao = d),
                ),
                onClear: _dataHomologacao == null
                    ? null
                    : () => setState(() => _dataHomologacao = null),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            ChoiceChip(
              label: const Text('OBJETO DO PROCESSO *'),
              selected: _textTabIndex == 0,
              onSelected: (_) => setState(() => _textTabIndex = 0),
            ),
            const SizedBox(width: 10),
            ChoiceChip(
              label: const Text('OBSERVAÇÕES ADICIONAIS'),
              selected: _textTabIndex == 1,
              onSelected: (_) => setState(() => _textTabIndex = 1),
            ),
            const Spacer(),
            Text(
              'Descrição obrigatória do objeto licitatório',
              style: TextStyle(fontSize: 12, color: secondaryText),
            ),
          ],
        ),
        const SizedBox(height: 10),
        IndexedStack(
          index: _textTabIndex,
          children: [
            TextFormField(
              controller: _objetoController,
              maxLines: 7,
              decoration: const InputDecoration(
                hintText:
                    'Descreva detalhadamente o objeto da licitação, dispensa ou inexigibilidade para consulta e pesquisa...',
              ),
              validator: (v) {
                if ((v?.trim().length ?? 0) < 5) {
                  return 'Informe o objeto do processo (mínimo 5 caracteres).';
                }
                return null;
              },
            ),
            TextFormField(
              controller: _observacoesController,
              maxLines: 7,
              decoration: const InputDecoration(
                hintText:
                    'Anotações internas, número do parecer jurídico, observações para controle interno...',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRightPanel(
    ThemeData theme,
    Color borderColor,
    Color secondaryText,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: _modalidade,
          decoration: const InputDecoration(labelText: 'MODALIDADE *'),
          items: LicitacaoModalidades.all
              .map(
                (m) => DropdownMenuItem(value: m, child: Text(m)),
              )
              .toList(),
          onChanged: (v) {
            if (v != null) setState(() => _modalidade = v);
          },
        ),
        const SizedBox(height: 20),
        DocumentUploaderWidget(
          folder: 'licitacoes',
          label: 'DOCUMENTAÇÃO / ANEXOS (GED NO FIREBASE STORAGE)',
          initialUrl: _anexoUrlController.text,
          initialFileName: _anexoNomeController.text,
          onFilePicked: (file) async {
            final messenger = ScaffoldMessenger.of(context);
            final analyzer = OcrDocumentAnalyzerService();
            final extracted = await analyzer.analyzeLicitacaoPdf(file: file);
            setState(() {
              if (extracted.numeroProcesso != null && _processoController.text.isEmpty) {
                _processoController.text = extracted.numeroProcesso!;
              }
              if (extracted.fornecedorNome != null && _fornecedorController.text.isEmpty) {
                _fornecedorController.text = extracted.fornecedorNome!;
              }
              if (extracted.fornecedorCnpj != null && _cnpjController.text.isEmpty) {
                _cnpjController.text = extracted.fornecedorCnpj!;
              }
              if (extracted.numeroContrato != null && _contratoController.text.isEmpty) {
                _contratoController.text = extracted.numeroContrato!;
              }
              if (extracted.valorEstimado != null && _valorEstimadoController.text.isEmpty) {
                _valorEstimadoController.text = extracted.valorEstimado!.toStringAsFixed(2);
              }
              if (extracted.valorHomologado != null && _valorHomologadoController.text.isEmpty) {
                _valorHomologadoController.text = extracted.valorHomologado!.toStringAsFixed(2);
              }
              if (extracted.objeto != null && _objetoController.text.isEmpty) {
                _objetoController.text = extracted.objeto!;
              }
              if (extracted.modalidade != null) {
                _modalidade = extracted.modalidade!;
              }
              if (extracted.dataAbertura != null) {
                _dataAbertura = extracted.dataAbertura;
              }
              if (extracted.dataHomologacao != null) {
                _dataHomologacao = extracted.dataHomologacao;
              }
            });
            if (mounted) {
              messenger.showSnackBar(
                const SnackBar(
                  content: Text('✨ Dados do edital extraídos e preenchidos automaticamente pela Inteligência Artificial!'),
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
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.formatter,
    required this.onTap,
    this.onClear,
  });

  final String label;
  final DateTime? value;
  final DateFormat formatter;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: onClear != null
              ? IconButton(
                  icon: const Icon(Icons.clear, size: 16),
                  onPressed: onClear,
                )
              : const Icon(Icons.calendar_today_outlined, size: 16),
        ),
        child: Text(
          value != null ? formatter.format(value!) : 'dd/mm/aaaa',
          style: TextStyle(
            color: value != null
                ? null
                : Theme.of(context).hintColor,
          ),
        ),
      ),
    );
  }
}
