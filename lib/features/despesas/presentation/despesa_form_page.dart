import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/models/cnd_regularidade.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/services/cnpj_lookup_service.dart';
import '../../../core/services/ocr_document_analyzer_service.dart';
import '../../../core/storage/document_uploader_widget.dart';
import '../../../core/theme/gmi_theme.dart';
import '../../../core/widgets/cnd_regularidade_widget.dart';
import '../../licitacoes/data/licitacoes_repository.dart';
import '../../licitacoes/domain/licitacao.dart';
import '../data/despesas_repository.dart';
import '../domain/despesa.dart';

class DespesaFormPage extends StatefulWidget {
  const DespesaFormPage({
    super.key,
    required this.repository,
    required this.licitacoesRepository,
    required this.currentUser,
    this.existing,
  });

  final DespesasRepository repository;
  final LicitacoesRepository licitacoesRepository;
  final UserProfile currentUser;
  final Despesa? existing;

  @override
  State<DespesaFormPage> createState() => _DespesaFormPageState();
}

class _DespesaFormPageState extends State<DespesaFormPage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _empenhoController;
  late final TextEditingController _anoController;
  late final TextEditingController _fornecedorController;
  late final TextEditingController _cnpjCpfController;
  late final TextEditingController _centroCustoController;
  late final TextEditingController _valorEmpenhadoController;
  late final TextEditingController _valorLiquidadoController;
  late final TextEditingController _valorPagoController;
  late final TextEditingController _descricaoHistController;
  late final TextEditingController _anexoUrlController;
  late final TextEditingController _anexoNomeController;

  String? _entidadeId;
  String _entidadeNome = '';
  String? _licitacaoId;
  String _licitacaoNumeroProcesso = '';
  late String _elementoDespesa;
  late String _categoria;
  late String _status;

  DateTime? _dataEmissao;
  DateTime? _dataVencimento;

  bool _isSaving = false;
  final _dateFormat = DateFormat('dd/MM/yyyy');

  @override
  void initState() {
    super.initState();
    final item = widget.existing;
    _empenhoController = TextEditingController(text: item?.numeroEmpenho ?? '');
    _anoController = TextEditingController(
      text: (item?.ano ?? DateTime.now().year).toString(),
    );
    _fornecedorController = TextEditingController(text: item?.fornecedorNome ?? '');
    _cnpjCpfController = TextEditingController(text: item?.fornecedorCnpjCpf ?? '');
    _centroCustoController = TextEditingController(text: item?.centroDeCusto ?? '');
    _valorEmpenhadoController = TextEditingController(
      text: item != null && item.valorEmpenhado > 0 ? item.valorEmpenhado.toStringAsFixed(2) : '',
    );
    _valorLiquidadoController = TextEditingController(
      text: item != null && item.valorLiquidado > 0 ? item.valorLiquidado.toStringAsFixed(2) : '',
    );
    _valorPagoController = TextEditingController(
      text: item != null && item.valorPago > 0 ? item.valorPago.toStringAsFixed(2) : '',
    );
    _descricaoHistController = TextEditingController(text: item?.descricaoHist ?? '');
    _anexoUrlController = TextEditingController(text: item?.anexoUrl ?? '');
    _anexoNomeController = TextEditingController(text: item?.anexoNome ?? '');

    _entidadeId = item?.entidadeId.isNotEmpty == true ? item!.entidadeId : null;
    _entidadeNome = item?.entidadeNome ?? '';
    _licitacaoId = item?.licitacaoId.isNotEmpty == true ? item!.licitacaoId : null;
    _licitacaoNumeroProcesso = item?.licitacaoNumeroProcesso ?? '';
    _elementoDespesa = item?.elementoDespesa ?? DespesaElemento.all.first;
    _categoria = item?.categoria ?? DespesaCategoria.all.first;
    _status = item?.status ?? DespesaStatus.all.first;
    _dataEmissao = item?.dataEmissao;
    _dataVencimento = item?.dataVencimento;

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
    final rawCnpj = _cnpjCpfController.text.trim();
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
    _empenhoController.dispose();
    _anoController.dispose();
    _fornecedorController.dispose();
    _cnpjCpfController.dispose();
    _centroCustoController.dispose();
    _valorEmpenhadoController.dispose();
    _valorLiquidadoController.dispose();
    _valorPagoController.dispose();
    _descricaoHistController.dispose();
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

    if (_entidadeId == null || _entidadeId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecione uma entidade / órgão municipal.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await widget.repository.saveDespesa(
        id: widget.existing?.id,
        numeroEmpenho: _empenhoController.text,
        ano: int.tryParse(_anoController.text.trim()) ?? DateTime.now().year,
        entidadeId: _entidadeId!,
        entidadeNome: _entidadeNome,
        licitacaoId: _licitacaoId ?? '',
        licitacaoNumeroProcesso: _licitacaoNumeroProcesso,
        elementoDespesa: _elementoDespesa,
        categoria: _categoria,
        status: _status,
        fornecedorNome: _fornecedorController.text,
        fornecedorCnpjCpf: _cnpjCpfController.text,
        valorEmpenhado: _parseCurrency(_valorEmpenhadoController.text),
        valorLiquidado: _parseCurrency(_valorLiquidadoController.text),
        valorPago: _parseCurrency(_valorPagoController.text),
        dataEmissao: _dataEmissao,
        dataVencimento: _dataVencimento,
        descricaoHist: _descricaoHistController.text,
        centroDeCusto: _centroCustoController.text,
        anexoUrl: _anexoUrlController.text,
        anexoNome: _anexoNomeController.text,
        user: widget.currentUser,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.existing == null
                  ? 'Despesa registrada com sucesso!'
                  : 'Despesa atualizada com sucesso!',
            ),
          ),
        );
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao salvar despesa: $e')),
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
          widget.existing == null ? 'Nova Despesa / Empenho' : 'Editar Despesa',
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
              label: Text(_isSaving ? 'Salvando...' : 'Salvar Registros'),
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
                    title: '1. Identificação da Despesa & Entidade',
                    child: Column(
                      children: [
                        StreamBuilder<List<EntidadeModel>>(
                          stream: widget.licitacoesRepository.watchEntidades(),
                          builder: (context, snapshot) {
                            final entidades = snapshot.data ?? [];
                            return DropdownButtonFormField<String>(
                              initialValue: _entidadeId,
                              decoration: const InputDecoration(
                                labelText: 'Entidade / Órgão Municipal *',
                                hintText: 'Selecione o órgão',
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
                              flex: 3,
                              child: TextFormField(
                                controller: _empenhoController,
                                decoration: const InputDecoration(
                                  labelText: 'Número do Empenho / Nota *',
                                  hintText: 'Ex: 2025NE000123',
                                ),
                                validator: (v) => (v?.trim().length ?? 0) < 2 ? 'Obrigatório' : null,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              flex: 1,
                              child: TextFormField(
                                controller: _anoController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Ano Exercício *',
                                ),
                                validator: (v) => int.tryParse(v ?? '') == null ? 'Ano inválido' : null,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        StreamBuilder<List<Licitacao>>(
                          stream: widget.licitacoesRepository.watchLicitacoes(),
                          builder: (context, snapshot) {
                            final licitacoes = snapshot.data ?? [];
                            return DropdownButtonFormField<String?>(
                              initialValue: _licitacaoId,
                              decoration: const InputDecoration(
                                labelText: 'Processo Licitatório Vinculado (Opcional)',
                                hintText: 'Sem licitação vinculada / Dispensa direta',
                              ),
                              items: [
                                const DropdownMenuItem<String?>(
                                  value: null,
                                  child: Text('Nenhum (Dispensa / Inexigibilidade isolada)'),
                                ),
                                ...licitacoes.map((l) {
                                  return DropdownMenuItem<String?>(
                                    value: l.id,
                                    child: Text('Proc. ${l.numeroProcesso} (${l.ano}) - ${l.entidadeNome}'),
                                  );
                                }),
                              ],
                              onChanged: (val) {
                                setState(() {
                                  _licitacaoId = val;
                                  if (val != null) {
                                    final match = licitacoes.firstWhere((l) => l.id == val);
                                    _licitacaoNumeroProcesso = match.numeroProcesso;
                                  } else {
                                    _licitacaoNumeroProcesso = '';
                                  }
                                });
                              },
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // --- Classificação Orçamentária ---
                  _buildSectionCard(
                    theme: theme,
                    borderColor: borderColor,
                    title: '2. Classificação Orçamentária & Credor',
                    child: Column(
                      children: [
                        DropdownButtonFormField<String>(
                          initialValue: _elementoDespesa,
                          decoration: const InputDecoration(
                            labelText: 'Elemento de Despesa *',
                          ),
                          items: DespesaElemento.all.map((e) {
                            return DropdownMenuItem(value: e, child: Text(e));
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) setState(() => _elementoDespesa = val);
                          },
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _categoria,
                                decoration: const InputDecoration(
                                  labelText: 'Tipo de Empenho',
                                ),
                                items: DespesaCategoria.all.map((c) {
                                  return DropdownMenuItem(value: c, child: Text(c));
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) setState(() => _categoria = val);
                                },
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _status,
                                decoration: const InputDecoration(
                                  labelText: 'Status Atual',
                                ),
                                items: DespesaStatus.all.map((s) {
                                  return DropdownMenuItem(value: s, child: Text(s));
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) setState(() => _status = val);
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: TextFormField(
                                controller: _fornecedorController,
                                decoration: const InputDecoration(
                                  labelText: 'Credor / Fornecedor *',
                                  hintText: 'Nome completo ou Razão Social',
                                ),
                                validator: (v) => (v?.trim().length ?? 0) < 2 ? 'Obrigatório' : null,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              flex: 1,
                              child: TextFormField(
                                controller: _cnpjCpfController,
                                decoration: InputDecoration(
                                  labelText: 'CNPJ / CPF do Credor *',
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
                                validator: (v) => (v?.trim().length ?? 0) < 11 ? 'Documento inválido' : null,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _centroCustoController,
                          decoration: const InputDecoration(
                            labelText: 'Centro de Custo / Unidade Gestora',
                            hintText: 'Ex: Fundo Municipal de Saúde / Secretaria de Obras',
                          ),
                        ),
                        const SizedBox(height: 20),
                        CndRegularidadeWidget(
                          cndData: _cndData,
                          onChanged: (updated) => setState(() => _cndData = updated),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // --- Valores e Datas ---
                  _buildSectionCard(
                    theme: theme,
                    borderColor: borderColor,
                    title: '3. Execução Financeira & Prazos',
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _valorEmpenhadoController,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                decoration: const InputDecoration(
                                  labelText: 'Valor Empenhado (R\$) *',
                                  hintText: '0,00',
                                ),
                                validator: (v) => _parseCurrency(v ?? '') <= 0 ? 'Informe o valor' : null,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: TextFormField(
                                controller: _valorLiquidadoController,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                decoration: const InputDecoration(
                                  labelText: 'Valor Liquidado (R\$)',
                                  hintText: '0,00',
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: TextFormField(
                                controller: _valorPagoController,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                decoration: const InputDecoration(
                                  labelText: 'Valor Pago (R\$)',
                                  hintText: '0,00',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: () => _pickDate(
                                  initial: _dataEmissao,
                                  onSelected: (d) => setState(() => _dataEmissao = d),
                                ),
                                child: InputDecorator(
                                  decoration: const InputDecoration(
                                    labelText: 'Data de Emissão',
                                    suffixIcon: Icon(Icons.calendar_today_outlined),
                                  ),
                                  child: Text(
                                    _dataEmissao != null
                                        ? _dateFormat.format(_dataEmissao!)
                                        : 'Selecione a data',
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: InkWell(
                                onTap: () => _pickDate(
                                  initial: _dataVencimento,
                                  onSelected: (d) => setState(() => _dataVencimento = d),
                                ),
                                child: InputDecorator(
                                  decoration: const InputDecoration(
                                    labelText: 'Data de Vencimento',
                                    suffixIcon: Icon(Icons.calendar_today_outlined),
                                  ),
                                  child: Text(
                                    _dataVencimento != null
                                        ? _dateFormat.format(_dataVencimento!)
                                        : 'Selecione a data',
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // --- Histórico e Anexos ---
                  _buildSectionCard(
                    theme: theme,
                    borderColor: borderColor,
                    title: '4. Histórico & Documentos Comprobatórios',
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _descricaoHistController,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Histórico / Objeto da Despesa',
                            hintText: 'Descrição detalhada do fornecimento ou serviço prestado...',
                          ),
                        ),
                        const SizedBox(height: 16),
                        DocumentUploaderWidget(
                          folder: 'despesas',
                          label: 'COMPROVANTE / NOTA FISCAL (GED NO FIREBASE STORAGE)',
                          initialUrl: _anexoUrlController.text,
                          initialFileName: _anexoNomeController.text,
                          onFilePicked: (file) async {
                            final messenger = ScaffoldMessenger.of(context);
                            final analyzer = OcrDocumentAnalyzerService();
                            final extracted = await analyzer.analyzeDespesaPdf(file: file);
                            setState(() {
                              if (extracted.numeroEmpenho != null && _empenhoController.text.isEmpty) {
                                _empenhoController.text = extracted.numeroEmpenho!;
                              }
                              if (extracted.fornecedorNome != null && _fornecedorController.text.isEmpty) {
                                _fornecedorController.text = extracted.fornecedorNome!;
                              }
                              if (extracted.fornecedorCnpjCpf != null && _cnpjCpfController.text.isEmpty) {
                                _cnpjCpfController.text = extracted.fornecedorCnpjCpf!;
                              }
                              if (extracted.valorEmpenhado != null && _valorEmpenhadoController.text.isEmpty) {
                                _valorEmpenhadoController.text = extracted.valorEmpenhado!.toStringAsFixed(2);
                              }
                              if (extracted.valorLiquidado != null && _valorLiquidadoController.text.isEmpty) {
                                _valorLiquidadoController.text = extracted.valorLiquidado!.toStringAsFixed(2);
                              }
                              if (extracted.valorPago != null && _valorPagoController.text.isEmpty) {
                                _valorPagoController.text = extracted.valorPago!.toStringAsFixed(2);
                              }
                              if (extracted.descricaoHist != null && _descricaoHistController.text.isEmpty) {
                                _descricaoHistController.text = extracted.descricaoHist!;
                              }
                              if (extracted.centroDeCusto != null && _centroCustoController.text.isEmpty) {
                                _centroCustoController.text = extracted.centroDeCusto!;
                              }
                              if (extracted.dataEmissao != null) {
                                _dataEmissao = extracted.dataEmissao;
                              }
                              if (extracted.dataVencimento != null) {
                                _dataVencimento = extracted.dataVencimento;
                              }
                            });
                            if (mounted) {
                              messenger.showSnackBar(
                                const SnackBar(
                                  content: Text('✨ Dados da nota fiscal/empenho extraídos e preenchidos automaticamente pela Inteligência Artificial!'),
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
