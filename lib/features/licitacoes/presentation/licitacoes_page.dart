import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/theme/gmi_theme.dart';
import '../../../core/utils/csv_exporter.dart';
import '../../../core/utils/document_launcher.dart';
import '../../../core/utils/gmi_document_pdf_generator.dart';
import '../../../core/widgets/gmi_compact_date_range_picker.dart';
import '../data/licitacoes_repository.dart';
import '../domain/licitacao.dart';
import 'licitacao_form_page.dart';

class LicitacoesPage extends StatefulWidget {
  const LicitacoesPage({
    super.key,
    required this.repository,
    required this.currentUser,
  });

  final LicitacoesRepository repository;
  final UserProfile currentUser;

  @override
  State<LicitacoesPage> createState() => _LicitacoesPageState();
}

class _LicitacoesPageState extends State<LicitacoesPage> {
  final _searchController = TextEditingController();
  final _currencyFormat = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: 'R\$',
  );
  final _dateFormat = DateFormat('dd/MM/yyyy');

  int _selectedTab = 0; // 0 = Processos, 1 = Notificações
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

  Future<void> _openForm({Licitacao? existing}) async {
    await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => LicitacaoFormPage(
          repository: widget.repository,
          currentUser: widget.currentUser,
          existing: existing,
        ),
      ),
    );
  }

  Future<void> _exportarCsv(List<Licitacao> items) async {
    final headers = [
      'Nº Processo',
      'Ano',
      'Entidade',
      'Modalidade',
      'Status',
      'Fornecedor',
      'CNPJ Fornecedor',
      'Nº Contrato',
      'Valor Estimado (R\$)',
      'Valor Homologado (R\$)',
      'Objeto',
    ];

    final rows = items.map((item) {
      return [
        item.numeroProcesso,
        item.ano,
        item.entidadeNome,
        item.modalidade,
        item.status,
        item.fornecedorNome,
        item.fornecedorCnpj,
        item.numeroContrato,
        item.valorEstimado.toStringAsFixed(2),
        item.valorHomologado.toStringAsFixed(2),
        item.objeto,
      ];
    }).toList();

    final success = await CsvExporter.exportCsv(
      fileName: 'relatorio_licitacoes_${DateTime.now().millisecondsSinceEpoch}.csv',
      headers: headers,
      rows: rows,
    );

    if (mounted && success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Relatório CSV de licitações gerado com sucesso!')),
      );
    }
  }

  Future<void> _confirmDelete(Licitacao item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir licitação'),
        content: Text(
          'Deseja remover o processo ${item.numeroProcesso}? Essa ação será registrada na auditoria.',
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
      await widget.repository.deleteLicitacao(
        licitacao: item,
        user: widget.currentUser,
      );
    }
  }

  void _showDetails(Licitacao item) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${item.numeroProcesso} (${item.ano})'),
        content: SizedBox(
          width: 500,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _DetailLine('Entidade', item.entidadeNome),
                _DetailLine('Modalidade', item.modalidade),
                _DetailLine('Status', item.status),
                _DetailLine('Fornecedor', item.fornecedorNome),
                _DetailLine('CNPJ', item.fornecedorCnpj),
                _DetailLine('Contrato', item.numeroContrato),
                _DetailLine(
                  'Vencimento',
                  item.vencimentoVigencia != null
                      ? _dateFormat.format(item.vencimentoVigencia!)
                      : 'Não informado',
                ),
                _DetailLine(
                  'Valor Estimado',
                  _currencyFormat.format(item.valorEstimado),
                ),
                _DetailLine(
                  'Valor Homologado',
                  _currencyFormat.format(item.valorHomologado),
                ),
                _DetailLine('Objeto', item.objeto),
                if (item.observacoes.isNotEmpty)
                  _DetailLine('Observações', item.observacoes),
                if (item.anexoUrl.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    onPressed: () => DocumentLauncher.openUrl(item.anexoUrl),
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    label: Text(
                      item.anexoNome.isNotEmpty
                          ? 'Abrir PDF: ${item.anexoNome}'
                          : 'Visualizar / Baixar Documento PDF',
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                _DetailLine('Criado por', item.createdByName),
                _DetailLine('Última edição', item.updatedByName),
              ],
            ),
          ),
        ),
        actions: [
          ElevatedButton.icon(
            onPressed: () => GmiDocumentPdfGenerator.generateAndPrintLicitacaoPdf(licitacao: item),
            icon: const Icon(Icons.print_outlined),
            label: const Text('Imprimir Extrato Oficial (PDF)'),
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
    final secondaryText =
        isDark ? GmiColors.darkTextSecondary : GmiColors.lightTextSecondary;

    return StreamBuilder<List<Licitacao>>(
      stream: widget.repository.watchLicitacoes(),
      builder: (context, snapshot) {
        final allItems = snapshot.data ?? [];
        final notifications =
            allItems.where((item) => item.precisaAtencao).toList();

        final query = _searchController.text.trim().toLowerCase();
        final baseList = _selectedTab == 1 ? notifications : allItems;
        final filtered = baseList.where((item) {
          if (_statusFilter != 'Todos' && item.status != _statusFilter) {
            return false;
          }
          final dateToCompare = item.dataAbertura ?? item.createdAt;
          if (_selectedDateRange != null && dateToCompare != null) {
            final inRange = dateToCompare.isAfter(_selectedDateRange!.start.subtract(const Duration(days: 1))) &&
                dateToCompare.isBefore(_selectedDateRange!.end.add(const Duration(days: 1)));
            if (!inRange) return false;
          }
          if (query.isEmpty) return true;
          return item.numeroProcesso.toLowerCase().contains(query) ||
              item.objeto.toLowerCase().contains(query) ||
              item.fornecedorNome.toLowerCase().contains(query) ||
              item.numeroContrato.toLowerCase().contains(query);
        }).toList();

        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 12,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Licitações',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Biblioteca para consulta de processos licitatórios, contratos e acervo.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: secondaryText,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => _exportarCsv(filtered),
                        icon: const Icon(Icons.table_chart_outlined, size: 18),
                        label: const Text('Exportar CSV'),
                      ),
                      if (widget.currentUser.canEditLicitacoes) ...[
                        const SizedBox(width: 10),
                        ElevatedButton.icon(
                          onPressed: () => _openForm(),
                          icon: const Icon(Icons.add),
                          label: const Text('Nova Licitação / Dispensa'),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  _TabPill(
                    icon: Icons.description_outlined,
                    label: 'Processos Licitatórios',
                    selected: _selectedTab == 0,
                    onTap: () => setState(() => _selectedTab = 0),
                  ),
                  const SizedBox(width: 10),
                  _TabPill(
                    icon: Icons.notifications_none_outlined,
                    label: 'Notificações',
                    badgeCount: notifications.length,
                    selected: _selectedTab == 1,
                    onTap: () => setState(() => _selectedTab = 1),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 420,
                    child: TextField(
                      controller: _searchController,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        hintText:
                            'Buscar por nº do processo, objeto, fornecedor ou contrato...',
                        prefixIcon: Icon(Icons.search),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 210,
                    child: DropdownButtonFormField<String>(
                      initialValue: _statusFilter,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.filter_alt_outlined),
                      ),
                      items: ['Todos', ...LicitacaoStatus.all]
                          .map(
                            (status) => DropdownMenuItem(
                              value: status,
                              child: Text(status),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _statusFilter = value);
                        }
                      },
                    ),
                  ),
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
              ),
              const SizedBox(height: 16),
              Expanded(
                child: snapshot.connectionState == ConnectionState.waiting
                    ? const Center(child: CircularProgressIndicator())
                    : snapshot.hasError
                        ? Center(
                            child: Text(
                              'Erro ao carregar licitações: ${snapshot.error}',
                            ),
                          )
                        : filtered.isEmpty
                            ? _EmptyState(
                                isNotifications: _selectedTab == 1,
                                canCreate: widget.currentUser.canEditLicitacoes,
                                onCreate: () => _openForm(),
                              )
                            : LayoutBuilder(
                                builder: (context, constraints) {
                                  if (constraints.maxWidth >= 900) {
                                    return _DesktopTable(
                                      items: filtered,
                                      theme: theme,
                                      borderColor: borderColor,
                                      currencyFormat: _currencyFormat,
                                      dateFormat: _dateFormat,
                                      canEdit:
                                          widget.currentUser.canEditLicitacoes,
                                      canDelete: widget.currentUser.isAdmin ||
                                          widget.currentUser.role ==
                                              UserRole.gestor,
                                      onView: _showDetails,
                                      onEdit: (item) =>
                                          _openForm(existing: item),
                                      onDelete: _confirmDelete,
                                    );
                                  }
                                  return ListView.separated(
                                    itemCount: filtered.length,
                                    separatorBuilder: (_, _) =>
                                        const SizedBox(height: 12),
                                    itemBuilder: (context, index) {
                                      final item = filtered[index];
                                      return _MobileCard(
                                        item: item,
                                        borderColor: borderColor,
                                        currencyFormat: _currencyFormat,
                                        dateFormat: _dateFormat,
                                        canEdit: widget
                                            .currentUser.canEditLicitacoes,
                                        onView: () => _showDetails(item),
                                        onEdit: () => _openForm(existing: item),
                                      );
                                    },
                                  );
                                },
                              ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badgeCount = 0,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: selected ? GmiColors.primaryBlue : Colors.transparent,
              width: 2.5,
            ),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 18,
              color: selected ? GmiColors.primaryBlue : null,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? GmiColors.primaryBlue : null,
              ),
            ),
            if (badgeCount > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: GmiColors.danger,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$badgeCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DesktopTable extends StatelessWidget {
  const _DesktopTable({
    required this.items,
    required this.theme,
    required this.borderColor,
    required this.currencyFormat,
    required this.dateFormat,
    required this.canEdit,
    required this.canDelete,
    required this.onView,
    required this.onEdit,
    required this.onDelete,
  });

  final List<Licitacao> items;
  final ThemeData theme;
  final Color borderColor;
  final NumberFormat currencyFormat;
  final DateFormat dateFormat;
  final bool canEdit;
  final bool canDelete;
  final ValueChanged<Licitacao> onView;
  final ValueChanged<Licitacao> onEdit;
  final ValueChanged<Licitacao> onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowColor: WidgetStateProperty.all(GmiColors.primaryBlue),
            headingTextStyle: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
            dataRowMinHeight: 72,
            dataRowMaxHeight: 96,
            columns: const [
              DataColumn(label: Text('PROCESSO / ANO')),
              DataColumn(label: Text('MODALIDADE')),
              DataColumn(label: Text('OBJETO')),
              DataColumn(label: Text('FORNECEDOR / VIGÊNCIA')),
              DataColumn(label: Text('VALOR HOMOLOGADO')),
              DataColumn(label: Text('STATUS')),
              DataColumn(label: Text('AUDITORIA')),
              DataColumn(label: Text('AÇÕES')),
            ],
            rows: items.map((item) {
              return DataRow(
                cells: [
                  DataCell(
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.numeroProcesso,
                          style: const TextStyle(
                            color: GmiColors.primaryBlue,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Ano: ${item.ano}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  DataCell(Text(item.modalidade)),
                  DataCell(
                    SizedBox(
                      width: 240,
                      child: Text(
                        item.objeto,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  DataCell(
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.fornecedorNome.isNotEmpty
                              ? item.fornecedorNome
                              : 'Sem fornecedor',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        if (item.vencimentoVigencia != null)
                          Text(
                            'Vencimento: ${dateFormat.format(item.vencimentoVigencia!)}',
                            style: theme.textTheme.bodySmall,
                          ),
                        if (item.diasRestantes != null)
                          _DueBadge(days: item.diasRestantes!),
                      ],
                    ),
                  ),
                  DataCell(Text(currencyFormat.format(item.valorHomologado))),
                  DataCell(_StatusBadge(status: item.status)),
                  DataCell(
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Criado: ${item.createdByName}',
                          style: theme.textTheme.bodySmall,
                        ),
                        if (item.updatedByName.isNotEmpty)
                          Text(
                            'Editado: ${item.updatedByName}',
                            style: theme.textTheme.bodySmall,
                          ),
                      ],
                    ),
                  ),
                  DataCell(
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Visualizar',
                          onPressed: () => onView(item),
                          icon: const Icon(Icons.visibility_outlined, size: 18),
                        ),
                        if (canEdit)
                          IconButton(
                            tooltip: 'Editar',
                            onPressed: () => onEdit(item),
                            icon: const Icon(Icons.edit_outlined, size: 18),
                          ),
                        if (canDelete)
                          IconButton(
                            tooltip: 'Excluir',
                            onPressed: () => onDelete(item),
                            icon: const Icon(
                              Icons.delete_outline,
                              size: 18,
                              color: GmiColors.danger,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}

class _MobileCard extends StatelessWidget {
  const _MobileCard({
    required this.item,
    required this.borderColor,
    required this.currencyFormat,
    required this.dateFormat,
    required this.canEdit,
    required this.onView,
    required this.onEdit,
  });

  final Licitacao item;
  final Color borderColor;
  final NumberFormat currencyFormat;
  final DateFormat dateFormat;
  final bool canEdit;
  final VoidCallback onView;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${item.numeroProcesso} • ${item.modalidade}',
                  style: const TextStyle(
                    color: GmiColors.primaryBlue,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _StatusBadge(status: item.status),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            item.objeto,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                currencyFormat.format(item.valorHomologado),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              if (item.vencimentoVigencia != null)
                Text(
                  'Venc.: ${dateFormat.format(item.vencimentoVigencia!)}',
                  style: theme.textTheme.bodySmall,
                ),
              if (item.diasRestantes != null)
                _DueBadge(days: item.diasRestantes!),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                onPressed: onView,
                icon: const Icon(Icons.visibility_outlined, size: 16),
                label: const Text('Detalhes'),
              ),
              if (canEdit)
                TextButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Editar'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    Color color;
    switch (status) {
      case 'Homologado':
        color = GmiColors.success;
        break;
      case 'Em Andamento':
        color = GmiColors.warning;
        break;
      case 'Concluído':
        color = GmiColors.info;
        break;
      case 'Suspenso':
      case 'Revogado':
      case 'Cancelado':
        color = GmiColors.danger;
        break;
      default:
        color = GmiColors.info;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _DueBadge extends StatelessWidget {
  const _DueBadge({required this.days});

  final int days;

  @override
  Widget build(BuildContext context) {
    final bool overdue = days < 0;
    final bool warning = days >= 0 && days <= 90;
    final color = overdue
        ? GmiColors.danger
        : warning
            ? GmiColors.warning
            : GmiColors.success;

    final label = overdue
        ? 'VENCIDO (${days.abs()} DIAS)'
        : 'NO PRAZO ($days DIAS)';

    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        '● $label',
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.isNotifications,
    required this.canCreate,
    required this.onCreate,
  });

  final bool isNotifications;
  final bool canCreate;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isNotifications
                ? Icons.notifications_off_outlined
                : Icons.folder_open_outlined,
            size: 48,
            color: GmiColors.primaryBlue,
          ),
          const SizedBox(height: 12),
          Text(
            isNotifications
                ? 'Nenhum contrato próximo do vencimento.'
                : 'Nenhuma licitação cadastrada ainda.',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (!isNotifications && canCreate) ...[
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add),
              label: const Text('Cadastrar Primeira Licitação'),
            ),
          ],
        ],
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
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 2),
          Text(value.isEmpty ? '—' : value),
        ],
      ),
    );
  }
}
