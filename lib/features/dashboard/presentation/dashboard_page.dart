import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/navigation/gmi_module.dart';
import '../../../core/theme/gmi_theme.dart';
import '../../licitacoes/data/licitacoes_repository.dart';
import '../../licitacoes/domain/licitacao.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({
    super.key,
    required this.currentUser,
    required this.repository,
    required this.onSelectModule,
  });

  final UserProfile currentUser;
  final LicitacoesRepository repository;
  final ValueChanged<GmiModule> onSelectModule;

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
      stream: repository.watchLicitacoes(),
      builder: (context, snapshot) {
        final items = snapshot.data ?? [];
        final totalProcessos = items.length;
        final emAndamento =
            items.where((e) => e.status == 'Em Andamento').length;
        final alertasVencimento = items.where((e) => e.precisaAtencao).length;
        final totalHomologado = items.fold<double>(
          0,
          (sum, item) => sum + item.valorHomologado,
        );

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
                'Bem-vindo, ${currentUser.name} (${currentUser.role.label}). Visão consolidada do município.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: secondaryText,
                ),
              ),
              const SizedBox(height: 20),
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
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Acesso rápido aos módulos',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        ElevatedButton.icon(
                          onPressed: () => onSelectModule(GmiModule.licitacoes),
                          icon: const Icon(Icons.description_outlined),
                          label: const Text('Abrir Licitações'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () =>
                              onSelectModule(GmiModule.administracao),
                          icon: const Icon(Icons.manage_accounts_outlined),
                          label: const Text('Entidades & Usuários'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => onSelectModule(GmiModule.auditoria),
                          icon: const Icon(Icons.verified_user_outlined),
                          label: const Text('Trilha de Auditoria'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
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
