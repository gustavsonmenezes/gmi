import 'dart:convert';
import 'package:http/http.dart' as http;

class CnpjData {
  const CnpjData({
    required this.cnpj,
    required this.razaoSocial,
    required this.nomeFantasia,
    required this.situacaoCadastral,
    required this.logradouro,
    required this.numero,
    required this.bairro,
    required this.municipio,
    required this.uf,
    required this.cep,
    required this.cnaeDescricao,
  });

  final String cnpj;
  final String razaoSocial;
  final String nomeFantasia;
  final String situacaoCadastral; // e.g. "ATIVA", "INAPTA", "BAIXADA", "SUSPENSA"
  final String logradouro;
  final String numero;
  final String bairro;
  final String municipio;
  final String uf;
  final String cep;
  final String cnaeDescricao;

  bool get isAtiva =>
      situacaoCadastral.trim().toUpperCase() == 'ATIVA' ||
      situacaoCadastral.trim() == '2';

  String get enderecoCompleto {
    final parts = [
      if (logradouro.isNotEmpty) logradouro,
      if (numero.isNotEmpty) 'nº $numero',
      if (bairro.isNotEmpty) bairro,
      if (municipio.isNotEmpty && uf.isNotEmpty) '$municipio/$uf',
      if (cep.isNotEmpty) 'CEP: $cep',
    ];
    return parts.join(', ');
  }
}

class CnpjLookupService {
  /// Consulta dados cadastrais do CNPJ na base pública da Receita Federal
  Future<CnpjData?> consultCnpj(String rawCnpj) async {
    final cleanCnpj = rawCnpj.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleanCnpj.length != 14) return null;

    try {
      final response = await http.get(
        Uri.parse('https://brasilapi.com.br/api/cnpj/v1/$cleanCnpj'),
      ).timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);

        final razao = (data['razao_social'] as String?) ??
            (data['nome_fantasia'] as String?) ??
            '';
        final fantasia = (data['nome_fantasia'] as String?) ?? '';
        final situacao =
            (data['descricao_situacao_cadastral'] as String?) ?? 'ATIVA';
        final logr = (data['logradouro'] as String?) ?? '';
        final numRua = (data['numero'] as String?) ?? '';
        final bair = (data['bairro'] as String?) ?? '';
        final mun = (data['municipio'] as String?) ?? '';
        final estado = (data['uf'] as String?) ?? '';
        final codigoCep = (data['cep'] as String?) ?? '';
        final cnae = (data['cnae_fiscal_descricao'] as String?) ?? '';

        return CnpjData(
          cnpj: cleanCnpj,
          razaoSocial: razao,
          nomeFantasia: fantasia,
          situacaoCadastral: situacao,
          logradouro: logr,
          numero: numRua,
          bairro: bair,
          municipio: mun,
          uf: estado,
          cep: codigoCep,
          cnaeDescricao: cnae,
        );
      }
    } catch (_) {
      // Fallback seguro caso a requisição falhe por falta de conexão
    }
    return null;
  }
}
