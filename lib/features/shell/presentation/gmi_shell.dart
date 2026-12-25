import 'package:flutter/material.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/navigation/gmi_module.dart';
import '../../../core/theme/gmi_theme.dart';
import '../../../core/widgets/gmi_law_chat_floating_widget.dart';
import '../../admin/data/admin_repository.dart';
import '../../admin/presentation/administracao_page.dart';
import '../../dashboard/presentation/dashboard_page.dart';
import '../../despesas/data/despesas_repository.dart';
import '../../despesas/presentation/despesas_page.dart';
import '../../licitacoes/data/licitacoes_repository.dart';
import '../../licitacoes/presentation/licitacoes_page.dart';
import '../../modules/presentation/module_placeholder_page.dart';
import '../../normativos/data/normativos_repository.dart';
import '../../normativos/presentation/normativos_page.dart';
import '../../configuracoes/presentation/configuracoes_page.dart';
import '../../financeiro/data/financeiro_repository.dart';
import '../../financeiro/presentation/financeiro_page.dart';
import '../../frota/data/frota_repository.dart';
import '../../frota/presentation/frota_page.dart';
import '../../relatorios/presentation/relatorios_page.dart';
import '../../rh/data/servidores_repository.dart';
import '../../rh/presentation/servidores_page.dart';

class GmiShell extends StatefulWidget {
  const GmiShell({
    super.key,
    required this.currentUser,
    required this.themeController,
    required this.licitacoesRepository,
    required this.adminRepository,
    required this.despesasRepository,
    required this.normativosRepository,
    required this.servidoresRepository,
    required this.financeiroRepository,
    required this.frotaRepository,
    required this.onSignOut,
  });

  final UserProfile currentUser;
  final ThemeController themeController;
  final LicitacoesRepository licitacoesRepository;
  final AdminRepository adminRepository;
  final DespesasRepository despesasRepository;
  final NormativosRepository normativosRepository;
  final ServidoresRepository servidoresRepository;
  final FinanceiroRepository financeiroRepository;
  final FrotaRepository frotaRepository;
  final VoidCallback onSignOut;

  @override
  State<GmiShell> createState() => _GmiShellState();
}

class _GmiShellState extends State<GmiShell> {
  GmiModule _selectedModule = GmiModule.dashboard;

