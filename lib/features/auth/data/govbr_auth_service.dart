import '../../../core/utils/document_launcher.dart';

class GovBrUserInfo {
  const GovBrUserInfo({
    required this.cpf,
    required this.name,
    required this.email,
    required this.phone,
    required this.nivelConfiabilidade, // 'Bronze', 'Prata', 'Ouro'
  });

  final String cpf;
  final String name;
  final String email;
  final String phone;
  final String nivelConfiabilidade;

  factory GovBrUserInfo.fromJson(Map<String, dynamic> json) {
    final subCpf = (json['sub'] as String?) ?? (json['cpf'] as String?) ?? '';
    final rawNivel = json['govbr_confiabilidade'] ?? json['nivel'] ?? 'Prata';
    return GovBrUserInfo(
      cpf: subCpf,
      name: (json['name'] as String?) ?? 'Servidor Público',
      email: (json['email'] as String?) ?? '',
      phone: (json['phone_number'] as String?) ?? '',
      nivelConfiabilidade: rawNivel.toString(),
    );
  }
}

class GovBrConfig {
  const GovBrConfig({
    this.clientId = 'gmi-app-prefeitura', // Substituir pelo ClientID do portal sso.acesso.gov.br
    this.redirectUri = 'https://gmi-app.firebaseapp.com/__/auth/handler',
    this.useStaging = true,
  });

  final String clientId;
  final String redirectUri;
  final bool useStaging;

  String get ssoBaseUrl => useStaging
      ? 'https://sso.staging.acesso.gov.br'
      : 'https://sso.acesso.gov.br';

  String get authorizeUrl => '$ssoBaseUrl/authorize';
  String get tokenUrl => '$ssoBaseUrl/token';
  String get userInfoUrl => '$ssoBaseUrl/userinfo';
}

class GovBrAuthService {
  GovBrAuthService({GovBrConfig? config}) : _config = config ?? const GovBrConfig();

  final GovBrConfig _config;

  /// Gera a URL oficial do SSO Gov.br para redirecionar o navegador do usuário
  String buildAuthorizationUrl({required String state}) {
    final params = {
      'response_type': 'code',
      'client_id': _config.clientId,
      'scope': 'openid email phone govbr_cpf govbr_confiabilidade',
      'redirect_uri': _config.redirectUri,
      'state': state,
    };

    final query = params.entries
        .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
        .join('&');

    return '${_config.authorizeUrl}?$query';
  }

  /// Inicia o fluxo de login com o Gov.br abrindo o servidor oficial de autenticação
  Future<bool> initiateGovBrLogin({required String state}) async {
    final authUrl = buildAuthorizationUrl(state: state);
    return await DocumentLauncher.openUrl(authUrl);
  }

  /// Método de simulação para desenvolvimento/testes locais com CPF e dados de servidores de teste do Gov.br
  Future<GovBrUserInfo> simulateStagingGovBrLogin({
    required String cpf,
    required String name,
    required String email,
    String nivel = 'Prata',
  }) async {
    // Simula o tempo de resposta do servidor SSO Gov.br
    await Future<void>.delayed(const Duration(milliseconds: 800));
    final cleanCpf = cpf.replaceAll(RegExp(r'[^0-9]'), '');
    return GovBrUserInfo(
      cpf: cleanCpf.isEmpty ? '12345678901' : cleanCpf,
      name: name.trim().isEmpty ? 'Servidor Municipal Gov.br' : name.trim(),
      email: email.trim().isEmpty ? 'servidor@gov.br' : email.trim(),
      phone: '(81) 99999-8888',
      nivelConfiabilidade: nivel,
    );
  }
}
