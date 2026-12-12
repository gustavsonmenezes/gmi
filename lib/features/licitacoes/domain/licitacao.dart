import 'package:cloud_firestore/cloud_firestore.dart';

class EntidadeModel {
  const EntidadeModel({
    required this.id,
    required this.nome,
    required this.sigla,
    required this.cnpj,
    required this.ativa,
  });

  final String id;
  final String nome;
  final String sigla;
  final String cnpj;
  final bool ativa;

  factory EntidadeModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return EntidadeModel(
      id: doc.id,
      nome: (data['nome'] as String?) ?? '',
      sigla: (data['sigla'] as String?) ?? '',
      cnpj: (data['cnpj'] as String?) ?? '',
      ativa: (data['ativa'] as bool?) ?? true,
    );
  }
}

class LicitacaoModalidades {
  static const List<String> all = [
    'Concorrência',
    'Pregão Eletrônico',
    'Dispensa de Licitação',
    'Inexigibilidade',
    'Diálogo Competitivo',
    'Leilão',
    'Concurso',
  ];
}

class LicitacaoStatus {
  static const List<String> all = [
    'Em Andamento',
    'Homologado',
    'Concluído',
    'Suspenso',
    'Revogado',
    'Cancelado',
  ];
}

class Licitacao {
  const Licitacao({
    required this.id,
    required this.entidadeId,
    required this.entidadeNome,
    required this.numeroProcesso,
    required this.ano,
    required this.modalidade,
    required this.status,
    required this.fornecedorNome,
    required this.fornecedorCnpj,
    required this.numeroContrato,
    required this.vencimentoVigencia,
    required this.valorEstimado,
    required this.valorHomologado,
    required this.dataAbertura,
    required this.dataHomologacao,
    required this.objeto,
    required this.observacoes,
    required this.anexoUrl,
    required this.anexoNome,
    required this.createdByUid,
    required this.createdByName,
    required this.createdAt,
    required this.updatedByUid,
    required this.updatedByName,
    required this.updatedAt,
  });

  final String id;
  final String entidadeId;
  final String entidadeNome;
  final String numeroProcesso;
  final int ano;
  final String modalidade;
  final String status;
  final String fornecedorNome;
  final String fornecedorCnpj;
  final String numeroContrato;
  final DateTime? vencimentoVigencia;
  final double valorEstimado;
  final double valorHomologado;
  final DateTime? dataAbertura;
  final DateTime? dataHomologacao;
  final String objeto;
  final String observacoes;
  final String anexoUrl;
  final String anexoNome;
  final String createdByUid;
  final String createdByName;
  final DateTime? createdAt;
  final String updatedByUid;
  final String updatedByName;
  final DateTime? updatedAt;

  int? get diasRestantes {
    if (vencimentoVigencia == null) return null;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(
      vencimentoVigencia!.year,
      vencimentoVigencia!.month,
      vencimentoVigencia!.day,
    );
    return due.difference(today).inDays;
  }

  bool get precisaAtencao {
    final days = diasRestantes;
    if (days == null) return false;
    return days <= 90 && status != 'Concluído' && status != 'Cancelado';
  }

  factory Licitacao.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return Licitacao(
      id: doc.id,
      entidadeId: (data['entidadeId'] as String?) ?? '',
      entidadeNome: (data['entidadeNome'] as String?) ?? '',
      numeroProcesso: (data['numeroProcesso'] as String?) ?? '',
      ano: (data['ano'] as num?)?.toInt() ?? DateTime.now().year,
      modalidade: (data['modalidade'] as String?) ?? 'Concorrência',
      status: (data['status'] as String?) ?? 'Em Andamento',
      fornecedorNome: (data['fornecedorNome'] as String?) ?? '',
      fornecedorCnpj: (data['fornecedorCnpj'] as String?) ?? '',
      numeroContrato: (data['numeroContrato'] as String?) ?? '',
      vencimentoVigencia: (data['vencimentoVigencia'] as Timestamp?)?.toDate(),
      valorEstimado: (data['valorEstimado'] as num?)?.toDouble() ?? 0,
      valorHomologado: (data['valorHomologado'] as num?)?.toDouble() ?? 0,
      dataAbertura: (data['dataAbertura'] as Timestamp?)?.toDate(),
      dataHomologacao: (data['dataHomologacao'] as Timestamp?)?.toDate(),
      objeto: (data['objeto'] as String?) ?? '',
      observacoes: (data['observacoes'] as String?) ?? '',
      anexoUrl: (data['anexoUrl'] as String?) ?? '',
      anexoNome: (data['anexoNome'] as String?) ?? '',
      createdByUid: (data['createdByUid'] as String?) ?? '',
      createdByName: (data['createdByName'] as String?) ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedByUid: (data['updatedByUid'] as String?) ?? '',
      updatedByName: (data['updatedByName'] as String?) ?? '',
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}
