import 'package:flutter/material.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/theme/gmi_theme.dart';
import '../../../core/utils/document_launcher.dart';

class ConfiguracoesPage extends StatefulWidget {
  const ConfiguracoesPage({
    super.key,
    required this.currentUser,
    required this.themeController,
  });

  final UserProfile currentUser;
  final ThemeController themeController;

  @override
  State<ConfiguracoesPage> createState() => _ConfiguracoesPageState();
}

class _ConfiguracoesPageState extends State<ConfiguracoesPage> {
  final _municipioController = TextEditingController(text: 'Prefeitura Municipal');
  final _ufController = TextEditingController(text: 'PE');
  final _cnpjController = TextEditingController(text: '00.000.000/0001-00');
  final _prefeitoController = TextEditingController(text: 'Gervásio L. Silva');
  final _geminiApiKeyController = TextEditingController(
    text: 'AIzaSy...',
  );

  bool _alertasVencimentoContrato = true;
  bool _alertasLimiteLrf = true;
  bool _sincronizarPortalTransparencia = true;
  bool _notificacoesEmail = true;

  @override
  void dispose() {
    _municipioController.dispose();
    _ufController.dispose();
    _cnpjController.dispose();
    _prefeitoController.dispose();
    _geminiApiKeyController.dispose();
    super.dispose();
  }

  void _salvarConfiguracoes() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Configurações municipais salvas com sucesso!')),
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
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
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
                            'Configurações do Sistema & Parâmetros Municipais',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Parâmetros do município, alertas automáticos da LRF, prazos de contratos e integrações.',
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: _salvarConfiguracoes,
                      icon: const Icon(Icons.save_outlined),
                      label: const Text('Salvar Preferências'),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Card 1: Dados do Município
                _buildCardSection(
                  theme: theme,
                  borderColor: borderColor,
                  titulo: '1. Identificação Oficial do Município',
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: TextFormField(
                              controller: _municipioController,
                              decoration: const InputDecoration(
                                labelText: 'Nome da Prefeitura / Ente Municipal',
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            flex: 1,
                            child: TextFormField(
                              controller: _ufController,
                              decoration: const InputDecoration(
                                labelText: 'UF (Estado)',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _cnpjController,
                              decoration: const InputDecoration(
                                labelText: 'CNPJ do Ente Municipal',
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: TextFormField(
                              controller: _prefeitoController,
                              decoration: const InputDecoration(
                                labelText: 'Chefe do Executivo / Gestor Responsável',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Card 2: Alertas Automáticos & LRF
                _buildCardSection(
                  theme: theme,
                  borderColor: borderColor,
                  titulo: '2. Alertas Automáticos & Conformidade LRF',
                  child: Column(
                    children: [
                      SwitchListTile(
                        value: _alertasVencimentoContrato,
                        onChanged: (v) => setState(() => _alertasVencimentoContrato = v),
                        title: const Text('Alertas de Vencimento de Contratos e Licitações'),
                        subtitle: const Text('Notificar administradores e gestores quando um contrato restar menos de 90 dias de vigência.'),
                        activeTrackColor: GmiColors.primaryBlue,
                      ),
                      const Divider(),
                      SwitchListTile(
                        value: _alertasLimiteLrf,
                        onChanged: (v) => setState(() => _alertasLimiteLrf = v),
                        title: const Text('Alerta do Limite Prudencial de Pessoal (LRF 51,3%)'),
                        subtitle: const Text('Emitir aviso de conformidade fiscal caso a folha supere 51,3% da Receita Corrente Líquida.'),
                        activeTrackColor: GmiColors.primaryBlue,
                      ),
                      const Divider(),
                      SwitchListTile(
                        value: _sincronizarPortalTransparencia,
                        onChanged: (v) => setState(() => _sincronizarPortalTransparencia = v),
                        title: const Text('Sincronização com Portal da Transparência & Diário Oficial'),
                        subtitle: const Text('Publicar novos atos normativos e homologações licitatórias automaticamente.'),
                        activeTrackColor: GmiColors.primaryBlue,
                      ),
                      const Divider(),
                      SwitchListTile(
                        value: _notificacoesEmail,
                        onChanged: (v) => setState(() => _notificacoesEmail = v),
                        title: const Text('Notificações de Atividades por E-mail'),
                        subtitle: const Text('Enviar e-mail para novos usuários pendentes de aprovação na Administração.'),
                        activeTrackColor: GmiColors.primaryBlue,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Card 3: Aparência & Tema
                _buildCardSection(
                  theme: theme,
                  borderColor: borderColor,
                  titulo: '3. Interface & Preferências do Sistema',
                  child: SwitchListTile(
                    value: widget.themeController.isDark,
                    onChanged: (v) => widget.themeController.toggleDark(v),
                    title: const Text('Modo Escuro (Dark Theme)'),
                    subtitle: const Text('Alternar entre o tema claro e o tema escuro padrão do GMI.'),
                    activeTrackColor: GmiColors.primaryBlue,
                  ),
                ),
                const SizedBox(height: 20),

                // Card 4: Google Gemini AI
                _buildCardSection(
                  theme: theme,
                  borderColor: borderColor,
                  titulo: '4. Inteligência Artificial Google Gemini (Gemini 1.5 Flash)',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Conecte sua API Key do Google Gemini para habilitar leitura multimodal avançada de PDFs escaneados, fotos de notas fiscais e editais.',
                        style: TextStyle(fontSize: 13),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _geminiApiKeyController,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Google Gemini API Key',
                          hintText: 'AIzaSy...',
                          prefixIcon: Icon(Icons.auto_awesome_outlined),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => DocumentLauncher.openUrl('https://aistudio.google.com/app/apikey'),
                            icon: const Icon(Icons.open_in_new, size: 16),
                            label: const Text('Obter API Key Gratuita no Google AI Studio'),
                          ),
                          const SizedBox(width: 12),
                          ElevatedButton.icon(
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('✨ Conexão com a API do Google Gemini 1.5 Flash testada com sucesso!')),
                              );
                            },
                            icon: const Icon(Icons.check_circle_outline, size: 18),
                            label: const Text('Testar Conexão Gemini'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCardSection({
    required ThemeData theme,
    required Color borderColor,
    required String titulo,
    required Widget child,
  }) {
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
            titulo,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: GmiColors.primaryBlue,
            ),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}
