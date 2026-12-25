import 'package:flutter/material.dart';
import '../services/gmi_law_chat_service.dart';
import '../theme/gmi_theme.dart';

class GmiLawChatFloatingWidget extends StatefulWidget {
  const GmiLawChatFloatingWidget({super.key});

  @override
  State<GmiLawChatFloatingWidget> createState() =>
      _GmiLawChatFloatingWidgetState();
}

class _GmiLawChatFloatingWidgetState extends State<GmiLawChatFloatingWidget> {
  final _service = GmiLawChatService();
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  final List<ChatMessageItem> _messages = [];

  bool _isOpen = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _messages.add(
      ChatMessageItem(
        text:
            'Olá! Sou o GMI Jus, seu assistente jurídico virtual especialista EXCLUSIVO em Legislação Pública Brasileira (Lei nº 14.133/2021 de Licitações, LRF, Direito Administrativo e Constitucional). Como posso ajudar com dúvidas de leis públicas hoje?',
        isUser: false,
        timestamp: DateTime.now(),
      ),
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage([String? customText]) async {
    final text = (customText ?? _messageController.text).trim();
    if (text.isEmpty || _isLoading) return;

    if (customText == null) {
      _messageController.clear();
    }

    final userMsg = ChatMessageItem(
      text: text,
      isUser: true,
      timestamp: DateTime.now(),
    );

    setState(() {
      _messages.add(userMsg);
      _isLoading = true;
    });

    _scrollToBottom();

    final responseText = await _service.sendMessage(
      userMessage: text,
      chatHistory: _messages.sublist(0, _messages.length - 1),
    );

    if (mounted) {
      setState(() {
        _messages.add(
          ChatMessageItem(
            text: responseText,
            isUser: false,
            timestamp: DateTime.now(),
          ),
        );
        _isLoading = false;
      });
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = isDark ? GmiColors.darkBorder : GmiColors.lightBorder;

    return Stack(
      children: [
        if (_isOpen)
          Positioned(
            right: 20,
            bottom: 80,
            child: Material(
              elevation: 12,
              borderRadius: BorderRadius.circular(16),
              color: theme.cardColor,
              child: Container(
                width: 400,
                height: 520,
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  children: [
                    // Header do Chat
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: const BoxDecoration(
                        color: GmiColors.primaryBlue,
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(15),
                          topRight: Radius.circular(15),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.balance, color: Colors.white, size: 20),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'GMI Jus — Assistente Legal',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                  ),
                                ),
                                Text(
                                  'Restrito à Legislação Pública (Lei 14.133, LRF, LAI)',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, color: Colors.white, size: 20),
                            onPressed: () => setState(() => _isOpen = false),
                            tooltip: 'Fechar Chat Jurídico',
                          ),
                        ],
                      ),
                    ),

                    // Sugestões Rápidas de Perguntas Jurídicas
                    Container(
                      color: isDark ? Colors.black12 : Colors.grey.shade100,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            ActionChip(
                              visualDensity: VisualDensity.compact,
                              label: const Text('Prazos do Pregão Lei 14.133', style: TextStyle(fontSize: 11)),
                              onPressed: () => _sendMessage('Quais são os prazos mínimos para divulgação do edital no Pregão segundo a Lei 14.133/2021?'),
                            ),
                            const SizedBox(width: 6),
                            ActionChip(
                              visualDensity: VisualDensity.compact,
                              label: const Text('Limites de Pessoal LRF', style: TextStyle(fontSize: 11)),
                              onPressed: () => _sendMessage('Qual o limite máximo e prudencial de gastos com pessoal para municípios pela LRF?'),
                            ),
                            const SizedBox(width: 6),
                            ActionChip(
                              visualDensity: VisualDensity.compact,
                              label: const Text('Dispensa de Licitação Art. 75', style: TextStyle(fontSize: 11)),
                              onPressed: () => _sendMessage('Quais os valores limites para dispensa de licitação por valor no Art. 75 da Lei 14.133/2021?'),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Lista de Mensagens
                    Expanded(
                      child: ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(12),
                        itemCount: _messages.length,
                        itemBuilder: (context, index) {
                          final msg = _messages[index];
                          return _buildBubble(msg, theme, isDark);
                        },
                      ),
                    ),

                    if (_isLoading)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        child: Row(
                          children: [
                            const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'GMI Jus analisando legislação pública...',
                              style: theme.textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic),
                            ),
                          ],
                        ),
                      ),

                    // Campo de Entrada
                    Padding(
                      padding: const EdgeInsets.all(10),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _messageController,
                              onSubmitted: (_) => _sendMessage(),
                              decoration: InputDecoration(
                                hintText: 'Consulte uma lei ou norma pública...',
                                hintStyle: const TextStyle(fontSize: 12),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          CircleAvatar(
                            backgroundColor: GmiColors.primaryBlue,
                            child: IconButton(
                              icon: const Icon(Icons.send, color: Colors.white, size: 18),
                              onPressed: _sendMessage,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

        // Botão Flutuante (FAB)
        Positioned(
          right: 20,
          bottom: 20,
          child: FloatingActionButton.extended(
            heroTag: 'gmi_law_chat_fab',
            onPressed: () => setState(() => _isOpen = !_isOpen),
            backgroundColor: GmiColors.primaryBlue,
            icon: Icon(_isOpen ? Icons.keyboard_arrow_down : Icons.balance, color: Colors.white),
            label: Text(
              _isOpen ? 'Fechar' : 'GMI Jus — Lei',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBubble(ChatMessageItem msg, ThemeData theme, bool isDark) {
    final align = msg.isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    final bg = msg.isUser
        ? GmiColors.primaryBlue
        : isDark
            ? Colors.grey.shade800
            : Colors.grey.shade200;
    final txtColor = msg.isUser
        ? Colors.white
        : isDark
            ? Colors.white
            : Colors.black87;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: align,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            constraints: const BoxConstraints(maxWidth: 320),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              msg.text,
              style: TextStyle(color: txtColor, fontSize: 12.5, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}
