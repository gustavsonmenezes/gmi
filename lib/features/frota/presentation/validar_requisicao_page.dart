import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/gmi_theme.dart';
import '../data/frota_repository.dart';
import '../domain/requisicao_abastecimento.dart';

class ValidarRequisicaoPage extends StatefulWidget {
  const ValidarRequisicaoPage({
    super.key,
    required this.repository,
    this.initialPin,
  });

  final FrotaRepository repository;
  final String? initialPin;

  @override
  State<ValidarRequisicaoPage> createState() => _ValidarRequisicaoPageState();
}

class _ValidarRequisicaoPageState extends State<ValidarRequisicaoPage> {
  final _pinController = TextEditingController();
  final _postoNomeController = TextEditingController(text: 'Posto Conveniado');
  final _postoCnpjController = TextEditingController();
  final _litrosController = TextEditingController();
  final _valorLitroController = TextEditingController();
  final _kmAtualController = TextEditingController();

  RequisicaoAbastecimento? _foundRequisicao;
  bool _isSearching = false;
  bool _isFulfilling = false;
  String? _errorMessage;
  final _dateFormat = DateFormat('dd/MM/yyyy HH:mm');

  @override
  void initState() {
    super.initState();
    if (widget.initialPin != null && widget.initialPin!.isNotEmpty) {
      _pinController.text = widget.initialPin!;
      _searchRequisicao();
    }
  }

  @override
  void dispose() {
    _pinController.dispose();
    _postoNomeController.dispose();
    _postoCnpjController.dispose();
    _litrosController.dispose();
    _valorLitroController.dispose();
    _kmAtualController.dispose();
    super.dispose();
  }

  Future<void> _searchRequisicao() async {
    final query = _pinController.text.trim();
    if (query.isEmpty) return;

    setState(() {
      _isSearching = true;
      _errorMessage = null;
      _foundRequisicao = null;
    });

    try {
      final result = await widget.repository.getRequisicaoByPinOrId(query);
      setState(() {
        _foundRequisicao = result;
        if (result == null) {
          _errorMessage = 'Nenhuma requisição de abastecimento foi encontrada com este código PIN.';
        } else if (result.isUtilizado) {
          _errorMessage = '🔴 REQUISIÇÃO JÁ UTILIZADA em ${_dateFormat.format(result.dataUtilizacao ?? DateTime.now())} no posto ${result.postoNome}.';
        } else if (result.isExpirado) {
          _errorMessage = '🔴 REQUISIÇÃO EXPIRADA! A data limite era ${_dateFormat.format(result.validadeData)}.';
        }
      });
    } catch (e) {
      setState(() => _errorMessage = 'Erro ao consultar requisição: $e');
    } finally {
      setState(() => _isSearching = false);
    }
  }

  Future<void> _confirmFulfill() async {
    final req = _foundRequisicao;
    if (req == null || !req.isPendente) return;

    final litros = double.tryParse(_litrosController.text.replaceAll(',', '.')) ?? 0;
    final valorLitro = double.tryParse(_valorLitroController.text.replaceAll(',', '.')) ?? 0;
    final kmAtual = double.tryParse(_kmAtualController.text.replaceAll(',', '.')) ?? 0;

    if (litros <= 0 || valorLitro <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe a quantidade de litros e o valor por litro.')),
      );
      return;
    }

    if (litros > req.cotaMaximaLitros * 1.1) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('⚠️ Quantidade (${litros}L) excede a cota autorizada na requisição (${req.cotaMaximaLitros}L)!'),
        ),
      );
      return;
    }

    setState(() => _isFulfilling = true);
    try {
      await widget.repository.fulfillRequisicao(
        requisicao: req,
        postoNome: _postoNomeController.text,
        postoCnpj: _postoCnpjController.text,
        litrosAbastecidos: litros,
        valorLitro: valorLitro,
        kmAtual: kmAtual,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: GmiColors.success,
            content: Text('⚡ ABASTECIMENTO CONFIRMADO E REGISTRADO NO GMI COM SUCESSO!'),
          ),
        );
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao confirmar abastecimento: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isFulfilling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = isDark ? GmiColors.darkBorder : GmiColors.lightBorder;

    final req = _foundRequisicao;
    final isAuthorized = req != null && req.isPendente;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Validação de Requisição (Posto / Maquininha)'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Campo de Busca por PIN ou QR Code
                Container(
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
                        'Digite os 6 dígitos do PIN ou leia o QR Code:',
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _pinController,
                              keyboardType: TextInputType.number,
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 1.5),
                              decoration: const InputDecoration(
                                hintText: 'Ex: 841923',
                                prefixIcon: Icon(Icons.pin),
                              ),
                              onSubmitted: (_) => _searchRequisicao(),
                            ),
                          ),
                          const SizedBox(width: 12),
                          ElevatedButton.icon(
                            onPressed: _isSearching ? null : _searchRequisicao,
                            icon: _isSearching
                                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                : const Icon(Icons.search),
                            label: const Text('Validar'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Exibição de Mensagem de Erro / Recusa
                if (_errorMessage != null)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: GmiColors.danger.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: GmiColors.danger),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline, color: GmiColors.danger, size: 24),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: const TextStyle(color: GmiColors.danger, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Exibição da Requisição Autorizada para Abastecer
                if (isAuthorized)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: theme.cardColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: GmiColors.success, width: 1.5),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: GmiColors.success.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.check_circle, color: GmiColors.success, size: 24),
                              SizedBox(width: 10),
                              Text(
                                '🟢 ABASTECIMENTO AUTORIZADO!',
                                style: TextStyle(color: GmiColors.success, fontWeight: FontWeight.w900, fontSize: 15),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text('Veículo: ${req.veiculoPlaca} — ${req.veiculoModelo} (${req.secretariaLotacao})', style: const TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text('Motorista: ${req.motoristaNome} (${req.motoristaCpf})'),
                        const SizedBox(height: 4),
                        Text('Combustível Autorizado: ${req.combustivelTipo} (Cota Máxima: ${req.cotaMaximaLitros.toStringAsFixed(0)} L)', style: const TextStyle(color: GmiColors.primaryBlue, fontWeight: FontWeight.bold)),
                        const Divider(height: 24),

                        Text('Preencha os dados do abastecimento realizado:', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _postoNomeController,
                          decoration: const InputDecoration(labelText: 'Posto Conveniado (Razão Social) *'),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _litrosController,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                decoration: const InputDecoration(labelText: 'Litros Colocados *', hintText: '0,0'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _valorLitroController,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                decoration: const InputDecoration(labelText: 'Valor por Litro (R\$) *', hintText: '5,89'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _kmAtualController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'KM / Odômetro Atual na Bomba', hintText: '45450,0'),
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: GmiColors.success,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          onPressed: _isFulfilling ? null : _confirmFulfill,
                          icon: _isFulfilling
                              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.local_gas_station),
                          label: const Text('⛽ CONFIRMAR ABASTECIMENTO NA BOMBA', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
