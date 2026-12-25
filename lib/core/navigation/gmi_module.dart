import 'package:flutter/material.dart';

enum GmiModule {
  dashboard(
    label: 'Dashboard',
    description: 'Visão executiva consolidada da gestão municipal.',
    icon: Icons.grid_view_outlined,
  ),
  licitacoes(
    label: 'Licitações',
    description:
        'Biblioteca para consulta de processos licitatórios, contratos e acervo.',
    icon: Icons.description_outlined,
  ),
  bibliotecaDespesas(
    label: 'Biblioteca de Despesas',
    description: 'Catálogo padronizado de despesas, empenhos e centros de custo.',
    icon: Icons.folder_outlined,
  ),
  auditoria(
    label: 'Auditoria',
    description: 'Controle interno, trilhas de auditoria e conformidade.',
    icon: Icons.verified_user_outlined,
  ),
  recursosHumanos(
    label: 'Recursos Humanos',
    description: 'Servidores, lotação, portarias e folha municipal.',
    icon: Icons.groups_outlined,
  ),
  leisDecretosConvenios(
    label: 'Leis, Decretos e Convênios',
    description: 'Repositório normativo e controle de prestação de contas.',
    icon: Icons.balance_outlined,
  ),
  financeiro(
    label: 'Financeiro',
    description: 'Execução orçamentária, receitas, despesas e saldos.',
    icon: Icons.account_balance_wallet_outlined,
  ),
  frotaCombustivel(
    label: 'Frota & Combustível',
    description: 'Veículos municipais, cotas de abastecimento e média KM/L.',
    icon: Icons.local_gas_station_outlined,
  ),
  relatorios(
    label: 'Relatórios',
    description: 'Relatórios gerenciais, LRF e prestações de contas.',
    icon: Icons.bar_chart_outlined,
  ),
  configuracoes(
    label: 'Configurações',
    description: 'Preferências do sistema, alertas de vencimento e integrações.',
    icon: Icons.settings_outlined,
  ),
  administracao(
    label: 'Administração',
    description: 'Entidades municipais, usuários e perfis de acesso.',
    icon: Icons.manage_accounts_outlined,
  );

  const GmiModule({
    required this.label,
    required this.description,
    required this.icon,
  });

  final String label;
  final String description;
  final IconData icon;
}
