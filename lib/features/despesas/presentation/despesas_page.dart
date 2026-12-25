import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/theme/gmi_theme.dart';
import '../../../core/utils/csv_exporter.dart';
import '../../../core/utils/document_launcher.dart';
import '../../../core/utils/gmi_document_pdf_generator.dart';
import '../../../core/widgets/gmi_compact_date_range_picker.dart';
import '../../licitacoes/data/licitacoes_repository.dart';
import '../data/despesas_repository.dart';
import '../domain/despesa.dart';
import 'despesa_form_page.dart';

class DespesasPage extends StatefulWidget {
  const DespesasPage({
    super.key,
    required this.repository,
    required this.licitacoesRepository,
    required this.currentUser,
  });

  final DespesasRepository repository;
  final LicitacoesRepository licitacoesRepository;
  final UserProfile currentUser;

  @override
  State<DespesasPage> createState() => _DespesasPageState();
}

class _DespesasPageState extends State<DespesasPage> {
  final _searchController = TextEditingController();
  final _currencyFormat = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: 'R\$',
  );
  final _dateFormat = DateFormat('dd/MM/yyyy');

  String _statusFilter = 'Todos';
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

  Future<void> _exportarCsv(List<Despesa> items) async {
    final headers = [
      'Empenho',
      'Ano',
      'Entidade',
      'Elemento de Despesa',
      'Tipo de Empenho',
      'Status',
      'Credor/Fornecedor',
      'CNPJ/CPF Credor',
      'Centro de Custo',
      'Valor Empenhado (R\$)',
      'Valor Liquidado (R\$)',
      'Valor Pago (R\$)',
      'Saldo a Pagar (R\$)',
    ];

    final rows = items.map((item) {
      return [
        item.numeroEmpenho,
        item.ano,
        item.entidadeNome,
        item.elementoDespesa,
        item.categoria,
        item.status,
        item.fornecedorNome,
        item.fornecedorCnpjCpf,
        item.centroDeCusto,
        item.valorEmpenhado.toStringAsFixed(2),
        item.valorLiquidado.toStringAsFixed(2),
        item.valorPago.toStringAsFixed(2),
        item.saldoAPagar.toStringAsFixed(2),
      ];
    }).toList();

    final success = await CsvExporter.exportCsv(
      fileName: 'relatorio_despesas_${DateTime.now().millisecondsSinceEpoch}.csv',
      headers: headers,
      rows: rows,
    );

    if (mounted && success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Relatório CSV de despesas gerado com sucesso!')),
      );
    }
  }

  Future<void> _openForm({Despesa? existing}) async {
    await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => DespesaFormPage(
          repository: widget.repository,
          licitacoesRepository: widget.licitacoesRepository,
          currentUser: widget.currentUser,
          existing: existing,
        ),
      ),
    );
  }

  Future<void> _confirmDelete(Despesa item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir despesa / empenho'),
        content: Text(
          'Deseja remover o empenho ${item.numeroEmpenho}? Esta ação será registrada na auditoria.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: GmiColors.danger),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await widget.repository.deleteDespesa(
        despesa: item,
        user: widget.currentUser,
      );
    }
  }

  void _showDetails(Despesa item) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Empenho ${item.numeroEmpenho} (${item.ano})'),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _DetailLine('Entidade', item.entidadeNome),
                if (item.licitacaoNumeroProcesso.isNotEmpty)
                  _DetailLine('Licitação Vinculada', 'Processo ${item.licitacaoNumeroProcesso}'),
                _DetailLine('Elemento de Despesa', item.elementoDespesa),
                _DetailLine('Tipo de Empenho', item.categoria),
                _DetailLine('Status', item.status),
                _DetailLine('Credor / Fornecedor', item.fornecedorNome),
                _DetailLine('CNPJ/CPF', item.fornecedorCnpjCpf),
                if (item.centroDeCusto.isNotEmpty)
                  _DetailLine('Centro de Custo', item.centroDeCusto),
                _DetailLine('Valor Empenhado', _currencyFormat.format(item.valorEmpenhado)),
                _DetailLine('Valor Liquidado', _currencyFormat.format(item.valorLiquidado)),
                _DetailLine('Valor Pago', _currencyFormat.format(item.valorPago)),
                _DetailLine('Saldo a Pagar', _currencyFormat.format(item.saldoAPagar)),
                if (item.dataEmissao != null)
                  _DetailLine('Data de Emissão', _dateFormat.format(item.dataEmissao!)),
                if (item.dataVencimento != null)
                  _DetailLine('Data de Vencimento', _dateFormat.format(item.dataVencimento!)),
                if (item.descricaoHist.isNotEmpty)
                  _DetailLine('Histórico', item.descricaoHist),
                if (item.anexoUrl.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    onPressed: () => DocumentLauncher.openUrl(item.anexoUrl),
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    label: Text(
                      item.anexoNome.isNotEmpty
                          ? 'Abrir Comprovante: ${item.anexoNome}'
                          : 'Visualizar / Baixar Nota Fiscal (PDF)',
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          ElevatedButton.icon(
            onPressed: () => GmiDocumentPdfGenerator.generateAndPrintEmpenhoPdf(despesa: item),
            icon: const Icon(Icons.print_outlined),
            label: const Text('Imprimir Empenho Oficial (PDF)'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Fechar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = isDark ? GmiColors.darkBorder : GmiColors.lightBorder;
    final canEdit = widget.currentUser.canEditLicitacoes;

    return StreamBuilder<List<Despesa>>(
      stream: widget.repository.watchDespesas(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final despesas = snapshot.data ?? [];
        final query = _searchController.text.trim().toLowerCase();

        final filtered = despesas.where((item) {
          final matchesSearch = query.isEmpty ||
              item.numeroEmpenho.toLowerCase().contains(query) ||
              item.fornecedorNome.toLowerCase().contains(query) ||
              item.fornecedorCnpjCpf.contains(query) ||
              item.elementoDespesa.toLowerCase().contains(query) ||
              item.centroDeCusto.toLowerCase().contains(query) ||
              item.descricaoHist.toLowerCase().contains(query);

          final matchesStatus = _statusFilter == 'Todos' || item.status == _statusFilter;

          final dateToCompare = item.dataEmissao ?? item.createdAt;
          final matchesDate = _selectedDateRange == null ||
              (dateToCompare != null &&
                  dateToCompare.isAfter(_selectedDateRange!.start.subtract(const Duration(days: 1))) &&
                  dateToCompare.isBefore(_selectedDateRange!.end.add(const Duration(days: 1))));

          return matchesSearch && matchesStatus && matchesDate;
        }).toList();

        // Calculando totais KPI
        final totalEmpenhado = filtered.fold<double>(0, (sum, i) => sum + i.valorEmpenhado);
        final totalLiquidado = filtered.fold<double>(0, (sum, i) => sum + i.valorLiquidado);
        final totalPago = filtered.fold<double>(0, (sum, i) => sum + i.valorPago);
        final saldoAPagar = totalEmpenhado - totalPago;

        return Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top Header
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Biblioteca de Despesas & Empenhos',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Catálogo de empenhos, liquidações, pagamentos e centros de custo do município.',
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => _exportarCsv(filtered),
                          icon: const Icon(Icons.table_chart_outlined, size: 18),
                          label: const Text('Exportar CSV'),
                        ),
                        if (canEdit) ...[
                          const SizedBox(width: 10),
                          ElevatedButton.icon(
                            onPressed: () => _openForm(),
                            icon: const Icon(Icons.add),
                            label: const Text('Nova Despesa'),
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
                        title: 'Total Empenhado',
                        value: _currencyFormat.format(totalEmpenhado),
                        icon: Icons.account_balance_wallet_outlined,
                        color: GmiColors.primaryBlue,
                        borderColor: borderColor,
                        isDark: isDark,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _KpiCard(
                        title: 'Total Liquidado',
                        value: _currencyFormat.format(totalLiquidado),
                        icon: Icons.assignment_turned_in_outlined,
                        color: Colors.orange,
                        borderColor: borderColor,
                        isDark: isDark,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _KpiCard(
                        title: 'Total Pago',
                        value: _currencyFormat.format(totalPago),
                        icon: Icons.task_alt_outlined,
                        color: GmiColors.success,
                        borderColor: borderColor,
                        isDark: isDark,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _KpiCard(
                        title: 'Saldo a Pagar',
                        value: _currencyFormat.format(saldoAPagar),
                        icon: Icons.pending_actions_outlined,
                        color: saldoAPagar > 0 ? Colors.purple : GmiColors.success,
                        borderColor: borderColor,
                        isDark: isDark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Search Bar & Filter Chips
                Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              hintText: 'Buscar por número de empenho, credor, CNPJ/CPF, elemento...',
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
                        const SizedBox(width: 12),
                        Wrap(
                          spacing: 6,
                          children: ['Todos', ...DespesaStatus.all].map((status) {
                            final isSelected = _statusFilter == status;
                            return ChoiceChip(
                              label: Text(status),
                              selected: isSelected,
                              onSelected: (val) {
                                if (val) setState(() => _statusFilter = status);
                              },
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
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
                        ActionChip(
                          visualDensity: VisualDensity.compact,
                          label: const Text('Este Mês', style: TextStyle(fontSize: 12)),
                          onPressed: () {
                            final now = DateTime.now();
                            setState(() {
                              _selectedDateRange = DateTimeRange(
                                start: DateTime(now.year, now.month, 1),
                                end: DateTime(now.year, now.month + 1, 0),
                              );
                            });
                          },
                        ),
                        ActionChip(
                          visualDensity: VisualDensity.compact,
                          label: const Text('Mês Anterior', style: TextStyle(fontSize: 12)),
                          onPressed: () {
                            final now = DateTime.now();
                            setState(() {
                              _selectedDateRange = DateTimeRange(
                                start: DateTime(now.year, now.month - 1, 1),
                                end: DateTime(now.year, now.month, 0),
                              );
                            });
                          },
                        ),
                        ActionChip(
                          visualDensity: VisualDensity.compact,
                          label: const Text('2026', style: TextStyle(fontSize: 12)),
                          onPressed: () {
                            setState(() {
                              _selectedDateRange = DateTimeRange(
                                start: DateTime(2026, 1, 1),
                                end: DateTime(2026, 12, 31),
                              );
                            });
                          },
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Lista de Despesas
                Expanded(
                  child: filtered.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.folder_open_outlined,
                                size: 56,
                                color: Colors.grey,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                despesas.isEmpty
                                    ? 'Nenhuma despesa ou empenho registrado ainda.'
                                    : 'Nenhuma despesa encontrada para os filtros selecionados.',
                                style: theme.textTheme.titleMedium,
                              ),
                              if (despesas.isEmpty && canEdit) ...[
                                const SizedBox(height: 16),
                                ElevatedButton.icon(
                                  onPressed: () => _openForm(),
                                  icon: const Icon(Icons.add),
                                  label: const Text('Cadastrar Primeiro Empenho'),
                                ),
                              ],
                            ],
                          ),
                        )
                      : ListView.separated(
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final item = filtered[index];
                            return _DespesaCard(
                              item: item,
                              canEdit: canEdit,
                              currencyFormat: _currencyFormat,
                              dateFormat: _dateFormat,
                              borderColor: borderColor,
                              isDark: isDark,
                              onTap: () => _showDetails(item),
                              onEdit: () => _openForm(existing: item),
                              onDelete: () => _confirmDelete(item),
                            );
                          },
                        ),
                ),
              ],
            ),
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
    required this.isDark,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final Color borderColor;
  final bool isDark;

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
                Text(
                  title,
                  style: theme.textTheme.bodySmall,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DespesaCard extends StatelessWidget {
  const _DespesaCard({
    required this.item,
    required this.canEdit,
    required this.currencyFormat,
    required this.dateFormat,
    required this.borderColor,
    required this.isDark,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final Despesa item;
  final bool canEdit;
  final NumberFormat currencyFormat;
  final DateFormat dateFormat;
  final Color borderColor;
  final bool isDark;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Pago':
        return GmiColors.success;
      case 'Liquidado':
        return Colors.orange;
      case 'Empenhado':
        return GmiColors.primaryBlue;
      case 'Anulado':
        return GmiColors.danger;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusColor = _getStatusColor(item.status);

    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.receipt_long_outlined,
                  color: statusColor,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Empenho Nº ${item.numeroEmpenho} (${item.ano})',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            item.status,
                            style: TextStyle(
                              color: statusColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (item.licitacaoNumeroProcesso.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          Chip(
                            visualDensity: VisualDensity.compact,
                            label: Text(
                              'Licitação: ${item.licitacaoNumeroProcesso}',
                              style: const TextStyle(fontSize: 11),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Credor: ${item.fornecedorNome} (${item.fornecedorCnpjCpf}) • ${item.entidadeNome}',
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Elemento: ${item.elementoDespesa}${item.centroDeCusto.isNotEmpty ? " • ${item.centroDeCusto}" : ""}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    currencyFormat.format(item.valorEmpenhado),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: GmiColors.primaryBlue,
                    ),
                  ),
                  Text(
                    'Pago: ${currencyFormat.format(item.valorPago)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: item.isPagoTotalmente ? GmiColors.success : Colors.grey,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              if (canEdit) ...[
                const SizedBox(width: 8),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') onEdit();
                    if (value == 'delete') onDelete();
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit_outlined, size: 20),
                          SizedBox(width: 8),
                          Text('Editar'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline, size: 20, color: GmiColors.danger),
                          const SizedBox(width: 8),
                          Text('Excluir', style: TextStyle(color: GmiColors.danger)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: RichText(
        text: TextSpan(
          style: Theme.of(context).textTheme.bodyMedium,
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }
}
