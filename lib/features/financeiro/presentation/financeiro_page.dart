import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/theme/gmi_theme.dart';
import '../../../core/utils/csv_exporter.dart';
import '../../licitacoes/data/licitacoes_repository.dart';
import '../data/financeiro_repository.dart';
import '../domain/lancamento_financeiro.dart';
import 'financeiro_form_page.dart';

class FinanceiroPage extends StatefulWidget {
  const FinanceiroPage({
    super.key,
    required this.repository,
    required this.licitacoesRepository,
    required this.currentUser,
  });

  final FinanceiroRepository repository;
  final LicitacoesRepository licitacoesRepository;
  final UserProfile currentUser;

  @override
  State<FinanceiroPage> createState() => _FinanceiroPageState();
}

class _FinanceiroPageState extends State<FinanceiroPage> {
  final _searchController = TextEditingController();
  final _currencyFormat = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: 'R\$',
  );
  final _dateFormat = DateFormat('dd/MM/yyyy');

  String _tipoFilter = 'Todos';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _exportarCsv(List<LancamentoFinanceiro> items) async {
    final headers = [
      'Código Conta',
      'Descrição',
      'Ano Exercício',
      'Tipo de Operação',
      'Categoria Orçamentária',
      'Entidade',
      'Fonte de Recurso',
      'Valor Previsto / Fixado (R\$)',
      'Valor Realizado / Arrecadado (R\$)',
      'Balanço / Diferença (R\$)',
    ];

    final rows = items.map((item) {
      return [
        item.codigoConta,
        item.descricao,
        item.ano,
        item.tipo,
        item.categoria,
        item.entidadeNome,
        item.fonteRecurso,
        item.valorPrevisto.toStringAsFixed(2),
        item.valorRealizado.toStringAsFixed(2),
        item.diferenca.toStringAsFixed(2),
      ];
    }).toList();

    final success = await CsvExporter.exportCsv(
      fileName: 'relatorio_financeiro_${DateTime.now().millisecondsSinceEpoch}.csv',
      headers: headers,
      rows: rows,
    );

    if (mounted && success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Relatório CSV financeiro gerado com sucesso!')),
      );
    }
  }

  Future<void> _openForm({LancamentoFinanceiro? existing}) async {
    await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => FinanceiroFormPage(
          repository: widget.repository,
          licitacoesRepository: widget.licitacoesRepository,
          currentUser: widget.currentUser,
          existing: existing,
        ),
      ),
    );
  }

  Future<void> _confirmDelete(LancamentoFinanceiro item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir lançamento financeiro'),
        content: Text(
          'Deseja remover o lançamento ${item.codigoConta} - ${item.descricao}? Esta ação será registrada na auditoria.',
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
      await widget.repository.deleteLancamento(
        item: item,
        user: widget.currentUser,
      );
    }
  }

  void _showDetails(LancamentoFinanceiro item) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${item.codigoConta} — ${item.descricao}'),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _DetailLine('Órgão / Entidade', item.entidadeNome),
                _DetailLine('Exercício', item.ano.toString()),
                _DetailLine('Tipo de Operação', item.tipo),
                _DetailLine('Categoria', item.categoria),
                _DetailLine('Fonte de Recurso', item.fonteRecurso),
                _DetailLine('Valor Previsto/Fixado', _currencyFormat.format(item.valorPrevisto)),
                _DetailLine('Valor Realizado/Arrecadado', _currencyFormat.format(item.valorRealizado)),
                _DetailLine('Diferença / Resultado', _currencyFormat.format(item.diferenca)),
                if (item.dataLancamento != null)
                  _DetailLine('Data do Lançamento', _dateFormat.format(item.dataLancamento!)),
                if (item.observacoes.isNotEmpty)
                  _DetailLine('Observações', item.observacoes),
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

    return StreamBuilder<List<LancamentoFinanceiro>>(
      stream: widget.repository.watchLancamentos(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final lancamentos = snapshot.data ?? [];
        final query = _searchController.text.trim().toLowerCase();

        final filtered = lancamentos.where((item) {
          final matchesSearch = query.isEmpty ||
              item.codigoConta.toLowerCase().contains(query) ||
              item.descricao.toLowerCase().contains(query) ||
              item.fonteRecurso.toLowerCase().contains(query) ||
              item.entidadeNome.toLowerCase().contains(query);

          final matchesTipo = _tipoFilter == 'Todos' || item.tipo == _tipoFilter;

          return matchesSearch && matchesTipo;
        }).toList();

        // KPIs
        final totalPrevisto = filtered.fold<double>(0, (sum, l) => sum + l.valorPrevisto);
        final totalRealizado = filtered.fold<double>(0, (sum, l) => sum + l.valorRealizado);
        final percentualExecucao = totalPrevisto > 0 ? (totalRealizado / totalPrevisto) * 100 : 0.0;
        final saldoDiferenca = totalRealizado - totalPrevisto;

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
                            'Execução Orçamentária & Financeira',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Acompanhamento de receitas, dotações orçamentárias, fontes de recurso e saldos.',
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
                            label: const Text('Novo Lançamento'),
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
                        title: 'Total Previsto/Fixado',
                        value: _currencyFormat.format(totalPrevisto),
                        icon: Icons.account_balance_outlined,
                        color: GmiColors.primaryBlue,
                        borderColor: borderColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _KpiCard(
                        title: 'Total Realizado/Arrecadado',
                        value: _currencyFormat.format(totalRealizado),
                        icon: Icons.savings_outlined,
                        color: GmiColors.success,
                        borderColor: borderColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _KpiCard(
                        title: 'Execução Orçamentária',
                        value: '${percentualExecucao.toStringAsFixed(1)}%',
                        icon: Icons.donut_large_outlined,
                        color: Colors.purple,
                        borderColor: borderColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _KpiCard(
                        title: 'Balanço / Saldo',
                        value: _currencyFormat.format(saldoDiferenca),
                        icon: Icons.trending_up_outlined,
                        color: saldoDiferenca >= 0 ? GmiColors.success : GmiColors.danger,
                        borderColor: borderColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Search & Filter Chips
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'Buscar por conta, descrição, fonte de recurso...',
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
                      children: ['Todos', ...LancamentoTipo.all].map((tipo) {
                        final isSelected = _tipoFilter == tipo;
                        return ChoiceChip(
                          label: Text(tipo),
                          selected: isSelected,
                          onSelected: (val) {
                            if (val) setState(() => _tipoFilter = tipo);
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Lista
                Expanded(
                  child: filtered.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.account_balance_wallet_outlined,
                                size: 56,
                                color: Colors.grey,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                lancamentos.isEmpty
                                    ? 'Nenhum lançamento orçamentário registrado ainda.'
                                    : 'Nenhum lançamento encontrado com estes filtros.',
                                style: theme.textTheme.titleMedium,
                              ),
                              if (lancamentos.isEmpty && canEdit) ...[
                                const SizedBox(height: 16),
                                ElevatedButton.icon(
                                  onPressed: () => _openForm(),
                                  icon: const Icon(Icons.add),
                                  label: const Text('Cadastrar Primeiro Lançamento'),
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
                            return _LancamentoCard(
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

class _LancamentoCard extends StatelessWidget {
  const _LancamentoCard({
    required this.item,
    required this.canEdit,
    required this.currencyFormat,
    required this.borderColor,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final LancamentoFinanceiro item;
  final bool canEdit;
  final NumberFormat currencyFormat;
  final Color borderColor;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final execPct = item.valorPrevisto > 0 ? (item.valorRealizado / item.valorPrevisto) * 100 : 0.0;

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
                  color: GmiColors.primaryBlue.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.account_balance_wallet_outlined,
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
                          '${item.codigoConta} — ${item.descricao}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Chip(
                          visualDensity: VisualDensity.compact,
                          label: Text(
                            item.tipo,
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Categoria: ${item.categoria} • ${item.entidadeNome}',
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Fonte: ${item.fonteRecurso}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    currencyFormat.format(item.valorRealizado),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: GmiColors.success,
                    ),
                  ),
                  Text(
                    'Previsto: ${currencyFormat.format(item.valorPrevisto)} (${execPct.toStringAsFixed(0)}%)',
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
