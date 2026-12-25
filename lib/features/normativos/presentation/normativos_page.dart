import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/theme/gmi_theme.dart';
import '../../../core/utils/csv_exporter.dart';
import '../../../core/utils/document_launcher.dart';
import '../../../core/widgets/gmi_compact_date_range_picker.dart';
import '../../licitacoes/data/licitacoes_repository.dart';
import '../data/normativos_repository.dart';
import '../domain/normativo.dart';
import 'normativo_form_page.dart';

class NormativosPage extends StatefulWidget {
  const NormativosPage({
    super.key,
    required this.repository,
    required this.licitacoesRepository,
    required this.currentUser,
  });

  final NormativosRepository repository;
  final LicitacoesRepository licitacoesRepository;
  final UserProfile currentUser;

  @override
  State<NormativosPage> createState() => _NormativosPageState();
}

class _NormativosPageState extends State<NormativosPage> {
  final _searchController = TextEditingController();
  final _dateFormat = DateFormat('dd/MM/yyyy');

  String _tipoFilter = 'Todos';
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

  Future<void> _exportarCsv(List<Normativo> items) async {
    final headers = [
      'Tipo de Ato',
      'Número',
      'Ano',
      'Situação / Vigência',
      'Órgão Emissor',
      'Autoria / Origem',
      'Data de Publicação',
      'Entrada em Vigor',
      'Ementa',
    ];

    final rows = items.map((item) {
      return [
        item.tipo,
        item.numero,
        item.ano,
        item.status,
        item.entidadeNome,
        item.autor,
        item.dataPublicacao != null ? _dateFormat.format(item.dataPublicacao!) : '',
        item.dataVigor != null ? _dateFormat.format(item.dataVigor!) : '',
        item.ementa,
      ];
    }).toList();

    final success = await CsvExporter.exportCsv(
      fileName: 'relatorio_leis_decretos_${DateTime.now().millisecondsSinceEpoch}.csv',
      headers: headers,
      rows: rows,
    );

    if (mounted && success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Relatório CSV de normas e leis gerado com sucesso!')),
      );
    }
  }

  Future<void> _openForm({Normativo? existing}) async {
    await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => NormativoFormPage(
          repository: widget.repository,
          licitacoesRepository: widget.licitacoesRepository,
          currentUser: widget.currentUser,
          existing: existing,
        ),
      ),
    );
  }

  Future<void> _confirmDelete(Normativo item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir ato normativo'),
        content: Text(
          'Deseja remover ${item.tipo} ${item.numero}? Esta ação será registrada na auditoria.',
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
      await widget.repository.deleteNormativo(
        normativo: item,
        user: widget.currentUser,
      );
    }
  }

  void _showDetails(Normativo item) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${item.tipo} ${item.numero} (${item.ano})'),
        content: SizedBox(
          width: 540,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _DetailLine('Órgão Emissor', item.entidadeNome),
                _DetailLine('Tipo de Ato', item.tipo),
                _DetailLine('Status / Vigência', item.status),
                if (item.autor.isNotEmpty) _DetailLine('Autoria / Origem', item.autor),
                if (item.dataPublicacao != null)
                  _DetailLine('Data de Publicação', _dateFormat.format(item.dataPublicacao!)),
                if (item.dataVigor != null)
                  _DetailLine('Entrada em Vigor', _dateFormat.format(item.dataVigor!)),
                const SizedBox(height: 8),
                const Text('Ementa / Conteúdo:', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.withValues(alpha: 0.3)),
                  ),
                  child: Text(item.ementa),
                ),
                if (item.observacoes.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _DetailLine('Observações', item.observacoes),
                ],
                if (item.anexoUrl.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () => DocumentLauncher.openUrl(item.anexoUrl),
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    label: Text(
                      item.anexoNome.isNotEmpty
                          ? 'Abrir Diário Oficial: ${item.anexoNome}'
                          : 'Visualizar / Baixar Diário Oficial (PDF)',
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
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

    return StreamBuilder<List<Normativo>>(
      stream: widget.repository.watchNormativos(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final normativos = snapshot.data ?? [];
        final query = _searchController.text.trim().toLowerCase();

        final filtered = normativos.where((item) {
          final matchesSearch = query.isEmpty ||
              item.numero.toLowerCase().contains(query) ||
              item.ementa.toLowerCase().contains(query) ||
              item.autor.toLowerCase().contains(query) ||
              item.observacoes.toLowerCase().contains(query) ||
              item.entidadeNome.toLowerCase().contains(query);

          final matchesTipo = _tipoFilter == 'Todos' || item.tipo == _tipoFilter;
          final matchesStatus = _statusFilter == 'Todos' || item.status == _statusFilter;

          final dateToCompare = item.dataPublicacao ?? item.createdAt;
          final matchesDate = _selectedDateRange == null ||
              (dateToCompare != null &&
                  dateToCompare.isAfter(_selectedDateRange!.start.subtract(const Duration(days: 1))) &&
                  dateToCompare.isBefore(_selectedDateRange!.end.add(const Duration(days: 1))));

          return matchesSearch && matchesTipo && matchesStatus && matchesDate;
        }).toList();

        // Calculando KPIs
        final emVigorCount = normativos.where((n) => n.isEmVigor).length;
        final leisCount = normativos.where((n) => n.tipo.contains('Lei')).length;
        final decretosCount = normativos.where((n) => n.tipo.contains('Decreto')).length;
        final conveniosCount = normativos.where((n) => n.tipo.contains('Convênio') || n.tipo.contains('Portaria')).length;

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
                            'Leis, Decretos e Convênios',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Repositório normativo municipal, leis públicas, decretos e controle de vigência.',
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
                            label: const Text('Novo Ato Normativo'),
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
                        title: 'Atos em Vigor',
                        value: emVigorCount.toString(),
                        icon: Icons.verified_outlined,
                        color: GmiColors.success,
                        borderColor: borderColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _KpiCard(
                        title: 'Leis Municipais',
                        value: leisCount.toString(),
                        icon: Icons.balance_outlined,
                        color: GmiColors.primaryBlue,
                        borderColor: borderColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _KpiCard(
                        title: 'Decretos',
                        value: decretosCount.toString(),
                        icon: Icons.gavel_outlined,
                        color: Colors.purple,
                        borderColor: borderColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _KpiCard(
                        title: 'Portarias & Convênios',
                        value: conveniosCount.toString(),
                        icon: Icons.article_outlined,
                        color: Colors.orange,
                        borderColor: borderColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Search Bar & Filter Chips
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _searchController,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Buscar por número, ementa, autor ou texto legal...',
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
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          const Text('Tipo: ', style: TextStyle(fontWeight: FontWeight.w700)),
                          ...['Todos', ...NormativoTipo.all].map((tipo) {
                            final isSelected = _tipoFilter == tipo;
                            return Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                label: Text(tipo),
                                selected: isSelected,
                                onSelected: (val) {
                                  if (val) setState(() => _tipoFilter = tipo);
                                },
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          const Text('Status: ', style: TextStyle(fontWeight: FontWeight.w700)),
                          ...['Todos', ...NormativoStatus.all].map((status) {
                            final isSelected = _statusFilter == status;
                            return Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                label: Text(status),
                                selected: isSelected,
                                onSelected: (val) {
                                  if (val) setState(() => _statusFilter = status);
                                },
                              ),
                            );
                          }),
                          const SizedBox(width: 12),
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
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Lista de Normativos
                Expanded(
                  child: filtered.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.balance_outlined,
                                size: 56,
                                color: Colors.grey,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                normativos.isEmpty
                                    ? 'Nenhum ato normativo publicado ainda.'
                                    : 'Nenhum ato normativo encontrado com estes filtros.',
                                style: theme.textTheme.titleMedium,
                              ),
                              if (normativos.isEmpty && canEdit) ...[
                                const SizedBox(height: 16),
                                ElevatedButton.icon(
                                  onPressed: () => _openForm(),
                                  icon: const Icon(Icons.add),
                                  label: const Text('Publicar Primeira Lei / Decreto'),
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
                            return _NormativoCard(
                              item: item,
                              canEdit: canEdit,
                              dateFormat: _dateFormat,
                              borderColor: borderColor,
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
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NormativoCard extends StatelessWidget {
  const _NormativoCard({
    required this.item,
    required this.canEdit,
    required this.dateFormat,
    required this.borderColor,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final Normativo item;
  final bool canEdit;
  final DateFormat dateFormat;
  final Color borderColor;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Em Vigor':
        return GmiColors.success;
      case 'Revogado':
        return GmiColors.danger;
      case 'Alterado':
        return Colors.orange;
      case 'Suspenso':
        return Colors.purple;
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: GmiColors.primaryBlue.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.balance_outlined,
                  color: GmiColors.primaryBlue,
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
                          '${item.tipo} ${item.numero} (${item.ano})',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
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
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.ementa,
                      style: theme.textTheme.bodyMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Text(
                          'Emissor: ${item.entidadeNome}',
                          style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        if (item.dataPublicacao != null) ...[
                          const SizedBox(width: 12),
                          Text(
                            'Publicado em: ${dateFormat.format(item.dataPublicacao!)}',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              if (canEdit)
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
      padding: const EdgeInsets.only(bottom: 6),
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
