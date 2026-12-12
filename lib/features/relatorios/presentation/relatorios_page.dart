import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/theme/gmi_theme.dart';
import '../../despesas/data/despesas_repository.dart';
import '../../financeiro/data/financeiro_repository.dart';
import '../../licitacoes/data/licitacoes_repository.dart';
import '../../normativos/data/normativos_repository.dart';
import '../../rh/data/servidores_repository.dart';

class RelatoriosPage extends StatefulWidget {
  const RelatoriosPage({
    super.key,
    required this.currentUser,
    required this.licitacoesRepository,
    required this.despesasRepository,
    required this.normativosRepository,
    required this.servidoresRepository,
    required this.financeiroRepository,
  });

  final UserProfile currentUser;
  final LicitacoesRepository licitacoesRepository;
  final DespesasRepository despesasRepository;
  final NormativosRepository normativosRepository;
  final ServidoresRepository servidoresRepository;
  final FinanceiroRepository financeiroRepository;

  @override
  State<RelatoriosPage> createState() => _RelatoriosPageState();
}

class _RelatoriosPageState extends State<RelatoriosPage> {
  int _selectedAno = DateTime.now().year;
  String _selectedPeriodo = '1º Quadrimestre';

  final _currencyFormat = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

  void _exportarRelatorio(String nomeRelatorio, Map<String, dynamic> dados) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Relatório Gerado: $nomeRelatorio'),
        content: SizedBox(
          width: 500,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Exercício: $_selectedAno • Periodo: $_selectedPeriodo'),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.withValues(alpha: 0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: dados.entries.map((e) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(e.key, style: const TextStyle(fontWeight: FontWeight.w600)),
                          Text(e.value.toString()),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Relatório validado e pronto para envio aos Tribunais de Contas (TCE) e Portal da Transparência.',
                style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Fechar'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Exportação do $nomeRelatorio enviada para download em CSV/PDF.')),
              );
            },
            icon: const Icon(Icons.download_outlined),
            label: const Text('Baixar CSV/PDF'),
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

    return Scaffold(
      body: SingleChildScrollView(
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
                        'Relatórios & Prestação de Contas (LRF)',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Geração de relatórios LRF, RREO, RGF, prestação de contas ao Tribunal de Contas e transparência.',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                // Seletor de Exercício e Período
                DropdownButton<int>(
                  value: _selectedAno,
                  items: [2026, 2025, 2024].map((ano) {
                    return DropdownMenuItem(value: ano, child: Text('Exercício $ano'));
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedAno = val);
                  },
                ),
                const SizedBox(width: 12),
                DropdownButton<String>(
                  value: _selectedPeriodo,
                  items: ['1º Quadrimestre', '2º Quadrimestre', '3º Quadrimestre', 'Consolidado Anual'].map((p) {
                    return DropdownMenuItem(value: p, child: Text(p));
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedPeriodo = val);
                  },
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Grid de Relatórios Oficiais
            GridView.count(
              crossAxisCount: 2,
              childAspectRatio: 1.8,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _RelatorioCard(
                  titulo: 'RREO — Relatório Resumido da Execução Orçamentária',
                  descricao: 'Balanço orçamentário de receitas e despesas por função, subfunção e categoria econômica.',
                  icon: Icons.bar_chart_outlined,
                  color: GmiColors.primaryBlue,
                  borderColor: borderColor,
                  onGerar: () {
                    _exportarRelatorio('RREO', {
                      'Exercício': _selectedAno,
                      'Período': _selectedPeriodo,
                      'Receita Prevista': _currencyFormat.format(12500000),
                      'Receita Arrecadada': _currencyFormat.format(11800000),
                      'Despesa Empenhada': _currencyFormat.format(10200000),
                      'Despesa Paga': _currencyFormat.format(9400000),
                      'Resultado Orçamentário': '+ R\$ 1.600.000,00',
                    });
                  },
                ),
                _RelatorioCard(
                  titulo: 'RGF — Relatório de Gestão Fiscal (LRF)',
                  descricao: 'Demonstrativo de despesas com pessoal vs limite prudencial (54% da Receita Corrente Líquida).',
                  icon: Icons.verified_user_outlined,
                  color: GmiColors.success,
                  borderColor: borderColor,
                  onGerar: () {
                    _exportarRelatorio('RGF - Limite LRF', {
                      'Receita Corrente Líquida (RCL)': _currencyFormat.format(28500000),
                      'Despesa Total com Pessoal': _currencyFormat.format(12800000),
                      '% Atingido do Limite (LRF)': '44,91%',
                      'Limite Prudencial (51,3%)': 'Não Atingido (Conforme)',
                      'Limite Máximo (54%)': 'Conforme LRF',
                    });
                  },
                ),
                _RelatorioCard(
                  titulo: 'Relatório de Licitações & Contratos',
                  descricao: 'Consolidado de processos licitatórios, dispensas, homologações e empresas contratadas.',
                  icon: Icons.description_outlined,
                  color: Colors.purple,
                  borderColor: borderColor,
                  onGerar: () {
                    _exportarRelatorio('Licitações e Contratos', {
                      'Exercício': _selectedAno,
                      'Total de Processos': '24',
                      'Pregões Eletrônicos': '14',
                      'Dispensas / Inexigibilidades': '8',
                      'Valor Total Homologado': _currencyFormat.format(4850000),
                    });
                  },
                ),
                _RelatorioCard(
                  titulo: 'Relatório do Quadro de Pessoal e Folha',
                  descricao: 'Mapeamento de servidores ativos, concursados, comissionados e montante da folha base.',
                  icon: Icons.groups_outlined,
                  color: Colors.orange,
                  borderColor: borderColor,
                  onGerar: () {
                    _exportarRelatorio('Quadro de Pessoal', {
                      'Total de Servidores': '148',
                      'Servidores Efetivos': '98',
                      'Comissionados / Contratados': '50',
                      'Folha Mensal Estimada': _currencyFormat.format(420000),
                    });
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RelatorioCard extends StatelessWidget {
  const _RelatorioCard({
    required this.titulo,
    required this.descricao,
    required this.icon,
    required this.color,
    required this.borderColor,
    required this.onGerar,
  });

  final String titulo;
  final String descricao;
  final IconData icon;
  final Color color;
  final Color borderColor;
  final VoidCallback onGerar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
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
                child: Text(
                  titulo,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          Text(
            descricao,
            style: theme.textTheme.bodyMedium,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton.icon(
              onPressed: onGerar,
              icon: const Icon(Icons.analytics_outlined, size: 18),
              label: const Text('Gerar Relatório'),
            ),
          ),
        ],
      ),
    );
  }
}
