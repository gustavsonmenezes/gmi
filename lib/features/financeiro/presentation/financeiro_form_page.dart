import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/theme/gmi_theme.dart';
import '../../licitacoes/data/licitacoes_repository.dart';
import '../../licitacoes/domain/licitacao.dart';
import '../data/financeiro_repository.dart';
import '../domain/lancamento_financeiro.dart';

class FinanceiroFormPage extends StatefulWidget {
  const FinanceiroFormPage({
    super.key,
    required this.repository,
    required this.licitacoesRepository,
    required this.currentUser,
    this.existing,
  });

  final FinanceiroRepository repository;
  final LicitacoesRepository licitacoesRepository;
  final UserProfile currentUser;
  final LancamentoFinanceiro? existing;

  @override
  State<FinanceiroFormPage> createState() => _FinanceiroFormPageState();
}

class _FinanceiroFormPageState extends State<FinanceiroFormPage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _codigoContaController;
  late final TextEditingController _descricaoController;
  late final TextEditingController _anoController;
  late final TextEditingController _valorPrevistoController;
  late final TextEditingController _valorRealizadoController;
  late final TextEditingController _fonteRecursoController;
  late final TextEditingController _observacoesController;

  String? _entidadeId;
  String _entidadeNome = '';
  late String _tipo;
  late String _categoria;

  DateTime? _dataLancamento;
  bool _isSaving = false;
  final _dateFormat = DateFormat('dd/MM/yyyy');

  @override
  void initState() {
    super.initState();
    final item = widget.existing;
    _codigoContaController = TextEditingController(text: item?.codigoConta ?? '');
    _descricaoController = TextEditingController(text: item?.descricao ?? '');
    _anoController = TextEditingController(
      text: (item?.ano ?? DateTime.now().year).toString(),
    );
    _valorPrevistoController = TextEditingController(
      text: item != null && item.valorPrevisto > 0 ? item.valorPrevisto.toStringAsFixed(2) : '',
    );
    _valorRealizadoController = TextEditingController(
      text: item != null && item.valorRealizado > 0 ? item.valorRealizado.toStringAsFixed(2) : '',
    );
    _fonteRecursoController = TextEditingController(text: item?.fonteRecurso ?? 'Fonte 1500 - Recursos Não Vinculados');
    _observacoesController = TextEditingController(text: item?.observacoes ?? '');

    _entidadeId = item?.entidadeId.isNotEmpty == true ? item!.entidadeId : null;
    _entidadeNome = item?.entidadeNome ?? '';
    _tipo = item?.tipo ?? LancamentoTipo.all.first;
    _categoria = item?.categoria ?? LancamentoCategoria.all.first;
    _dataLancamento = item?.dataLancamento ?? DateTime.now();
  }

  @override
  void dispose() {
    _codigoContaController.dispose();
    _descricaoController.dispose();
    _anoController.dispose();
    _valorPrevistoController.dispose();
    _valorRealizadoController.dispose();
    _fonteRecursoController.dispose();
    _observacoesController.dispose();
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
      await widget.repository.saveLancamento(
        id: widget.existing?.id,
        codigoConta: _codigoContaController.text,
        descricao: _descricaoController.text,
        ano: int.tryParse(_anoController.text.trim()) ?? DateTime.now().year,
        tipo: _tipo,
        categoria: _categoria,
        entidadeId: _entidadeId!,
        entidadeNome: _entidadeNome,
        valorPrevisto: _parseCurrency(_valorPrevistoController.text),
        valorRealizado: _parseCurrency(_valorRealizadoController.text),
        dataLancamento: _dataLancamento,
        fonteRecurso: _fonteRecursoController.text,
        observacoes: _observacoesController.text,
        user: widget.currentUser,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.existing == null
                  ? 'Lançamento orçamentário registrado!'
                  : 'Lançamento atualizado com sucesso!',
            ),
          ),
        );
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao salvar lançamento: $e')),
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
          widget.existing == null ? 'Novo Lançamento Financeiro' : 'Editar Lançamento',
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
                    title: '1. Conta Orçamentária & Entidade',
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
                              child: TextFormField(
                                controller: _codigoContaController,
                                decoration: const InputDecoration(
                                  labelText: 'Código da Conta / Rubrica *',
                                  hintText: 'Ex: 1.1.1.2.50.0.0 ou 02.06.10',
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
                                  labelText: 'Ano Exercício *',
                                ),
                                validator: (v) => int.tryParse(v ?? '') == null ? 'Ano inválido' : null,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _descricaoController,
                          decoration: const InputDecoration(
                            labelText: 'Descrição do Lançamento / Fonte de Receita *',
                            hintText: 'Ex: Repasse FPM - Fundo de Participação dos Municípios',
                          ),
                          validator: (v) => (v?.trim().length ?? 0) < 3 ? 'Informe a descrição' : null,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // --- Classificação e Tipo ---
                  _buildSectionCard(
                    theme: theme,
                    borderColor: borderColor,
                    title: '2. Classificação Orçamentária',
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _tipo,
                                decoration: const InputDecoration(
                                  labelText: 'Tipo de Operação *',
                                ),
                                items: LancamentoTipo.all.map((t) {
                                  return DropdownMenuItem(value: t, child: Text(t));
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) setState(() => _tipo = val);
                                },
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _categoria,
                                decoration: const InputDecoration(
                                  labelText: 'Categoria Orçamentária *',
                                ),
                                items: LancamentoCategoria.all.map((c) {
                                  return DropdownMenuItem(value: c, child: Text(c));
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) setState(() => _categoria = val);
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _fonteRecursoController,
                          decoration: const InputDecoration(
                            labelText: 'Fonte de Recursos / Destinação',
                            hintText: 'Ex: Fonte 1500 - Recursos Não Vinculados / Fonte 1540 - FUNDEB',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // --- Valores e Data ---
                  _buildSectionCard(
                    theme: theme,
                    borderColor: borderColor,
                    title: '3. Execução Orçamentária (Valores R\$)',
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _valorPrevistoController,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                decoration: const InputDecoration(
                                  labelText: 'Valor Previsto / Fixado (R\$) *',
                                  hintText: '0,00',
                                ),
                                validator: (v) => _parseCurrency(v ?? '') <= 0 ? 'Informe o valor previsto' : null,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: TextFormField(
                                controller: _valorRealizadoController,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                decoration: const InputDecoration(
                                  labelText: 'Valor Realizado / Arrecadado (R\$)',
                                  hintText: '0,00',
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: InkWell(
                                onTap: () => _pickDate(
                                  initial: _dataLancamento,
                                  onSelected: (d) => setState(() => _dataLancamento = d),
                                ),
                                child: InputDecorator(
                                  decoration: const InputDecoration(
                                    labelText: 'Data do Lançamento',
                                    suffixIcon: Icon(Icons.calendar_today_outlined),
                                  ),
                                  child: Text(
                                    _dataLancamento != null
                                        ? _dateFormat.format(_dataLancamento!)
                                        : 'Selecione a data',
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _observacoesController,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Observações / Notas Explicativas',
                            hintText: 'Lançamento referente ao repasse da 1ª parcela do mês...',
                          ),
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