  void _selectModule(GmiModule module, {bool closeDrawer = false}) {
    setState(() => _selectedModule = module);
    if (closeDrawer && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  void _showSupportDialog() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Suporte GMI'),
        content: const Text(
          'Central de suporte e implantação do sistema GMI.\n\n'
          'Em caso de dúvidas sobre permissões, entidades ou integração de acervo, entre em contato com o administrador do município.',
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
    final sidebarColor =
        isDark ? GmiColors.darkSidebar : GmiColors.lightSidebar;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 900;

        final sidebarContent = _SidebarContent(
          selectedModule: _selectedModule,
          isDark: isDark,
          sidebarColor: sidebarColor,
          borderColor: borderColor,
          onSelectModule: (m) => _selectModule(m, closeDrawer: !isDesktop),
          onToggleDark: widget.themeController.toggleDark,
          onSupport: _showSupportDialog,
          onSignOut: widget.onSignOut,
        );

        final body = _buildModuleBody();

        if (isDesktop) {
          return Scaffold(
            body: Stack(
              children: [
                Row(
                  children: [
                    SizedBox(width: 268, child: sidebarContent),
                    Expanded(
                      child: Column(
                        children: [
                          _TopBar(
                            user: widget.currentUser,
                            borderColor: borderColor,
                          ),
                          Expanded(child: body),
                        ],
                      ),
                    ),
                  ],
                ),
                const GmiLawChatFloatingWidget(),
              ],
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: Text(_selectedModule.label),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: CircleAvatar(
                  radius: 16,
                  backgroundColor: GmiColors.primaryBlue,
                  child: Text(
                    widget.currentUser.initials,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          drawer: Drawer(
            backgroundColor: sidebarColor,
            child: SafeArea(child: sidebarContent),
          ),
          body: Stack(
            children: [
              body,
              const GmiLawChatFloatingWidget(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildModuleBody() {
    switch (_selectedModule) {
      case GmiModule.dashboard:
        return DashboardPage(
          currentUser: widget.currentUser,
          licitacoesRepository: widget.licitacoesRepository,
          despesasRepository: widget.despesasRepository,
          frotaRepository: widget.frotaRepository,
          onSelectModule: (m) => _selectModule(m),
        );
      case GmiModule.licitacoes:
        return LicitacoesPage(
          repository: widget.licitacoesRepository,
          currentUser: widget.currentUser,
        );
      case GmiModule.administracao:
        return AdministracaoPage(
          currentUser: widget.currentUser,
          adminRepository: widget.adminRepository,
          licitacoesRepository: widget.licitacoesRepository,
        );
      case GmiModule.bibliotecaDespesas:
        return DespesasPage(
          repository: widget.despesasRepository,
          licitacoesRepository: widget.licitacoesRepository,
          currentUser: widget.currentUser,
        );
      case GmiModule.leisDecretosConvenios:
        return NormativosPage(
          repository: widget.normativosRepository,
          licitacoesRepository: widget.licitacoesRepository,
          currentUser: widget.currentUser,
        );
      case GmiModule.recursosHumanos:
        return ServidoresPage(
          repository: widget.servidoresRepository,
          licitacoesRepository: widget.licitacoesRepository,
          currentUser: widget.currentUser,
        );
      case GmiModule.financeiro:
        return FinanceiroPage(
          repository: widget.financeiroRepository,
          licitacoesRepository: widget.licitacoesRepository,
          currentUser: widget.currentUser,
        );
      case GmiModule.frotaCombustivel:
        return FrotaPage(
          repository: widget.frotaRepository,
          licitacoesRepository: widget.licitacoesRepository,
          currentUser: widget.currentUser,
        );
      case GmiModule.relatorios:
        return RelatoriosPage(
          currentUser: widget.currentUser,
          licitacoesRepository: widget.licitacoesRepository,
          despesasRepository: widget.despesasRepository,
          normativosRepository: widget.normativosRepository,
          servidoresRepository: widget.servidoresRepository,
          financeiroRepository: widget.financeiroRepository,
        );
      case GmiModule.configuracoes:
        return ConfiguracoesPage(
          currentUser: widget.currentUser,
          themeController: widget.themeController,
        );
      case GmiModule.auditoria:
        return ModulePlaceholderPage(
          module: _selectedModule,
        );
    }
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.user,
    required this.borderColor,
  });

  final UserProfile user;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: borderColor)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                user.name,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                user.role.label,
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(width: 12),
          CircleAvatar(
            backgroundColor: Colors.white,
            foregroundColor: GmiColors.darkBackground,
            child: Text(
              user.initials,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarContent extends StatelessWidget {
  const _SidebarContent({
    required this.selectedModule,
    required this.isDark,
    required this.sidebarColor,
    required this.borderColor,
    required this.onSelectModule,
    required this.onToggleDark,
    required this.onSupport,
    required this.onSignOut,
  });

  final GmiModule selectedModule;
  final bool isDark;
  final Color sidebarColor;
  final Color borderColor;
  final ValueChanged<GmiModule> onSelectModule;
  final ValueChanged<bool> onToggleDark;
  final VoidCallback onSupport;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final inactiveColor =
        isDark ? GmiColors.darkTextSecondary : GmiColors.lightTextSecondary;

    return Container(
      decoration: BoxDecoration(
        color: sidebarColor,
        border: Border(right: BorderSide(color: borderColor)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: GmiColors.primaryBlue,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.account_balance_outlined,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'GMI',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                      ),
                    ),
                    Text(
                      'Gestão Municipal',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: inactiveColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              children: GmiModule.values.map((module) {
                final selected = module == selectedModule;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: InkWell(
                    onTap: () => onSelectModule(module),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? GmiColors.primaryBlue
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            module.icon,
                            size: 20,
                            color: selected ? Colors.white : inactiveColor,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              module.label,
                              style: TextStyle(
                                color: selected ? Colors.white : inactiveColor,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          Divider(height: 1, color: borderColor),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: borderColor),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.dark_mode_outlined,
                        color: GmiColors.primaryBlue,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Modo Escuro',
                          style: TextStyle(fontWeight: FontWeight.w500),
                        ),
                      ),
                      Switch(
                        value: isDark,
                        onChanged: onToggleDark,
                        activeThumbColor: Colors.white,
                        activeTrackColor: GmiColors.primaryBlue,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                ListTile(
                  dense: true,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  leading: Icon(Icons.help_outline, color: inactiveColor),
                  title: Text(
                    'Suporte',
                    style: TextStyle(color: inactiveColor),
                  ),
                  onTap: onSupport,
                ),
                ListTile(
                  dense: true,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  leading: Icon(Icons.logout, color: inactiveColor),
                  title: Text(
                    'Sair',
                    style: TextStyle(color: inactiveColor),
                  ),
                  onTap: onSignOut,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
