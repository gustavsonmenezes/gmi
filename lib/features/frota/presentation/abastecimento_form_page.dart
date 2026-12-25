import 'package:flutter/material.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/storage/document_uploader_widget.dart';
import '../../../core/theme/gmi_theme.dart';
import '../../licitacoes/data/licitacoes_repository.dart';
import '../../licitacoes/domain/licitacao.dart';
import '../data/frota_repository.dart';
import '../domain/abastecimento.dart';
import '../domain/veiculo.dart';

class VeiculoFormPage extends StatefulWidget {
  const VeiculoFormPage({
    super.key,
    required this.repository,
    required this.licitacoesRepository,
    required this.currentUser,
    this.existing,
  });

  final FrotaRepository repository;
  final LicitacoesRepository licitacoesRepository;
  final UserProfile currentUser;
  final Veiculo? existing;

  @override
  State<VeiculoFormPage> createState() => _VeiculoFormPageState();
}

class _VeiculoFormPageState extends State<VeiculoFormPage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _placaController;
  late final TextEditingController _modeloController;
  late final TextEditingController _secretariaController;
  late final TextEditingController _kmController;
  late final TextEditingController _anoController;

  String? _entidadeId;
  String _entidadeNome = '';
  late String _categoria;
  late String _combustivelTipo;
  bool _ativo = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final item = widget.existing;
    _placaController = TextEditingController(text: item?.placa ?? '');
    _modeloController = TextEditingController(text: item?.modelo ?? '');
    _secretariaController = TextEditingController(text: item?.secretariaLotacao ?? '');
    _kmController = TextEditingController(
      text: item != null ? item.quilometragemAtual.toStringAsFixed(1) : '0',
    );
    _anoController = TextEditingController(
      text: (item?.anoModelo ?? DateTime.now().year).toString(),
    );

    _entidadeId = item?.entidadeId.isNotEmpty == true ? item!.entidadeId : null;
    _entidadeNome = item?.entidadeNome ?? '';
    _categoria = item?.categoria ?? VeiculoCategoria.all.first;
    _combustivelTipo = item?.combustivelTipo ?? CombustivelTipo.all.first;
    _ativo = item?.ativo ?? true;
  }

  @override
  void dispose() {
    _placaController.dispose();
    _modeloController.dispose();
    _secretariaController.dispose();
    _kmController.dispose();
    _anoController.dispose();
    super.dispose();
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
      await widget.repository.saveVeiculo(
        id: widget.existing?.id,
        placa: _placaController.text,
        modelo: _modeloController.text,
        categoria: _categoria,
        combustivelTipo: _combustivelTipo,
        secretariaLotacao: _secretariaController.text,
        entidadeId: _entidadeId!,
        entidadeNome: _entidadeNome,
        quilometragemAtual: double.tryParse(_kmController.text.trim()) ?? 0,
        ativo: _ativo,
        anoModelo: int.tryParse(_anoController.text.trim()) ?? DateTime.now().year,
        user: widget.currentUser,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.existing == null
                  ? 'Veículo cadastrado na frota com sucesso!'
                  : 'Dados do veículo atualizados!',
            ),
          ),
        );
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao salvar veículo: $e')),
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
          widget.existing == null ? 'Novo Veículo na Frota' : 'Editar Veículo',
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
              label: Text(_isSaving ? 'Salvando...' : 'Salvar Veículo'),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Form(
              key: _formKey,
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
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
                            controller: _placaController,
                            decoration: const InputDecoration(
                              labelText: 'Placa do Veículo *',
                              hintText: 'Ex: BRA2E19',
                            ),
                            validator: (v) => (v?.trim().length ?? 0) < 3 ? 'Placa inválida' : null,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          flex: 2,
                          child: TextFormField(
                            controller: _modeloController,
                            decoration: const InputDecoration(
                              labelText: 'Modelo / Fabricante *',
                              hintText: 'Ex: Mercedes Sprinter Ambulância',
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
                              labelText: 'Ano Modelo',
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
                            isExpanded: true,
                            initialValue: _categoria,
                            decoration: const InputDecoration(
                              labelText: 'Categoria do Veículo *',
                            ),
                            items: VeiculoCategoria.all.map((c) {
                              return DropdownMenuItem(
                                value: c,
                                child: Text(c, overflow: TextOverflow.ellipsis),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) setState(() => _categoria = val);
                            },
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            isExpanded: true,
                            initialValue: _combustivelTipo,
                            decoration: const InputDecoration(
                              labelText: 'Combustível Principal *',
                            ),
                            items: CombustivelTipo.all.map((c) {
                              return DropdownMenuItem(
                                value: c,
                                child: Text(c, overflow: TextOverflow.ellipsis),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) setState(() => _combustivelTipo = val);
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
                            controller: _secretariaController,
                            decoration: const InputDecoration(
                              labelText: 'Secretaria / Setor de Lotação',
                              hintText: 'Ex: Secretaria Municipal de Saúde',
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          flex: 1,
                          child: TextFormField(
                            controller: _kmController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'KM / Horímetro Atual *',
                              hintText: '0,0',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SwitchListTile(
                      value: _ativo,
                      onChanged: (v) => setState(() => _ativo = v),
                      title: const Text('Veículo Ativo na Frota'),
                      subtitle: const Text('Disponível para requisições de abastecimento e uso.'),
                      activeTrackColor: GmiColors.primaryBlue,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AbastecimentoFormPage extends StatefulWidget {
  const AbastecimentoFormPage({
    super.key,
    required this.repository,
    required this.licitacoesRepository,
    required this.currentUser,
    this.existing,
  });

  final FrotaRepository repository;
  final LicitacoesRepository licitacoesRepository;
  final UserProfile currentUser;
  final Abastecimento? existing;

  @override
  State<AbastecimentoFormPage> createState() => _AbastecimentoFormPageState();
}

class _AbastecimentoFormPageState extends State<AbastecimentoFormPage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _motoristaNomeController;
  late final TextEditingController _motoristaCpfController;
  late final TextEditingController _postoNomeController;
  late final TextEditingController _postoCnpjController;
  late final TextEditingController _litrosController;
  late final TextEditingController _valorLitroController;
  late final TextEditingController _valorTotalController;
  late final TextEditingController _kmAnteriorController;
  late final TextEditingController _kmAtualController;
  late final TextEditingController _observacoesController;
  late final TextEditingController _anexoUrlController;
  late final TextEditingController _anexoNomeController;

  Veiculo? _selectedVeiculo;
  String? _licitacaoId;
  late String _combustivelTipo;
  DateTime? _dataAbastecimento;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final item = widget.existing;
    _motoristaNomeController = TextEditingController(text: item?.motoristaNome ?? '');
    _motoristaCpfController = TextEditingController(text: item?.motoristaCpf ?? '');
    _postoNomeController = TextEditingController(text: item?.postoNome ?? 'Posto Conveniado');
    _postoCnpjController = TextEditingController(text: item?.postoCnpj ?? '');
    _litrosController = TextEditingController(
      text: item != null && item.litros > 0 ? item.litros.toStringAsFixed(2) : '',
    );
    _valorLitroController = TextEditingController(
      text: item != null && item.valorLitro > 0 ? item.valorLitro.toStringAsFixed(2) : '',
    );
    _valorTotalController = TextEditingController(
      text: item != null && item.valorTotal > 0 ? item.valorTotal.toStringAsFixed(2) : '',
    );
    _kmAnteriorController = TextEditingController(
      text: item != null ? item.kmAnterior.toStringAsFixed(1) : '0',
    );
    _kmAtualController = TextEditingController(
      text: item != null ? item.kmAtual.toStringAsFixed(1) : '0',
    );
    _observacoesController = TextEditingController(text: item?.observacoes ?? '');
    _anexoUrlController = TextEditingController(text: item?.anexoUrl ?? '');
    _anexoNomeController = TextEditingController(text: item?.anexoNome ?? '');

    _combustivelTipo = item?.combustivelTipo ?? CombustivelTipo.all.first;
    _licitacaoId = item?.licitacaoVinculadaId.isNotEmpty == true ? item!.licitacaoVinculadaId : null;
    _dataAbastecimento = item?.dataAbastecimento ?? DateTime.now();

    _litrosController.addListener(_recalculateTotal);
    _valorLitroController.addListener(_recalculateTotal);
  }

  void _recalculateTotal() {
    final litros = double.tryParse(_litrosController.text.replaceAll(',', '.')) ?? 0;
    final valorLitro = double.tryParse(_valorLitroController.text.replaceAll(',', '.')) ?? 0;
    if (litros > 0 && valorLitro > 0) {
      _valorTotalController.text = (litros * valorLitro).toStringAsFixed(2);
    }
  }

  @override
  void dispose() {
    _motoristaNomeController.dispose();
    _motoristaCpfController.dispose();
    _postoNomeController.dispose();
    _postoCnpjController.dispose();
    _litrosController.dispose();
    _valorLitroController.dispose();
    _valorTotalController.dispose();
    _kmAnteriorController.dispose();
    _kmAtualController.dispose();
    _observacoesController.dispose();
    _anexoUrlController.dispose();
    _anexoNomeController.dispose();
    super.dispose();
  }

  double _parseNum(String raw) {
    final clean = raw.trim().replaceAll('.', '').replaceAll(',', '.');
    return double.tryParse(clean) ?? 0;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedVeiculo == null && widget.existing == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecione um veículo da frota.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final veiculoId = _selectedVeiculo?.id ?? widget.existing?.veiculoId ?? '';
      final veiculoPlaca = _selectedVeiculo?.placa ?? widget.existing?.veiculoPlaca ?? '';
      final veiculoModelo = _selectedVeiculo?.modelo ?? widget.existing?.veiculoModelo ?? '';

      await widget.repository.saveAbastecimento(
        id: widget.existing?.id,
        veiculoId: veiculoId,
        veiculoPlaca: veiculoPlaca,
        veiculoModelo: veiculoModelo,
        motoristaNome: _motoristaNomeController.text,
        motoristaCpf: _motoristaCpfController.text,
        postoNome: _postoNomeController.text,
        postoCnpj: _postoCnpjController.text,
        combustivelTipo: _combustivelTipo,
        litros: _parseNum(_litrosController.text),
        valorLitro: _parseNum(_valorLitroController.text),
        valorTotal: _parseNum(_valorTotalController.text),
        kmAnterior: _parseNum(_kmAnteriorController.text),
        kmAtual: _parseNum(_kmAtualController.text),
        dataAbastecimento: _dataAbastecimento,
        licitacaoVinculadaId: _licitacaoId ?? '',
        observacoes: _observacoesController.text,
        anexoUrl: _anexoUrlController.text,
        anexoNome: _anexoNomeController.text,
        user: widget.currentUser,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.existing == null
                  ? 'Abastecimento registrado e KM do veículo atualizada!'
                  : 'Registro de abastecimento atualizado!',
            ),
          ),
        );
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao salvar abastecimento: $e')),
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

    final kmAnt = _parseNum(_kmAnteriorController.text);
    final kmAtu = _parseNum(_kmAtualController.text);
    final lit = _parseNum(_litrosController.text);
    final kmRodados = kmAtu > kmAnt ? kmAtu - kmAnt : 0.0;
    final mediaKmLiter = (kmRodados > 0 && lit > 0) ? kmRodados / lit : 0.0;
    final isSuspeito = mediaKmLiter > 0 && mediaKmLiter < 4.5;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existing == null ? 'Novo Registro de Abastecimento' : 'Editar Abastecimento',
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
              label: Text(_isSaving ? 'Salvando...' : 'Salvar Abastecimento'),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // --- Veículo & Condutor ---
                  _buildSectionCard(
                    theme: theme,
                    borderColor: borderColor,
                    title: '1. Veículo & Motorista Responsável',
                    child: Column(
                      children: [
                        StreamBuilder<List<Veiculo>>(
                          stream: widget.repository.watchVeiculos(),
                          builder: (context, snapshot) {
                            final veiculos = snapshot.data ?? [];
                            return DropdownButtonFormField<String>(
                              isExpanded: true,
                              initialValue: _selectedVeiculo?.id ?? widget.existing?.veiculoId,
                              decoration: const InputDecoration(
                                labelText: 'Veículo da Frota *',
                              ),
                              items: veiculos.map((v) {
                                return DropdownMenuItem(
                                  value: v.id,
                                  child: Text(
                                    '${v.placa} — ${v.modelo} (${v.secretariaLotacao})',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                );
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  final v = veiculos.firstWhere((item) => item.id == val);
                                  setState(() {
                                    _selectedVeiculo = v;
                                    _combustivelTipo = v.combustivelTipo;
                                    _kmAnteriorController.text = v.quilometragemAtual.toStringAsFixed(1);
                                  });
                                }
                              },
                              validator: (v) => v == null || v.isEmpty ? 'Selecione um veículo' : null,
                            );
                          },
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: TextFormField(
                                controller: _motoristaNomeController,
                                decoration: const InputDecoration(
                                  labelText: 'Nome do Motorista / Condutor *',
                                ),
                                validator: (v) => (v?.trim().length ?? 0) < 2 ? 'Obrigatório' : null,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              flex: 1,
                              child: TextFormField(
                                controller: _motoristaCpfController,
                                decoration: const InputDecoration(
                                  labelText: 'CPF do Condutor *',
                                  hintText: '000.000.000-00',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // --- Abastecimento e Média KM/L ---
                  _buildSectionCard(
                    theme: theme,
                    borderColor: borderColor,
                    title: '2. Litros, Valores & Média KM/L (Cálculo em Tempo Real)',
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                isExpanded: true,
                                initialValue: _combustivelTipo,
                                decoration: const InputDecoration(
                                  labelText: 'Combustível Abastecido *',
                                ),
                                items: CombustivelTipo.all.map((c) {
                                  return DropdownMenuItem(
                                    value: c,
                                    child: Text(c, overflow: TextOverflow.ellipsis),
                                  );
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) setState(() => _combustivelTipo = val);
                                },
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: TextFormField(
                                controller: _litrosController,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                decoration: const InputDecoration(
                                  labelText: 'Litros Abastecidos *',
                                  hintText: '0,0',
                                ),
                                validator: (v) => _parseNum(v ?? '') <= 0 ? 'Informe os litros' : null,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _valorLitroController,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                decoration: const InputDecoration(
                                  labelText: 'Valor por Litro (R\$) *',
                                  hintText: '5,89',
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: TextFormField(
                                controller: _valorTotalController,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                decoration: const InputDecoration(
                                  labelText: 'Valor Total (R\$) *',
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
                              child: TextFormField(
                                controller: _kmAnteriorController,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                decoration: const InputDecoration(
                                  labelText: 'KM Anterior',
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: TextFormField(
                                controller: _kmAtualController,
                                onChanged: (_) => setState(() {}),
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                decoration: const InputDecoration(
                                  labelText: 'KM Atual no Abastecimento *',
                                ),
                                validator: (v) => _parseNum(v ?? '') <= 0 ? 'Informe o KM atual' : null,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        // Box de Alerta da Média KM/L em tempo real
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isSuspeito
                                ? GmiColors.danger.withValues(alpha: 0.12)
                                : GmiColors.primaryBlue.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSuspeito ? GmiColors.danger : GmiColors.primaryBlue,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                isSuspeito ? Icons.warning_amber_rounded : Icons.speed_outlined,
                                color: isSuspeito ? GmiColors.danger : GmiColors.primaryBlue,
                                size: 28,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Média Calculada: ${mediaKmLiter.toStringAsFixed(2)} KM/L (Distância: ${kmRodados.toStringAsFixed(1)} KM)',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: isSuspeito ? GmiColors.danger : GmiColors.primaryBlue,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      isSuspeito
                                          ? '⚠️ Alerta de Consumo Elevado / Suspeito (Média abaixo de 4.5 KM/L). Verifique se houve vazamento ou motor ligado parado.'
                                          : 'Consumo dentro do padrão esperado para veículos e máquinas municipais.',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // --- Posto & Licitação Vinculada ---
                  _buildSectionCard(
                    theme: theme,
                    borderColor: borderColor,
                    title: '3. Posto Credenciado & Licitação de Combustível',
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: TextFormField(
                                controller: _postoNomeController,
                                decoration: const InputDecoration(
                                  labelText: 'Posto de Combustível Conveniado *',
                                  hintText: 'Razão social do posto fornecedor',
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              flex: 1,
                              child: TextFormField(
                                controller: _postoCnpjController,
                                decoration: const InputDecoration(
                                  labelText: 'CNPJ do Posto',
                                  hintText: '00.000.000/0001-00',
                                ),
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
                              isExpanded: true,
                              initialValue: _licitacaoId,
                              decoration: const InputDecoration(
                                labelText: 'Licitação do Contrato de Combustível (Opcional)',
                              ),
                              items: [
                                const DropdownMenuItem<String?>(
                                  value: null,
                                  child: Text('Sem licitação vinculada / Compra direta', overflow: TextOverflow.ellipsis),
                                ),
                                ...licitacoes.map((l) {
                                  return DropdownMenuItem<String?>(
                                    value: l.id,
                                    child: Text(
                                      'Proc. ${l.numeroProcesso} (${l.ano}) - ${l.fornecedorNome}',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  );
                                }),
                              ],
                              onChanged: (val) {
                                setState(() => _licitacaoId = val);
                              },
                            );
                          },
                        ),
                        const SizedBox(height: 16),
                        DocumentUploaderWidget(
                          folder: 'combustivel',
                          label: 'COMPROVANTE / REQUISIÇÃO DO ABASTECIMENTO (GED NO FIREBASE STORAGE)',
                          initialUrl: _anexoUrlController.text,
                          initialFileName: _anexoNomeController.text,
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
