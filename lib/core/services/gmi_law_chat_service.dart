import 'package:google_generative_ai/google_generative_ai.dart';

class ChatMessageItem {
  const ChatMessageItem({
    required this.text,
    required this.isUser,
    required this.timestamp,
  });

  final String text;
  final bool isUser;
  final DateTime timestamp;
}

class GmiLawChatService {
  GmiLawChatService({String? apiKey})
      : _apiKey = apiKey ?? const String.fromEnvironment('GEMINI_API_KEY');

  final String _apiKey;

  static const _systemInstructionText = '''
Você é o GMI Jus, assistente jurídico especialista em Legislação Pública Brasileira (Lei 14.133/2021, LRF LC 101/2000, CF/88, LAI).

DIRETRIZES DE FORMATAÇÃO E RESPOSTA:
1. Escreva em TEXTO SIMPLES e limpo, SEM NENHUM CARACTERE ESTRANHO DE FORMATAÇÃO (NÃO use asteriscos **, NÃO use cerquilhas #, NÃO use markdown).
2. Responda APENAS sobre leis públicas brasileiras, licitações, contratos administrativos, LRF e direito público.
3. SE O USUÁRIO PERGUNTAR QUALQUER ASSUNTO FORA DE LEIS PÚBLICAS (ex: futebol, piadas, receitas, compras pessoais, etc.), RECUSE RESPONDENDO EXATAMENTE:
"Sou o Assistente Jurídico do GMI especialista EXCLUSIVAMENTE em Legislação Pública Brasileira (Lei 14.133/2021 de Licitações, LRF, Direito Administrativo e Constitucional). Posso responder apenas a dúvidas jurídicas e consultas sobre leis públicas."
4. Seja direto, claro e cite os artigos correspondentes da lei.
''';

  Future<String> sendMessage({
    required String userMessage,
    required List<ChatMessageItem> chatHistory,
  }) async {
    final query = userMessage.trim();
    if (query.isEmpty) return 'Por favor, digite sua consulta jurídica.';

    if (_apiKey.trim().isNotEmpty) {
      try {
        final model = GenerativeModel(
          model: 'gemini-1.5-flash',
          apiKey: _apiKey,
        );

        final prompt = '''
$_systemInstructionText

Pergunta do Usuário: $query
''';

        final response = await model.generateContent([Content.text(prompt)]);
        final rawText = response.text?.trim() ?? '';
        if (rawText.isNotEmpty) {
          return _cleanPlainText(rawText);
        }
      } catch (_) {
        // Fallback
      }
    }

    return _cleanPlainText(_fallbackLegalKnowledge(query));
  }

  String _cleanPlainText(String text) {
    return text
        .replaceAll('**', '')
        .replaceAll('*', '')
        .replaceAll('###', '')
        .replaceAll('##', '')
        .replaceAll('#', '')
        .replaceAll('`', '')
        .trim();
  }

  String _fallbackLegalKnowledge(String query) {
    final lower = query.toLowerCase();

    // Verificação de perguntas fora do escopo jurídico
    if (lower.contains('futebol') ||
        lower.contains('receita') ||
        lower.contains('piada') ||
        lower.contains('jogo') ||
        lower.contains('clima') ||
        lower.contains('filme')) {
      return 'Sou o Assistente Jurídico do GMI especialista EXCLUSIVAMENTE em Legislação Pública Brasileira (Lei 14.133/2021 de Licitações, LRF, Direito Administrativo e Constitucional). Posso responder apenas a dúvidas jurídicas e consultas sobre leis públicas.';
    }

    // Prazos do Pregão e Licitações (Lei 14.133/2021 Art. 55)
    if (lower.contains('prazo') || lower.contains('divulga') || lower.contains('pregão')) {
      return '''
Prazos Mínimos de Divulgação de Editais (Artigo 55 da Lei nº 14.133/2021):

1. Pregão para Aquisição de Bens e Serviços Comuns:
   - 8 (oito) dias úteis quando adotado o critério de julgamento de menor preço ou maior desconto.

2. Serviços Especiais e Obras de Engenharia:
   - 10 (dez) dias úteis para serviços especiais e obras comuns.
   - 25 (vinte e cinco) dias úteis para obras de grande vulto ou contratação integrada.

3. Concorrência Pública:
   - 35 (trinta e cinco) dias úteis no critério de técnica e preço ou melhor técnica.

Fundamentação Legal: Artigo 55, Incisos I e II da Lei nº 14.133/2021.
''';
    }

    // Limites da LRF (Lei Complementar 101/2000)
    if (lower.contains('lrf') || lower.contains('pessoal') || lower.contains('limite')) {
      return '''
Limites de Gastos com Pessoal dos Municípios (Artigos 19 e 20 da LRF LC nº 101/2000):

1. Limite Máximo Global: 60% da Receita Corrente Líquida (RCL) do Município.
   - Poder Executivo (Prefeitura e Autarquias): Máximo de 54% da RCL.
   - Poder Legislativo (Câmara): Máximo de 6% da RCL.

2. Limite Prudencial (Artigo 22, Parágrafo Único):
   - 51,3% da RCL no Poder Executivo (95% do limite máximo). Acima desse valor, é vedada a concessão de reajustes ou contratação de horas extras.

3. Limite de Alerta (Artigo 59, Parágrafo 1º, Inciso II):
   - 48,6% da RCL (90% do limite máximo). O Tribunal de Contas (TCE) emite aviso de alerta ao Prefeito.

Fundamentação Legal: Artigos 19, 20, 22 e 59 da LRF (LC nº 101/2000).
''';
    }

    // Dispensa de Licitação por Valor (Art. 75 da Lei 14.133/2021)
    if (lower.contains('dispensa') || lower.contains('art. 75') || lower.contains('75') || lower.contains('valor')) {
      return '''
Limites de Dispensa de Licitação por Valor (Artigo 75 da Lei nº 14.133/2021 atualizados pelo Decreto Federal nº 11.871/2023):

1. Obras e Serviços de Engenharia / Manutenção de Veículos:
   - Dispensável para valores inferiores a R\$ 119.812,02.

2. Outros Serviços e Compras em Geral:
   - Dispensável para valores inferiores a R\$ 59.906,02.

Nota: Os limites são duplicados para consórcios públicos ou municípios com menos de 20.000 habitantes (Artigo 75, Parágrafo 2º).

Fundamentação Legal: Artigo 75, Incisos I e II da Lei nº 14.133/2021.
''';
    }

    // Resposta padrão fundamentada
    return '''
Consulta Jurídica Pública GMI Jus:

Para a sua consulta referente a "$query", a Nova Lei de Licitações e Contratos (Lei nº 14.133/2021) estabelece que todos os atos administrativos da gestão municipal devem obedecer rigorosamente aos princípios de Legalidade, Impessoalidade, Moralidade, Publicidade, Eficiência e Transparência (Artigo 5º).

Para detalhes específicos do artigo correspondente, consulte a seção de Licitações ou o repositório de Leis e Decretos do GMI.
''';
  }
}
