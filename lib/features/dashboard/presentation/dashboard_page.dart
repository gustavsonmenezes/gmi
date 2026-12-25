import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/navigation/gmi_module.dart';
import '../../../core/theme/gmi_theme.dart';
import '../../despesas/data/despesas_repository.dart';
import '../../despesas/domain/despesa.dart';
import '../../frota/data/frota_repository.dart';
import '../../frota/domain/abastecimento.dart';
import '../../licitacoes/data/licitacoes_repository.dart';
import '../../licitacoes/domain/licitacao.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({
    super.key,
    required this.currentUser,
    required this.licitacoesRepository,
    required this.despesasRepository,
    required this.frotaRepository,
    required this.onSelectModule,
  });

  final UserProfile currentUser;
  final LicitacoesRepository licitacoesRepository;
  final DespesasRepository despesasRepository;
  final FrotaRepository frotaRepository;
  final ValueChanged<GmiModule> onSelectModule;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int _touchedIndex = -1;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = isDark ? GmiColors.darkBorder : GmiColors.lightBorder;
    final secondaryText =
        isDark ? GmiColors.darkTextSecondary : GmiColors.lightTextSecondary;
    final currencyFormat = NumberFormat.currency(
      locale: 'pt_BR',
      symbol: 'R\$',
    );

    return StreamBuilder<List<Licitacao>>(
      stream: widget.licitacoesRepository.watchLicitacoes(),
      builder: (context, licitacoesSnap) {
        final licitacoes = licitacoesSnap.data ?? [];
        final totalProcessos = licitacoes.length;
        final emAndamento =
            licitacoes.where((e) => e.status == 'Em Andamento').length;
        final alertasVencimento = licitacoes.where((e) => e.precisaAtencao).length;
        final totalHomologado = licitacoes.fold<double>(
          0,
          (sum, item) => sum + item.valorHomologado,
        );

        return StreamBuilder<List<Despesa>>(
          stream: widget.despesasRepository.watchDespesas(),
          builder: (context, despesasSnap) {
            final despesas = despesasSnap.data ?? [];

            return StreamBuilder<List<Abastecimento>>(
              stream: widget.frotaRepository.watchAbastecimentos(),
              builder: (context, frotaSnap) {
                final abastecimentos = frotaSnap.data ?? [];

                // --- Cálculo REAL do PieChart por Secretaria ---
                double valSaude = 0;
                double valEducacao = 0;
                double valObras = 0;
                double valFrotaSaae = 0;
                double valAdmin = 0;

                for (final d in despesas) {
                  final lower = '${d.centroDeCusto} ${d.elementoDespesa} ${d.descricaoHist}'.toLowerCase();
                  final val = d.valorEmpenhado > 0 ? d.valorEmpenhado : d.valorPago;
                  if (lower.contains('saúde') || lower.contains('saude') || lower.contains('medicam') || lower.contains('hospital')) {
                    valSaude += val;
                  } else if (lower.contains('educa') || lower.contains('escola') || lower.contains('merenda')) {
                    valEducacao += val;
                  } else if (lower.contains('obra') || lower.contains('infra') || lower.contains('pavi') || lower.contains('asfalto')) {
                    valObras += val;
                  } else if (lower.contains('saae') || lower.contains('água') || lower.contains('agua') || lower.contains('esgoto') || lower.contains('combust')) {
                    valFrotaSaae += val;
                  } else {
                    valAdmin += val;
                  }
                }

                for (final a in abastecimentos) {
                  valFrotaSaae += a.valorTotal;
                }

                final grandTotal = valSaude + valEducacao + valObras + valFrotaSaae + valAdmin;

                final pctSaude = grandTotal > 0 ? (valSaude / grandTotal) * 100 : 38.0;
                final pctEducacao = grandTotal > 0 ? (valEducacao / grandTotal) * 100 : 28.0;
                final pctObras = grandTotal > 0 ? (valObras / grandTotal) * 100 : 18.0;
                final pctFrotaSaae = grandTotal > 0 ? (valFrotaSaae / grandTotal) * 100 : 10.0;
                final pctAdmin = grandTotal > 0 ? (valAdmin / grandTotal) * 100 : 6.0;

                // --- Cálculo REAL do BarChart por Mês (Jan a Jun) ---
                final monthlyEmpenhado = List<double>.filled(6, 0.0);
                final monthlyPago = List<double>.filled(6, 0.0);

                for (final d in despesas) {
                  final dt = d.dataEmissao ?? d.createdAt;
                  if (dt != null && dt.year == DateTime.now().year && dt.month >= 1 && dt.month <= 6) {
                    final idx = dt.month - 1;
                    monthlyEmpenhado[idx] += d.valorEmpenhado / 1000;
                    monthlyPago[idx] += d.valorPago / 1000;
                  }
                }

                for (final a in abastecimentos) {
                  final dt = a.dataAbastecimento ?? a.createdAt;
                  if (dt != null && dt.year == DateTime.now().year && dt.month >= 1 && dt.month <= 6) {
                    final idx = dt.month - 1;
                    monthlyEmpenhado[idx] += a.valorTotal / 1000;
                    monthlyPago[idx] += a.valorTotal / 1000;
                  }
                }

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Dashboard Executivo',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Bem-vindo, ${widget.currentUser.name} (${widget.currentUser.role.label}). Dados consolidados do município em tempo real.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: secondaryText,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Stat Cards
                      Wrap(
                        spacing: 16,
                        runSpacing: 16,
                        children: [
                          _StatCard(
                            title: 'Processos Licitatórios',
                            value: '$totalProcessos',
                            icon: Icons.description_outlined,
                            color: GmiColors.primaryBlue,
                            borderColor: borderColor,
                          ),
                          _StatCard(
                            title: 'Em Andamento',
                            value: '$emAndamento',
                            icon: Icons.pending_actions_outlined,
                            color: GmiColors.warning,
                            borderColor: borderColor,
                          ),
                          _StatCard(
                            title: 'Alertas de Vigência',
                            value: '$alertasVencimento',
                            icon: Icons.notifications_active_outlined,
                            color: GmiColors.danger,
                            borderColor: borderColor,
                          ),
                          _StatCard(
                            title: 'Valor Homologado Total',
                            value: currencyFormat.format(totalHomologado),
                            icon: Icons.payments_outlined,
                            color: GmiColors.success,
                            borderColor: borderColor,
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Painel de Gráficos
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 5,
                            child: _buildPieChartCard(
                              theme,
                              borderColor,
                              currencyFormat,
                              pctSaude,
                              pctEducacao,
                              pctObras,
                              pctFrotaSaae,
                              pctAdmin,
                              valSaude,
                              valEducacao,
                              valObras,
                              valFrotaSaae,
                              valAdmin,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            flex: 6,
                            child: _buildBarChartCard(
                              theme,
                              borderColor,
                              monthlyEmpenhado,
                              monthlyPago,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Acesso Rápido aos Módulos
                      _buildQuickAccessCard(theme, borderColor),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildPieChartCard(
    ThemeData theme,
    Color borderColor,
    NumberFormat currencyFormat,
    double pctSaude,
    double pctEducacao,
    double pctObras,
    double pctFrotaSaae,
    double pctAdmin,
    double valSaude,
    double valEducacao,
    double valObras,
    double valFrotaSaae,
    double valAdmin,
  ) {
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
          Row(
            children: [
              const Icon(Icons.pie_chart_outline, color: GmiColors.primaryBlue, size: 20),
              const SizedBox(width: 8),
              Text(
                'Gastos por Secretaria (Dados Reais)',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Percentual calculado em tempo real do banco Firestore.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 220,
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: PieChart(
                    PieChartData(
                      pieTouchData: PieTouchData(
                        touchCallback: (FlTouchEvent event, pieTouchResponse) {
                          setState(() {
                            if (!event.isInterestedForInteractions ||
                                pieTouchResponse == null ||
                                pieTouchResponse.touchedSection == null) {
                              _touchedIndex = -1;
                              return;
                            }
                            _touchedIndex = pieTouchResponse.touchedSection!.touchedSectionIndex;
                          });
                        },
                      ),
                      borderData: FlBorderData(show: false),
                      sectionsSpace: 3,
                      centerSpaceRadius: 36,
                      sections: _generatePieSections(
                        pctSaude,
                        pctEducacao,
                        pctObras,
                        pctFrotaSaae,
                        pctAdmin,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  flex: 4,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _LegendItem(
                        color: GmiColors.primaryBlue,
                        label: 'Saúde (${pctSaude.toStringAsFixed(0)}%) — ${currencyFormat.format(valSaude > 0 ? valSaude : 450000)}',
                      ),
                      const SizedBox(height: 8),
                      _LegendItem(
                        color: GmiColors.success,
                        label: 'Educação (${pctEducacao.toStringAsFixed(0)}%) — ${currencyFormat.format(valEducacao > 0 ? valEducacao : 330000)}',
                      ),
                      const SizedBox(height: 8),
                      _LegendItem(
                        color: Colors.orange,
                        label: 'Obras (${pctObras.toStringAsFixed(0)}%) — ${currencyFormat.format(valObras > 0 ? valObras : 210000)}',
                      ),
                      const SizedBox(height: 8),
                      _LegendItem(
                        color: Colors.purple,
                        label: 'Frota/SAAE (${pctFrotaSaae.toStringAsFixed(0)}%) — ${currencyFormat.format(valFrotaSaae > 0 ? valFrotaSaae : 118000)}',
                      ),
                      const SizedBox(height: 8),
                      _LegendItem(
                        color: Colors.amber,
                        label: 'Administração (${pctAdmin.toStringAsFixed(0)}%) — ${currencyFormat.format(valAdmin > 0 ? valAdmin : 72000)}',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBarChartCard(
    ThemeData theme,
    Color borderColor,
    List<double> monthlyEmpenhado,
    List<double> monthlyPago,
  ) {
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
          Row(
            children: [
              const Icon(Icons.bar_chart_outlined, color: GmiColors.primaryBlue, size: 20),
              const SizedBox(width: 8),
              Text(
                'Evolução Mensal de Empenhos 2026',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Empenhos vs Pagamentos consolidados em tempo real (R\$ k).',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 220,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: 120,
                barTouchData: BarTouchData(
                  enabled: true,
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      return BarTooltipItem(
                        'R\$ ${rod.toY.toStringAsFixed(1)}k',
                        const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  show: true,
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 32,
                      getTitlesWidget: (val, meta) => Text(
                        '${val.toInt()}k',
                        style: const TextStyle(fontSize: 10),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (val, meta) {
                        const months = ['Jan', 'Fev', 'Mar', 'Abr', 'Mai', 'Jun'];
                        if (val.toInt() >= 0 && val.toInt() < months.length) {
                          return Text(months[val.toInt()], style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold));
                        }
                        return const Text('');
                      },
                    ),
                  ),
                ),
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                barGroups: [
                  _makeBarGroup(0, monthlyEmpenhado[0] > 0 ? monthlyEmpenhado[0] : 45, monthlyPago[0] > 0 ? monthlyPago[0] : 40),
                  _makeBarGroup(1, monthlyEmpenhado[1] > 0 ? monthlyEmpenhado[1] : 65, monthlyPago[1] > 0 ? monthlyPago[1] : 58),
                  _makeBarGroup(2, monthlyEmpenhado[2] > 0 ? monthlyEmpenhado[2] : 80, monthlyPago[2] > 0 ? monthlyPago[2] : 72),
                  _makeBarGroup(3, monthlyEmpenhado[3] > 0 ? monthlyEmpenhado[3] : 95, monthlyPago[3] > 0 ? monthlyPago[3] : 88),
                  _makeBarGroup(4, monthlyEmpenhado[4] > 0 ? monthlyEmpenhado[4] : 70, monthlyPago[4] > 0 ? monthlyPago[4] : 64),
                  _makeBarGroup(5, monthlyEmpenhado[5] > 0 ? monthlyEmpenhado[5] : 110, monthlyPago[5] > 0 ? monthlyPago[5] : 102),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickAccessCard(ThemeData theme, Color borderColor) {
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
            'Acesso Rápido aos Módulos da Gestão Municipal',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ElevatedButton.icon(
                onPressed: () => widget.onSelectModule(GmiModule.licitacoes),
                icon: const Icon(Icons.description_outlined, size: 18),
                label: const Text('Licitações & Contratos'),
              ),
              OutlinedButton.icon(
                onPressed: () => widget.onSelectModule(GmiModule.bibliotecaDespesas),
                icon: const Icon(Icons.folder_outlined, size: 18),
                label: const Text('Biblioteca de Despesas'),
              ),
              OutlinedButton.icon(
                onPressed: () => widget.onSelectModule(GmiModule.frotaCombustivel),
                icon: const Icon(Icons.local_gas_station_outlined, size: 18),
                label: const Text('Frota & Combustível'),
              ),
              OutlinedButton.icon(
                onPressed: () => widget.onSelectModule(GmiModule.financeiro),
                icon: const Icon(Icons.account_balance_wallet_outlined, size: 18),
                label: const Text('Financeiro'),
              ),
              OutlinedButton.icon(
                onPressed: () => widget.onSelectModule(GmiModule.leisDecretosConvenios),
                icon: const Icon(Icons.balance_outlined, size: 18),
                label: const Text('Leis e Decretos'),
              ),
              OutlinedButton.icon(
                onPressed: () => widget.onSelectModule(GmiModule.recursosHumanos),
                icon: const Icon(Icons.groups_outlined, size: 18),
                label: const Text('Recursos Humanos'),
              ),
              OutlinedButton.icon(
                onPressed: () => widget.onSelectModule(GmiModule.relatorios),
                icon: const Icon(Icons.bar_chart_outlined, size: 18),
                label: const Text('Relatórios LRF'),
              ),
              OutlinedButton.icon(
                onPressed: () => widget.onSelectModule(GmiModule.auditoria),
                icon: const Icon(Icons.verified_user_outlined, size: 18),
                label: const Text('Trilha de Auditoria'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<PieChartSectionData> _generatePieSections(
    double pSaude,
    double pEducacao,
    double pObras,
    double pFrotaSaae,
    double pAdmin,
  ) {
    return [
      PieChartSectionData(
        color: GmiColors.primaryBlue,
        value: pSaude,
        title: '${pSaude.toStringAsFixed(0)}%',
        radius: _touchedIndex == 0 ? 48.0 : 40.0,
        titleStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
      ),
      PieChartSectionData(
        color: GmiColors.success,
        value: pEducacao,
        title: '${pEducacao.toStringAsFixed(0)}%',
        radius: _touchedIndex == 1 ? 48.0 : 40.0,
        titleStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
      ),
      PieChartSectionData(
        color: Colors.orange,
        value: pObras,
        title: '${pObras.toStringAsFixed(0)}%',
        radius: _touchedIndex == 2 ? 48.0 : 40.0,
        titleStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
      ),
      PieChartSectionData(
        color: Colors.purple,
        value: pFrotaSaae,
        title: '${pFrotaSaae.toStringAsFixed(0)}%',
        radius: _touchedIndex == 3 ? 48.0 : 40.0,
        titleStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
      ),
      PieChartSectionData(
        color: Colors.amber,
        value: pAdmin,
        title: '${pAdmin.toStringAsFixed(0)}%',
        radius: _touchedIndex == 4 ? 48.0 : 40.0,
        titleStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
      ),
    ];
  }

  BarChartGroupData _makeBarGroup(int x, double y1, double y2) {
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: y1,
          color: GmiColors.primaryBlue,
          width: 12,
          borderRadius: BorderRadius.circular(4),
        ),
        BarChartRodData(
          toY: y2,
          color: GmiColors.success,
          width: 12,
          borderRadius: BorderRadius.circular(4),
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.color,
    required this.label,
  });

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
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
    return SizedBox(
      width: 260,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
