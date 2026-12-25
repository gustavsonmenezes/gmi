import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/theme/gmi_theme.dart';
import '../../../core/utils/csv_exporter.dart';
import '../../../core/utils/document_launcher.dart';
import '../../../core/utils/gmi_document_pdf_generator.dart';
import '../../../core/widgets/gmi_compact_date_range_picker.dart';
import '../../licitacoes/data/licitacoes_repository.dart';
import '../data/frota_repository.dart';
import '../domain/abastecimento.dart';
import '../domain/requisicao_abastecimento.dart';
import '../domain/veiculo.dart';
import 'abastecimento_form_page.dart';
import 'requisicao_ticket_dialog.dart';
import 'validar_requisicao_page.dart';

class FrotaPage extends StatefulWidget {
  const FrotaPage({
    super.key,
    required this.repository,
    required this.licitacoesRepository,
    required this.currentUser,
  });

  final FrotaRepository repository;
  final LicitacoesRepository licitacoesRepository;
  final UserProfile currentUser;

  @override
  State<FrotaPage> createState() => _FrotaPageState();
}

class _FrotaPageState extends State<FrotaPage> {
  final _searchController = TextEditingController();
  final _currencyFormat = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: 'R\$',
  );
  final _dateFormat = DateFormat('dd/MM/yyyy');

  int _selectedTab = 0; // 0 = Frota de Veículos, 1 = Histórico de Abastecimentos
  String _categoriaFilter = 'Todos';
  DateTimeRange? _selectedDateRange;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _pickDateRange() async {
    final picked = await showGmiCompactDateRangePicker(
      context: context,
      initialRange: _selectedDateRange,
    );
    if (picked != null) {
      setState(() => _selectedDateRange = picked);
    }
  }

  Future<void> _openVeiculoForm({Veiculo? existing}) async {
    await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => VeiculoFormPage(
          repository: widget.repository,
          licitacoesRepository: widget.licitacoesRepository,
          currentUser: widget.currentUser,
          existing: existing,
        ),
      ),
    );
  }

  Future<void> _openAbastecimentoForm({Abastecimento? existing}) async {
    await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => AbastecimentoFormPage(
          repository: widget.repository,
          licitacoesRepository: widget.licitacoesRepository,
          currentUser: widget.currentUser,
          existing: existing,
        ),
      ),
    );
  }

  Future<void> _openValidarPage() async {
    await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => ValidarRequisicaoPage(
          repository: widget.repository,
        ),
      ),
    );
  }

  Future<void> _openGerarRequisicaoDialog(List<Veiculo> veiculos) async {
    if (veiculos.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cadastre pelo menos um veículo antes de gerar requisições.')),
      );
      return;
    }

    Veiculo? selectedVeiculo = veiculos.first;
    final motoristaNomeCtrl = TextEditingController();
    final motoristaCpfCtrl = TextEditingController();
    final cotaCtrl = TextEditingController(text: '50');

    final created = await showDialog<RequisicaoAbastecimento?>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.qr_code, color: GmiColors.primaryBlue),
              SizedBox(width: 10),
              Text('Gerar Requisição Digital com PIN & QR Code'),
            ],
          ),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                StatefulBuilder(
                  builder: (context, setDialogState) {
                    return DropdownButtonFormField<Veiculo>(
                      initialValue: selectedVeiculo,
                      decoration: const InputDecoration(labelText: 'Veículo *'),
                      items: veiculos.map((v) {
                        return DropdownMenuItem(
                          value: v,
                          child: Text('${v.placa} — ${v.modelo} (${v.secretariaLotacao})'),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) setDialogState(() => selectedVeiculo = val);
                      },
                    );
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: motoristaNomeCtrl,
                  decoration: const InputDecoration(labelText: 'Nome do Motorista / Condutor *'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: motoristaCpfCtrl,
                  decoration: const InputDecoration(labelText: 'CPF do Motorista *', hintText: '000.000.000-00'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: cotaCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Cota Máxima em Litros *', hintText: '50'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (motoristaNomeCtrl.text.trim().isEmpty) return;
                final req = await widget.repository.createRequisicao(
                  veiculo: selectedVeiculo!,
                  motoristaNome: motoristaNomeCtrl.text,
                  motoristaCpf: motoristaCpfCtrl.text,
                  cotaMaximaLitros: double.tryParse(cotaCtrl.text) ?? 50,
                  user: widget.currentUser,
                );
                if (context.mounted) {
                  Navigator.of(context).pop(req);
                }
              },
              child: const Text('Gerar Ticket & QR Code'),
            ),
          ],
        );
      },
    );

    if (created != null && mounted) {
      showDialog(
        context: context,
        builder: (_) => RequisicaoTicketDialog(requisicao: created),
      );
    }
  }

  Future<void> _exportarCsvVeiculos(List<Veiculo> veiculos) async {
    final headers = [
      'Placa',
      'Modelo',
      'Categoria',
      'Combustível',
      'Secretaria / Lotação',
      'Entidade',
      'KM/Horímetro Atual',
      'Status',
    ];

    final rows = veiculos.map((v) {
      return [
        v.placa,
        v.modelo,
        v.categoria,
        v.combustivelTipo,
        v.secretariaLotacao,
        v.entidadeNome,
        v.quilometragemAtual.toStringAsFixed(1),
        v.ativo ? 'Ativo' : 'Inativo',
      ];
    }).toList();

    final success = await CsvExporter.exportCsv(
      fileName: 'frota_veiculos_${DateTime.now().millisecondsSinceEpoch}.csv',
      headers: headers,
      rows: rows,
    );

    if (mounted && success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Relatório CSV de veículos gerado com sucesso!')),
      );
    }
  }

  Future<void> _exportarCsvAbastecimentos(List<Abastecimento> abastecimentos) async {
    final headers = [
      'Placa',
      'Modelo',
      'Motorista',
      'CPF Motorista',
      'Posto Conveniado',
      'Combustível',
      'Litros',
      'Valor Litro (R\$)',
      'Valor Total (R\$)',
      'KM Anterior',
      'KM Atual',
      'Média (KM/L)',
      'Data Abastecimento',
    ];

    final rows = abastecimentos.map((a) {
      return [
        a.veiculoPlaca,
        a.veiculoModelo,
        a.motoristaNome,
        a.motoristaCpf,
        a.postoNome,
        a.combustivelTipo,
        a.litros.toStringAsFixed(2),
        a.valorLitro.toStringAsFixed(2),
        a.valorTotal.toStringAsFixed(2),
        a.kmAnterior.toStringAsFixed(1),
        a.kmAtual.toStringAsFixed(1),
        a.mediaKmLiter.toStringAsFixed(2),
        a.dataAbastecimento != null ? _dateFormat.format(a.dataAbastecimento!) : '',
      ];
    }).toList();

    final success = await CsvExporter.exportCsv(
      fileName: 'relatorio_abastecimentos_${DateTime.now().millisecondsSinceEpoch}.csv',
      headers: headers,
      rows: rows,
    );

    if (mounted && success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Relatório CSV de abastecimentos gerado com sucesso!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = isDark ? GmiColors.darkBorder : GmiColors.lightBorder;
    final canEdit = widget.currentUser.canEditLicitacoes;

    return StreamBuilder<List<Veiculo>>(
      stream: widget.repository.watchVeiculos(),
      builder: (context, veiculosSnap) {
        final veiculos = veiculosSnap.data ?? [];

        return StreamBuilder<List<Abastecimento>>(
          stream: widget.repository.watchAbastecimentos(),
          builder: (context, abastecimentosSnap) {
            final abastecimentos = abastecimentosSnap.data ?? [];
            final query = _searchController.text.trim().toLowerCase();

            // Filtragem de Veículos
            final filteredVeiculos = veiculos.where((v) {
              final matchesQuery = query.isEmpty ||
                  v.placa.toLowerCase().contains(query) ||
                  v.modelo.toLowerCase().contains(query) ||
                  v.secretariaLotacao.toLowerCase().contains(query);
              final matchesCategoria = _categoriaFilter == 'Todos' || v.categoria == _categoriaFilter;
              return matchesQuery && matchesCategoria;
            }).toList();

            // Filtragem de Abastecimentos
            final filteredAbastecimentos = abastecimentos.where((a) {
              final matchesQuery = query.isEmpty ||
                  a.veiculoPlaca.toLowerCase().contains(query) ||
                  a.motoristaNome.toLowerCase().contains(query) ||
                  a.postoNome.toLowerCase().contains(query) ||
                  a.veiculoModelo.toLowerCase().contains(query);

              final dateToCompare = a.dataAbastecimento ?? a.createdAt;
              final matchesDate = _selectedDateRange == null ||
                  (dateToCompare != null &&
                      dateToCompare.isAfter(_selectedDateRange!.start.subtract(const Duration(days: 1))) &&
                      dateToCompare.isBefore(_selectedDateRange!.end.add(const Duration(days: 1))));

              return matchesQuery && matchesDate;
            }).toList();

            // KPIs
            final veiculosAtivosCount = veiculos.where((v) => v.ativo).length;
            final litrosTotais = filteredAbastecimentos.fold<double>(0, (sum, a) => sum + a.litros);
            final custoTotal = filteredAbastecimentos.fold<double>(0, (sum, a) => sum + a.valorTotal);
            final suspeitosCount = filteredAbastecimentos.where((a) => a.isSuspeitoConsumo).length;

            return Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Frota Municipal & Controle de Combustível',
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Gestão de veículos, cotas de abastecimento, cálculo de média KM/L e prevenção de desperdício.',
                                style: theme.textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                        Row(
                          children: [
                            OutlinedButton.icon(
                              onPressed: () => _selectedTab == 0
                                  ? _exportarCsvVeiculos(filteredVeiculos)
                                  : _exportarCsvAbastecimentos(filteredAbastecimentos),
                              icon: const Icon(Icons.table_chart_outlined, size: 18),
                              label: const Text('Exportar CSV'),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton.icon(
                              onPressed: () => _openValidarPage(),
                              icon: const Icon(Icons.qr_code_scanner, size: 18),
                              label: const Text('Validar PIN / Posto'),
                            ),
                            if (canEdit) ...[
                              const SizedBox(width: 8),
                              OutlinedButton.icon(
                                onPressed: () => _openGerarRequisicaoDialog(veiculos),
                                icon: const Icon(Icons.qr_code, size: 18),
                                label: const Text('Gerar Requisição'),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton.icon(
                                onPressed: () => _openAbastecimentoForm(),
                                icon: const Icon(Icons.local_gas_station_outlined),
                                label: const Text('Novo Abastecimento'),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // KPI Cards
                    Row(
                      children: [
                        Expanded(
                          child: _KpiCard(
                            title: 'Frota Ativa',
                            value: '$veiculosAtivosCount veículos',
                            icon: Icons.directions_bus_outlined,
                            color: GmiColors.primaryBlue,
                            borderColor: borderColor,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _KpiCard(
                            title: 'Litros Consumidos',
                            value: '${litrosTotais.toStringAsFixed(1)} L',
                            icon: Icons.local_gas_station_outlined,
                            color: Colors.orange,
                            borderColor: borderColor,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _KpiCard(
                            title: 'Custo em Combustível',
                            value: _currencyFormat.format(custoTotal),
                            icon: Icons.payments_outlined,
                            color: GmiColors.success,
                            borderColor: borderColor,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _KpiCard(
                            title: 'Alertas de Consumo',
                            value: '$suspeitosCount alertas',
                            icon: Icons.warning_amber_rounded,
                            color: suspeitosCount > 0 ? GmiColors.danger : GmiColors.success,
                            borderColor: borderColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Tab Switcher
                    Row(
                      children: [
                        ChoiceChip(
                          label: const Text('Frota de Veículos Municipais'),
                          selected: _selectedTab == 0,
                          onSelected: (val) {
                            if (val) setState(() => _selectedTab = 0);
                          },
                        ),
                        const SizedBox(width: 10),
                        ChoiceChip(
                          label: const Text('Histórico de Abastecimentos & Requisições'),
                          selected: _selectedTab == 1,
                          onSelected: (val) {
                            if (val) setState(() => _selectedTab = 1);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Search & Filters Bar
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SizedBox(
                          width: 380,
                          child: TextField(
                            controller: _searchController,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              hintText: _selectedTab == 0
                                  ? 'Buscar por placa, modelo, secretaria...'
                                  : 'Buscar por placa, motorista, posto...',
                              prefixIcon: const Icon(Icons.search),
                              suffixIcon: _searchController.text.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.clear),
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() {});
                                      },
                                    )
                                  : null,
                            ),
                          ),
                        ),
                        if (_selectedTab == 0)
                          DropdownButton<String>(
                            value: _categoriaFilter,
                            items: ['Todos', ...VeiculoCategoria.all].map((c) {
                              return DropdownMenuItem(value: c, child: Text(c));
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) setState(() => _categoriaFilter = val);
                            },
                          ),
                        if (_selectedTab == 1) ...[
                          if (_selectedDateRange == null)
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                visualDensity: VisualDensity.compact,
                              ),
                              onPressed: _pickDateRange,
                              icon: const Icon(Icons.calendar_today, size: 16),
                              label: const Text('Período'),
                            )
                          else
                            Chip(
                              visualDensity: VisualDensity.compact,
                              avatar: const Icon(Icons.calendar_today, size: 14, color: GmiColors.primaryBlue),
                              label: Text(
                                '${_dateFormat.format(_selectedDateRange!.start)} - ${_dateFormat.format(_selectedDateRange!.end)}',
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                              ),
                              onDeleted: () => setState(() => _selectedDateRange = null),
                            ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Lista de Conteúdo por Aba
                    Expanded(
                      child: _selectedTab == 0
                          ? _buildVeiculosList(filteredVeiculos, canEdit, borderColor, theme)
                          : _buildAbastecimentosList(filteredAbastecimentos, canEdit, borderColor, theme),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildVeiculosList(List<Veiculo> items, bool canEdit, Color borderColor, ThemeData theme) {
    if (items.isEmpty) {
      return const Center(child: Text('Nenhum veículo cadastrado na frota.'));
    }

    return ListView.separated(
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final v = items[index];
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: GmiColors.primaryBlue.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.directions_car_outlined, color: GmiColors.primaryBlue),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '${v.modelo} (${v.anoModelo})',
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(width: 8),
                        Chip(
                          visualDensity: VisualDensity.compact,
                          label: Text(v.placa, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text('Categoria: ${v.categoria} • Combustível: ${v.combustivelTipo} • ${v.secretariaLotacao}'),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${v.quilometragemAtual.toStringAsFixed(1)} KM',
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: GmiColors.primaryBlue),
                  ),
                  const Text('Odômetro Atual', style: TextStyle(fontSize: 12)),
                ],
              ),
              if (canEdit) ...[
                const SizedBox(width: 8),
                PopupMenuButton<String>(
                  onSelected: (val) {
                    if (val == 'edit') _openVeiculoForm(existing: v);
                    if (val == 'delete') {
                      widget.repository.deleteVeiculo(veiculo: v, user: widget.currentUser);
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'edit', child: Text('Editar')),
                    const PopupMenuItem(value: 'delete', child: Text('Excluir', style: TextStyle(color: GmiColors.danger))),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildAbastecimentosList(List<Abastecimento> items, bool canEdit, Color borderColor, ThemeData theme) {
    if (items.isEmpty) {
      return const Center(child: Text('Nenhum registro de abastecimento encontrado.'));
    }

    return ListView.separated(
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final a = items[index];
        final statusColor = a.isSuspeitoConsumo ? GmiColors.danger : GmiColors.success;

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: a.isSuspeitoConsumo ? GmiColors.danger : borderColor),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.local_gas_station_outlined, color: statusColor),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '${a.veiculoPlaca} — ${a.veiculoModelo}',
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(width: 8),
                        if (a.isSuspeitoConsumo)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: GmiColors.danger.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text('⚠️ Alto Consumo', style: TextStyle(color: GmiColors.danger, fontSize: 11, fontWeight: FontWeight.w700)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text('Motorista: ${a.motoristaNome} (${a.motoristaCpf}) • Posto: ${a.postoNome}'),
                    const SizedBox(height: 2),
                    Text('Média: ${a.mediaKmLiter.toStringAsFixed(2)} KM/L (${a.kmRodados.toStringAsFixed(1)} KM rodados de ${a.kmAnterior.toStringAsFixed(1)} até ${a.kmAtual.toStringAsFixed(1)} KM)', style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(_currencyFormat.format(a.valorTotal), style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: GmiColors.primaryBlue)),
                  Text('${a.litros.toStringAsFixed(1)} L (${_currencyFormat.format(a.valorLitro)}/L)', style: theme.textTheme.bodySmall),
                ],
              ),
              if (a.anexoUrl.isNotEmpty) ...[
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.picture_as_pdf_outlined, color: GmiColors.primaryBlue),
                  onPressed: () => DocumentLauncher.openUrl(a.anexoUrl),
                  tooltip: 'Abrir Comprovante Upload',
                ),
              ],
              const SizedBox(width: 4),
              IconButton(
                icon: const Icon(Icons.print_outlined, color: GmiColors.primaryBlue),
                onPressed: () => GmiDocumentPdfGenerator.generateAndPrintAbastecimentoPdf(abastecimento: a),
                tooltip: 'Imprimir Ordem de Abastecimento Oficial (PDF)',
              ),
              if (canEdit) ...[
                const SizedBox(width: 4),
                PopupMenuButton<String>(
                  onSelected: (val) {
                    if (val == 'edit') _openAbastecimentoForm(existing: a);
                    if (val == 'delete') {
                      widget.repository.deleteAbastecimento(abastecimento: a, user: widget.currentUser);
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'edit', child: Text('Editar')),
                    const PopupMenuItem(value: 'delete', child: Text('Excluir', style: TextStyle(color: GmiColors.danger))),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.borderColor,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: theme.textTheme.bodySmall, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(value, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800), overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
