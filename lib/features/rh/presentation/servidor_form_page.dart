import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/theme/gmi_theme.dart';
import '../../licitacoes/data/licitacoes_repository.dart';
import '../../licitacoes/domain/licitacao.dart';
import '../data/servidores_repository.dart';
import '../domain/servidor.dart';

class ServidorFormPage extends StatefulWidget {
  const ServidorFormPage({
    super.key,
    required this.repository,
    required this.licitacoesRepository,
    required this.currentUser,
    this.existing,
  });

  final ServidoresRepository repository;
  final LicitacoesRepository licitacoesRepository;
  final UserProfile currentUser;
  final Servidor? existing;

  @override
  State<ServidorFormPage> createState() => _ServidorFormPageState();
}

class _ServidorFormPageState extends State<ServidorFormPage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _matriculaController;
  late final TextEditingController _nomeController;
  late final TextEditingController _cpfController;
  late final TextEditingController _cargoController;
  late final TextEditingController _secretariaController;
  late final TextEditingController _remuneracaoController;
  late final TextEditingController _emailController;
  late final TextEditingController _telefoneController;
  late final TextEditingController _observacoesController;

  String? _entidadeId;
  String _entidadeNome = '';
  late String _vinculo;
  late String _status;

  DateTime? _dataAdmissao;
  DateTime? _dataDesligamento;

  bool _isSaving = false;
  final _dateFormat = DateFormat('dd/MM/yyyy');

  @override
  void initState() {
    super.initState();
    final item = widget.existing;
    _matriculaController = TextEditingController(text: item?.matricula ?? '');
    _nomeController = TextEditingController(text: item?.nome ?? '');
    _cpfController = TextEditingController(text: item?.cpf ?? '');
    _cargoController = TextEditingController(text: item?.cargo ?? '');
    _secretariaController = TextEditingController(text: item?.secretariaLotacao ?? '');
    _remuneracaoController = TextEditingController(
      text: item != null && item.remuneracaoBase > 0 ? item.remuneracaoBase.toStringAsFixed(2) : '',
    );
    _emailController = TextEditingController(text: item?.emailContato ?? '');
    _telefoneController = TextEditingController(text: item?.telefoneContato ?? '');
    _observacoesController = TextEditingController(text: item?.observacoes ?? '');

    _entidadeId = item?.entidadeId.isNotEmpty == true ? item!.entidadeId : null;
    _entidadeNome = item?.entidadeNome ?? '';
    _vinculo = item?.vinculo ?? ServidorVinculo.all.first;
    _status = item?.status ?? ServidorStatus.all.first;
    _dataAdmissao = item?.dataAdmissao ?? DateTime.now();
    _dataDesligamento = item?.dataDesligamento;
  }

  @override
  void dispose() {
    _matriculaController.dispose();
    _nomeController.dispose();
    _cpfController.dispose();
    _cargoController.dispose();
    _secretariaController.dispose();
    _remuneracaoController.dispose();
    _emailController.dispose();
    _telefoneController.dispose();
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
      firstDate: DateTime(1950),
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
      await widget.repository.saveServidor(
        id: widget.existing?.id,
        matricula: _matriculaController.text,
        nome: _nomeController.text,
        cpf: _cpfController.text,
        cargo: _cargoController.text,
        vinculo: _vinculo,
        status: _status,
        entidadeId: _entidadeId!,
        entidadeNome: _entidadeNome,
        secretariaLotacao: _secretariaController.text,
        remuneracaoBase: _parseCurrency(_remuneracaoController.text),
        dataAdmissao: _dataAdmissao,
        dataDesligamento: _dataDesligamento,
        emailContato: _emailController.text,
        telefoneContato: _telefoneController.text,
        observacoes: _observacoesController.text,
        user: widget.currentUser,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.existing == null
                  ? 'Servidor cadastrado com sucesso!'
                  : 'Dados do servidor atualizados!',
            ),
          ),
        );
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao salvar servidor: $e')),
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
          widget.existing == null ? 'Cadastrar Novo Servidor' : 'Editar Servidor',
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
                    title: '1. Identificação do Servidor & Lotação',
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
                              flex: 1,
                              child: TextFormField(
                                controller: _matriculaController,
                                decoration: const InputDecoration(
                                  labelText: 'Matrícula *',
                                  hintText: 'Ex: 2025-012',
                                ),
                                validator: (v) => (v?.trim().length ?? 0) < 1 ? 'Obrigatório' : null,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              flex: 2,
                              child: TextFormField(
                                controller: _nomeController,
                                decoration: const InputDecoration(
                                  labelText: 'Nome Completo *',
                                ),
                                validator: (v) => (v?.trim().length ?? 0) < 2 ? 'Obrigatório' : null,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              flex: 1,
                              child: TextFormField(
                                controller: _cpfController,
                                decoration: const InputDecoration(
                                  labelText: 'CPF *',
                                  hintText: '000.000.000-00',
                                ),
                                validator: (v) => (v?.trim().length ?? 0) < 11 ? 'CPF inválido' : null,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // --- Cargo e Vínculo ---
                  _buildSectionCard(
                    theme: theme,
                    borderColor: borderColor,
                    title: '2. Cargo, Vínculo & Remuneração',
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _cargoController,
                                decoration: const InputDecoration(
                                  labelText: 'Cargo / Função *',
                                  hintText: 'Ex: Engenheiro Civil, Professor, Assessor...',
                                ),
                                validator: (v) => (v?.trim().length ?? 0) < 2 ? 'Obrigatório' : null,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: TextFormField(
                                controller: _secretariaController,
                                decoration: const InputDecoration(
                                  labelText: 'Secretaria / Setor de Lotação',
                                  hintText: 'Ex: Secretaria de Saúde, Gabinete...',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _vinculo,
                                decoration: const InputDecoration(
                                  labelText: 'Tipo de Vínculo *',
                                ),
                                items: ServidorVinculo.all.map((v) {
                                  return DropdownMenuItem(value: v, child: Text(v));
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) setState(() => _vinculo = val);
                                },
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _status,
                                decoration: const InputDecoration(
                                  labelText: 'Situação Funcional *',
                                ),
                                items: ServidorStatus.all.map((s) {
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
                                controller: _remuneracaoController,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                decoration: const InputDecoration(
                                  labelText: 'Remuneração Base (R\$)',
                                  hintText: '0,00',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // --- Datas e Contato ---
                  _buildSectionCard(
                    theme: theme,
                    borderColor: borderColor,
                    title: '3. Datas de Entrada/Saída & Contatos',
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: () => _pickDate(
                                  initial: _dataAdmissao,
                                  onSelected: (d) => setState(() => _dataAdmissao = d),
                                ),
                                child: InputDecorator(
                                  decoration: const InputDecoration(
                                    labelText: 'Data de Admissão',
                                    suffixIcon: Icon(Icons.calendar_today_outlined),
                                  ),
                                  child: Text(
                                    _dataAdmissao != null
                                        ? _dateFormat.format(_dataAdmissao!)
                                        : 'Selecione a data',
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: InkWell(
                                onTap: () => _pickDate(
                                  initial: _dataDesligamento,
                                  onSelected: (d) => setState(() => _dataDesligamento = d),
                                ),
                                child: InputDecorator(
                                  decoration: const InputDecoration(
                                    labelText: 'Data de Desligamento (se houver)',
                                    suffixIcon: Icon(Icons.calendar_today_outlined),
                                  ),
                                  child: Text(
                                    _dataDesligamento != null
                                        ? _dateFormat.format(_dataDesligamento!)
                                        : 'Nenhuma / Em atividade',
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _emailController,
                                decoration: const InputDecoration(
                                  labelText: 'E-mail Funcional / Contato',
                                  hintText: 'servidor@municipio.gov.br',
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: TextFormField(
                                controller: _telefoneController,
                                decoration: const InputDecoration(
                                  labelText: 'Telefone de Contato',
                                  hintText: '(00) 90000-0000',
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
                            labelText: 'Observações / Portaria de Lotação',
                            hintText: 'Nomeado pela Portaria nº 045/2025...',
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
