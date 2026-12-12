import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/theme/gmi_theme.dart';
import '../../../core/utils/csv_exporter.dart';
import '../../licitacoes/data/licitacoes_repository.dart';
import '../data/servidores_repository.dart';
import '../domain/servidor.dart';
import 'servidor_form_page.dart';

class ServidoresPage extends StatefulWidget {
  const ServidoresPage({
    super.key,
    required this.repository,
    required this.licitacoesRepository,
    required this.currentUser,
  });

  final ServidoresRepository repository;
  final LicitacoesRepository licitacoesRepository;
  final UserProfile currentUser;

  @override
  State<ServidoresPage> createState() => _ServidoresPageState();
}

class _ServidoresPageState extends State<ServidoresPage> {
  final _searchController = TextEditingController();
  final _currencyFormat = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: 'R\$',
  );
  final _dateFormat = DateFormat('dd/MM/yyyy');

  String _vinculoFilter = 'Todos';
  String _statusFilter = 'Todos';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _exportarCsv(List<Servidor> items) async {
    final headers = [
      'Matrícula',
      'Nome Completo',
      'CPF',
      'Cargo / Função',
      'Tipo de Vínculo',
      'Situação Funcional',
      'Lotação / Secretaria',
      'Entidade',
      'Remuneração Base (R\$)',
    ];

    final rows = items.map((item) {
      return [
        item.matricula,
        item.nome,
        item.cpf,
        item.cargo,
        item.vinculo,
        item.status,
        item.secretariaLotacao,
        item.entidadeNome,
        item.remuneracaoBase.toStringAsFixed(2),
      ];
    }).toList();

    final success = await CsvExporter.exportCsv(
      fileName: 'relatorio_servidores_${DateTime.now().millisecondsSinceEpoch}.csv',
      headers: headers,
      rows: rows,
    );

    if (mounted && success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Relatório CSV de servidores gerado com sucesso!')),
      );
    }
  }

  Future<void> _openForm({Servidor? existing}) async {
    await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => ServidorFormPage(
          repository: widget.repository,
          licitacoesRepository: widget.licitacoesRepository,
          currentUser: widget.currentUser,
          existing: existing,
        ),
      ),
    );
  }

  Future<void> _confirmDelete(Servidor item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir servidor'),
        content: Text(
          'Deseja remover o servidor ${item.nome} (Matrícula ${item.matricula})? Esta ação será registrada na auditoria.',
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
      await widget.repository.deleteServidor(
        servidor: item,
        user: widget.currentUser,
      );
    }
  }

  void _showDetails(Servidor item) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${item.nome} (Matrícula ${item.matricula})'),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _DetailLine('Órgão / Entidade', item.entidadeNome),
                _DetailLine('CPF', item.cpf),
                _DetailLine('Cargo / Função', item.cargo),
                _DetailLine('Tipo de Vínculo', item.vinculo),
                _DetailLine('Situação Funcional', item.status),
                if (item.secretariaLotacao.isNotEmpty)
                  _DetailLine('Secretaria / Setor', item.secretariaLotacao),
                _DetailLine('Remuneração Base', _currencyFormat.format(item.remuneracaoBase)),
                if (item.dataAdmissao != null)
                  _DetailLine('Data de Admissão', _dateFormat.format(item.dataAdmissao!)),
                if (item.dataDesligamento != null)
                  _DetailLine('Data de Desligamento', _dateFormat.format(item.dataDesligamento!)),
                if (item.emailContato.isNotEmpty) _DetailLine('E-mail', item.emailContato),
                if (item.telefoneContato.isNotEmpty) _DetailLine('Telefone', item.telefoneContato),
                if (item.observacoes.isNotEmpty) _DetailLine('Observações', item.observacoes),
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

    return StreamBuilder<List<Servidor>>(
      stream: widget.repository.watchServidores(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final servidores = snapshot.data ?? [];
        final query = _searchController.text.trim().toLowerCase();

        final filtered = servidores.where((item) {
          final matchesSearch = query.isEmpty ||
              item.nome.toLowerCase().contains(query) ||
              item.matricula.toLowerCase().contains(query) ||
              item.cpf.contains(query) ||
              item.cargo.toLowerCase().contains(query) ||
              item.secretariaLotacao.toLowerCase().contains(query);

          final matchesVinculo = _vinculoFilter == 'Todos' || item.vinculo == _vinculoFilter;
          final matchesStatus = _statusFilter == 'Todos' || item.status == _statusFilter;

          return matchesSearch && matchesVinculo && matchesStatus;
        }).toList();

        // KPIs
        final ativosCount = servidores.where((s) => s.isAtivo).length;
        final efetivosCount = servidores.where((s) => s.vinculo == 'Efetivo').length;
        final comissionadosCount = servidores.where((s) => s.vinculo == 'Comissionado' || s.vinculo.contains('Contratado')).length;
        final folhaEstimada = filtered.fold<double>(0, (sum, s) => sum + s.remuneracaoBase);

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
                            'Recursos Humanos & Quadro de Servidores',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Gestão de folha, servidores municipais, portarias de lotação e vínculos.',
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
                            icon: const Icon(Icons.person_add_outlined),
                            label: const Text('Novo Servidor'),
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
                        title: 'Servidores Ativos',
                        value: ativosCount.toString(),
                        icon: Icons.groups_outlined,
                        color: GmiColors.success,
                        borderColor: borderColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _KpiCard(
                        title: 'Servidores Efetivos',
                        value: efetivosCount.toString(),
                        icon: Icons.badge_outlined,
                        color: GmiColors.primaryBlue,
                        borderColor: borderColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _KpiCard(
                        title: 'Comissionados/Contratados',
                        value: comissionadosCount.toString(),
                        icon: Icons.work_outline,
                        color: Colors.orange,
                        borderColor: borderColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _KpiCard(
                        title: 'Folha Base Filtrada',
                        value: _currencyFormat.format(folhaEstimada),
                        icon: Icons.payments_outlined,
                        color: Colors.purple,
                        borderColor: borderColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Search & Filter Chips
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _searchController,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Buscar por nome, matrícula, CPF, cargo ou secretaria...',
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
                          const Text('Vínculo: ', style: TextStyle(fontWeight: FontWeight.w700)),
                          ...['Todos', ...ServidorVinculo.all].map((v) {
                            final isSelected = _vinculoFilter == v;
                            return Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                label: Text(v),
                                selected: isSelected,
                                onSelected: (val) {
                                  if (val) setState(() => _vinculoFilter = v);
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
                          const Text('Situação: ', style: TextStyle(fontWeight: FontWeight.w700)),
                          ...['Todos', ...ServidorStatus.all].map((s) {
                            final isSelected = _statusFilter == s;
                            return Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                label: Text(s),
                                selected: isSelected,
                                onSelected: (val) {
                                  if (val) setState(() => _statusFilter = s);
                                },
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Lista de Servidores
                Expanded(
                  child: filtered.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.groups_outlined,
                                size: 56,
                                color: Colors.grey,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                servidores.isEmpty
                                    ? 'Nenhum servidor cadastrado ainda.'
                                    : 'Nenhum servidor encontrado com estes filtros.',
                                style: theme.textTheme.titleMedium,
                              ),
                              if (servidores.isEmpty && canEdit) ...[
                                const SizedBox(height: 16),
                                ElevatedButton.icon(
                                  onPressed: () => _openForm(),
                                  icon: const Icon(Icons.person_add_outlined),
                                  label: const Text('Cadastrar Primeiro Servidor'),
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
                            return _ServidorCard(
                              item: item,
                              canEdit: canEdit,
                              currencyFormat: _currencyFormat,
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

class _ServidorCard extends StatelessWidget {
  const _ServidorCard({
    required this.item,
    required this.canEdit,
    required this.currencyFormat,
    required this.borderColor,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final Servidor item;
  final bool canEdit;
  final NumberFormat currencyFormat;
  final Color borderColor;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Ativo':
        return GmiColors.success;
      case 'Licença':
        return Colors.orange;
      case 'Aposentado':
        return GmiColors.primaryBlue;
      case 'Desligado':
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
              CircleAvatar(
                radius: 22,
                backgroundColor: GmiColors.primaryBlue,
                child: Text(
                  item.nome.isNotEmpty ? item.nome.substring(0, 1).toUpperCase() : 'S',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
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
                          item.nome,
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
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${item.cargo} • ${item.vinculo} • Matrícula: ${item.matricula}',
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Lotação: ${item.secretariaLotacao.isNotEmpty ? item.secretariaLotacao : item.entidadeNome}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    currencyFormat.format(item.remuneracaoBase),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: GmiColors.primaryBlue,
                    ),
                  ),
                  Text(
                    'Base',
                    style: theme.textTheme.bodySmall,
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
