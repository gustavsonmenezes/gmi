import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/theme/gmi_theme.dart';
import '../../licitacoes/data/licitacoes_repository.dart';
import '../../licitacoes/domain/licitacao.dart';
import '../data/admin_repository.dart';

class AdministracaoPage extends StatefulWidget {
  const AdministracaoPage({
    super.key,
    required this.currentUser,
    required this.adminRepository,
    required this.licitacoesRepository,
  });

  final UserProfile currentUser;
  final AdminRepository adminRepository;
  final LicitacoesRepository licitacoesRepository;

  @override
  State<AdministracaoPage> createState() => _AdministracaoPageState();
}

class _AdministracaoPageState extends State<AdministracaoPage> {
  int _selectedTab = 0; // 0 = Usuários, 1 = Entidades
  String _userFilter = 'Todos'; // Todos, Pendentes, Ativos, Bloqueados
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _showCreateEntidadeDialog() async {
    final nomeCtrl = TextEditingController();
    final siglaCtrl = TextEditingController();
    final cnpjCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final created = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nova Entidade / Órgão'),
        content: SizedBox(
          width: 420,
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nomeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nome da Entidade',
                    hintText: 'Ex: Prefeitura Municipal',
                  ),
                  validator: (v) =>
                      (v?.trim().length ?? 0) < 2 ? 'Obrigatório' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: siglaCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Sigla',
                    hintText: 'Ex: PM / FMS / FME',
                  ),
                  validator: (v) =>
                      (v?.trim().length ?? 0) < 2 ? 'Obrigatório' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: cnpjCtrl,
                  decoration: const InputDecoration(
                    labelText: 'CNPJ',
                    hintText: '00.000.000/0001-00',
                  ),
                  validator: (v) =>
                      (v?.trim().length ?? 0) < 14 ? 'CNPJ inválido' : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.of(context).pop(true);
              }
            },
            child: const Text('Salvar'),
          ),
        ],
      ),
    );

    if (created == true && mounted) {
      try {
        await widget.licitacoesRepository.createEntidade(
          nome: nomeCtrl.text,
          sigla: siglaCtrl.text,
          cnpj: cnpjCtrl.text,
          user: widget.currentUser,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Entidade cadastrada com sucesso.')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Erro ao cadastrar entidade: $e')),
          );
        }
      }
    }
  }

  Future<void> _showUserAccessDialog(
    UserProfile target,
    List<EntidadeModel> entidades,
  ) async {
    final isSelf = target.uid == widget.currentUser.uid;
    final isPending = target.role == UserRole.pendente && !target.active;

    var selectedRole =
        isPending ? UserRole.operador : target.role;
    var selectedActive = isPending ? true : target.active;
    var selectedEntidadeId = target.entidadeId;

    if (selectedEntidadeId != 'all' &&
        !entidades.any((e) => e.id == selectedEntidadeId)) {
      selectedEntidadeId = 'all';
    }

    var isSaving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                isPending ? 'Aprovar Acesso' : 'Gerenciar Usuário',
              ),
              content: SizedBox(
                width: 440,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      target.name,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    Text(
                      target.email,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<UserRole>(
                      initialValue: selectedRole,
                      decoration: const InputDecoration(
                        labelText: 'Perfil de Acesso',
                      ),
                      items: UserRole.values
                          .where((r) => r != UserRole.pendente)
                          .map(
                            (role) => DropdownMenuItem(
                              value: role,
                              child: Text(role.label),
                            ),
                          )
                          .toList(),
                      onChanged: isSelf
                          ? null
                          : (value) {
                              if (value != null) {
                                setDialogState(() => selectedRole = value);
                              }
                            },
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: selectedEntidadeId,
                      decoration: const InputDecoration(
                        labelText: 'Entidade / Órgão Vinculado',
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: 'all',
                          child: Text('Todas as entidades'),
                        ),
                        ...entidades.map(
                          (e) => DropdownMenuItem(
                            value: e.id,
                            child: Text('${e.sigla} - ${e.nome}'),
                          ),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => selectedEntidadeId = value);
                        }
                      },
                    ),
                    const SizedBox(height: 14),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Usuário ativo no sistema'),
                      subtitle: Text(
                        isSelf
                            ? 'Você não pode desativar sua própria conta.'
                            : selectedActive
                                ? 'Pode acessar os módulos liberados.'
                                : 'Acesso bloqueado.',
                      ),
                      value: selectedActive,
                      onChanged: isSelf
                          ? null
                          : (value) =>
                              setDialogState(() => selectedActive = value),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed:
                      isSaving ? null : () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton.icon(
                  onPressed: isSaving
                      ? null
                      : () async {
                          setDialogState(() => isSaving = true);
                          try {
                            await widget.adminRepository.updateUserAccess(
                              targetUser: target,
                              role: selectedRole,
                              active: selectedActive,
                              entidadeId: selectedEntidadeId,
                              adminUser: widget.currentUser,
                            );
                            if (dialogContext.mounted) {
                              Navigator.of(dialogContext).pop();
                            }
                            if (mounted) {
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Acesso de ${target.name} atualizado.',
                                  ),
                                ),
                              );
                            }
                          } catch (e) {
                            setDialogState(() => isSaving = false);
                            if (mounted) {
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                SnackBar(
                                  content: Text('Erro ao atualizar acesso: $e'),
                                ),
                              );
                            }
                          }
                        },
                  icon: isSaving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check, size: 18),
                  label: Text(isPending ? 'Aprovar e Ativar' : 'Salvar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = isDark ? GmiColors.darkBorder : GmiColors.lightBorder;
    final secondaryText =
        isDark ? GmiColors.darkTextSecondary : GmiColors.lightTextSecondary;

    return StreamBuilder<List<EntidadeModel>>(
      stream: widget.licitacoesRepository.watchEntidades(),
      builder: (context, entidadesSnap) {
        final entidades = entidadesSnap.data ?? [];

        return StreamBuilder<List<UserProfile>>(
          stream: widget.currentUser.isAdmin
              ? widget.adminRepository.watchUsers()
              : Stream.value(const <UserProfile>[]),
          builder: (context, usersSnap) {
            final allUsers = usersSnap.data ?? [];
            final pendingCount = allUsers
                .where((u) => !u.active && u.role == UserRole.pendente)
                .length;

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
                            'Administração',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Gerencie acessos de servidores, perfis de permissão e entidades municipais.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: secondaryText,
                            ),
                          ),
                        ],
                      ),
                      if (_selectedTab == 1 && widget.currentUser.isAdmin)
                        ElevatedButton.icon(
                          onPressed: _showCreateEntidadeDialog,
                          icon: const Icon(Icons.add),
                          label: const Text('Nova Entidade'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _AdminTab(
                        icon: Icons.manage_accounts_outlined,
                        label: 'Usuários e Permissões',
                        badgeCount: pendingCount,
                        selected: _selectedTab == 0,
                        onTap: () => setState(() => _selectedTab = 0),
                      ),
                      const SizedBox(width: 12),
                      _AdminTab(
                        icon: Icons.account_balance_outlined,
                        label: 'Entidades / Órgãos',
                        selected: _selectedTab == 1,
                        onTap: () => setState(() => _selectedTab = 1),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: _selectedTab == 0
                        ? _buildUsersTab(
                            context,
                            theme: theme,
                            borderColor: borderColor,
                            secondaryText: secondaryText,
                            usersSnap: usersSnap,
                            allUsers: allUsers,
                            entidades: entidades,
                          )
                        : _buildEntidadesTab(
                            theme: theme,
                            borderColor: borderColor,
                            entidadesSnap: entidadesSnap,
                            entidades: entidades,
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildUsersTab(
    BuildContext context, {
    required ThemeData theme,
    required Color borderColor,
    required Color secondaryText,
    required AsyncSnapshot<List<UserProfile>> usersSnap,
    required List<UserProfile> allUsers,
    required List<EntidadeModel> entidades,
  }) {
    if (!widget.currentUser.isAdmin) {
      return Center(
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor),
          ),
          child: const Text(
            'Somente usuários com perfil Administrador podem aprovar ou gerenciar contas.',
          ),
        ),
      );
    }

    if (usersSnap.connectionState == ConnectionState.waiting) {
      return const Center(child: CircularProgressIndicator());
    }
    if (usersSnap.hasError) {
      return Center(
        child: Text('Erro ao carregar usuários: ${usersSnap.error}'),
      );
    }

    final query = _searchController.text.trim().toLowerCase();
    final filtered = allUsers.where((u) {
      if (_userFilter == 'Pendentes' &&
          !(u.role == UserRole.pendente && !u.active)) {
        return false;
      }
      if (_userFilter == 'Ativos' && !u.active) {
        return false;
      }
      if (_userFilter == 'Bloqueados' &&
          (u.active || u.role == UserRole.pendente)) {
        return false;
      }
      if (query.isEmpty) return true;
      return u.name.toLowerCase().contains(query) ||
          u.email.toLowerCase().contains(query);
    }).toList();

    final dateFormat = DateFormat('dd/MM/yyyy HH:mm');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 340,
              child: TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: 'Buscar por nome ou e-mail...',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ),
            for (final filter in ['Todos', 'Pendentes', 'Ativos', 'Bloqueados'])
              ChoiceChip(
                label: Text(filter),
                selected: _userFilter == filter,
                onSelected: (_) => setState(() => _userFilter = filter),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Expanded(
          child: filtered.isEmpty
              ? const Center(
                  child: Text('Nenhum usuário encontrado com esse filtro.'),
                )
              : ListView.separated(
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final user = filtered[index];
                    final isPending =
                        user.role == UserRole.pendente && !user.active;
                    final entidadeNome = user.entidadeId == 'all'
                        ? 'Todas as entidades'
                        : entidades
                                .where((e) => e.id == user.entidadeId)
                                .map((e) => '${e.sigla} - ${e.nome}')
                                .firstOrNull ??
                            user.entidadeId;

                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: theme.cardColor,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isPending
                              ? GmiColors.warning.withValues(alpha: 0.6)
                              : borderColor,
                        ),
                      ),
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 14,
                        runSpacing: 12,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircleAvatar(
                                backgroundColor: isPending
                                    ? GmiColors.warning
                                    : GmiColors.primaryBlue,
                                child: Text(
                                  user.initials,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        user.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      if (user.uid == widget.currentUser.uid) ...[
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: GmiColors.primaryBlue
                                                .withValues(alpha: 0.16),
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                          child: const Text(
                                            'Você',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: GmiColors.primaryBlue,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  Text(
                                    user.email,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: secondaryText,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Órgão: $entidadeNome'
                                    '${user.createdAt != null ? ' • Cadastro: ${dateFormat.format(user.createdAt!)}' : ''}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: secondaryText,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _AccessBadge(user: user),
                              const SizedBox(width: 10),
                              if (isPending)
                                ElevatedButton.icon(
                                  onPressed: () =>
                                      _showUserAccessDialog(user, entidades),
                                  icon: const Icon(Icons.check_circle_outline,
                                      size: 18),
                                  label: const Text('Aprovar'),
                                )
                              else
                                OutlinedButton.icon(
                                  onPressed: () =>
                                      _showUserAccessDialog(user, entidades),
                                  icon: const Icon(Icons.tune, size: 18),
                                  label: const Text('Gerenciar'),
                                ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildEntidadesTab({
    required ThemeData theme,
    required Color borderColor,
    required AsyncSnapshot<List<EntidadeModel>> entidadesSnap,
    required List<EntidadeModel> entidades,
  }) {
    if (entidadesSnap.connectionState == ConnectionState.waiting) {
      return const Center(child: CircularProgressIndicator());
    }
    if (entidades.isEmpty) {
      return Center(
        child: Text(
          widget.currentUser.isAdmin
              ? 'Nenhuma entidade cadastrada. Clique em "Nova Entidade" para começar.'
              : 'Nenhuma entidade cadastrada ainda.',
        ),
      );
    }

    return ListView.separated(
      itemCount: entidades.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final ent = entidades[index];
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: GmiColors.primaryBlue.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  ent.sigla,
                  style: const TextStyle(
                    color: GmiColors.primaryBlue,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ent.nome,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      'CNPJ: ${ent.cnpj}',
                      style: theme.textTheme.bodySmall,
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

class _AdminTab extends StatelessWidget {
  const _AdminTab({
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

class _AccessBadge extends StatelessWidget {
  const _AccessBadge({required this.user});

  final UserProfile user;

  @override
  Widget build(BuildContext context) {
    final isPending = user.role == UserRole.pendente && !user.active;
    final color = isPending
        ? GmiColors.warning
        : user.active
            ? GmiColors.success
            : GmiColors.danger;
    final text = isPending
        ? 'Aguardando Aprovação'
        : user.active
            ? '${user.role.label} • Ativo'
            : '${user.role.label} • Bloqueado';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
